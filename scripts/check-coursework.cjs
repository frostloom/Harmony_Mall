'use strict';

// Exercise the actual pure ArkTS models. UI syntax is checked by assembleHap,
// and gestures/layout are verified on the HarmonyOS emulator.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const devEcoHome = process.env.DEVECO_STUDIO_HOME || 'D:/DevEco Studio';
const tsPath = process.env.ARKTS_TYPESCRIPT_PATH || path.join(devEcoHome,
  'sdk/default/openharmony/ets/build-tools/ets-loader/node_modules/typescript/lib/typescript.js');
if (!fs.existsSync(tsPath)) {
  throw new Error('Set DEVECO_STUDIO_HOME or ARKTS_TYPESCRIPT_PATH to your installed DevEco toolchain.');
}
const ts = require(tsPath);
require.extensions['.ets'] = (module, filename) => {
  const source = fs.readFileSync(filename, 'utf8');
  const output = ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 },
    fileName: filename.replace(/.ets$/, '.ts')
  });
  module._compile(output.outputText, filename);
};
global.$r = (name) => ({ resourceName: name });

const root = path.resolve(__dirname, '..');
const models = path.join(root, 'entry/src/main/ets/viewmodel');
const { waterFlowData: catalogue } = require(path.join(models, 'HomeViewModel.ets'));
const { ProductFeed, queryProducts } = require(path.join(models, 'ProductFeed.ets'));
const { WaterFlowDataSource } = require(path.join(models, 'WaterFlowDataSource.ets'));
const { getCatalogueImage } = require(path.join(root, 'entry/src/main/ets/common/utils/ProductResources.ets'));
const { categoryNames, marketCategories } = require(path.join(models, 'CategoryItem.ets'));
const query = (overrides = {}) => queryProducts(catalogue, { keyword: '', category: 0, sort: '', channel: 0, ...overrides });
const ids = (products) => products.map((item) => item.id);
const price = (item) => Number(item.price.replace('¥', ''));
const flatten = (rows) => rows.flatMap((row) => row.second ? [row.first, row.second] : [row.first]);

test('catalogue has unique stable IDs, valid decimal prices and existing local images', () => {
  assert.ok(catalogue.length > 8);
  assert.equal(new Set(ids(catalogue)).size, catalogue.length);
  const mediaNames = fs.readdirSync(path.join(root, 'entry/src/main/resources/base/media'))
    .map((file) => path.parse(file).name);
  for (const item of catalogue) {
    assert.ok(item.id && item.name);
    assert.ok(Number.isFinite(price(item)) && price(item) > 0, item.id);
    assert.ok(mediaNames.includes(item.image_url.resourceName.replace('app.media.', '')), item.id);
    assert.ok(item.categoryId > 0 && item.categoryId < categoryNames.length, item.id);
  }
  assert.equal(price(catalogue.find((item) => item.id === 'orange_apple')), 49.9);
});

test('all nine product categories are populated and return only their own products', () => {
  assert.deepEqual(ids(query()), ids(catalogue));
  for (let category = 1; category < categoryNames.length; category++) {
    const results = query({ category });
    assert.ok(results.length > 0, categoryNames[category]);
    assert.deepEqual(ids(results), ids(catalogue.filter((item) => item.categoryId === category)));
  }
  for (const category of marketCategories.filter((item) => item.id > 0)) {
    assert.ok(query({ category: category.id }).length > 0, category.name);
  }
});

test('search trims whitespace, ignores case and supports descriptive text', () => {
  assert.ok(query({ keyword: 'huawei' }).length > 0);
  assert.deepEqual(ids(query({ keyword: '  HUAWEI  ' })), ids(query({ keyword: 'huawei' })));
  assert.ok(query({ keyword: '柔软耳垫' }).some((item) => item.id === 'orange_headphones'));
  assert.deepEqual(query({ keyword: 'missing-product-xyz-123' }), []);
  assert.deepEqual(query({ keyword: '耳机', category: 5 }), []);
});

test('price sorting preserves the shared catalogue and retains decimal prices', () => {
  const original = ids(catalogue);
  for (const sort of ['asc', 'desc']) {
    const sorted = query({ sort });
    assert.notEqual(sorted, catalogue);
    for (let index = 1; index < sorted.length; index++) {
      assert.ok(sort === 'asc' ? price(sorted[index - 1]) <= price(sorted[index]) :
        price(sorted[index - 1]) >= price(sorted[index]));
    }
  }
  assert.deepEqual(ids(catalogue), original);
});

test('quality, new and good-price channels apply their declared rules', () => {
  assert.deepEqual(ids(query({ channel: 1 })), ids(catalogue.filter((item) => price(item) >= 200)));
  const newProducts = catalogue.filter((item) => item.promotion.includes('新品'));
  assert.ok(newProducts.length > 0);
  assert.deepEqual(ids(query({ channel: 2 })), ids(newProducts));
  assert.deepEqual(ids(query({ sort: 'new' })), ids(newProducts));
  assert.deepEqual(ids(query({ channel: 3 })), ids(query({ sort: 'asc' })));
});

test('pagination delivers every product once in order and ends with no extra rows', () => {
  const feed = new ProductFeed();
  const rows = feed.reset(catalogue);
  assert.equal(feed.loadedCount(), 8);
  assert.equal(flatten(rows).length, 8);
  assert.equal(feed.totalCount(), catalogue.length);
  while (feed.hasMore()) rows.push(...feed.nextPage());
  assert.equal(feed.loadedCount(), catalogue.length);
  assert.deepEqual(ids(flatten(rows)), ids(catalogue));
  assert.equal(new Set(rows.map((row) => row.key)).size, rows.length);
  assert.deepEqual(feed.nextPage(), []);
});

test('odd final product is preserved and empty/reset feeds discard the previous page', () => {
  const feed = new ProductFeed();
  feed.reset(catalogue);
  feed.nextPage();
  const odd = feed.reset(catalogue.slice(0, 3));
  assert.equal(odd.length, 2);
  assert.equal(odd[1].second, undefined);
  assert.deepEqual(ids(flatten(odd)), ids(catalogue.slice(0, 3)));
  assert.equal(feed.hasMore(), false);
  assert.deepEqual(feed.reset([]), []);
  assert.equal(feed.totalCount(), 0);
  assert.equal(feed.loadedCount(), 0);
  assert.equal(feed.hasMore(), false);
});

test('refresh resets to the first page and isolates its source array', () => {
  const feed = new ProductFeed();
  const source = catalogue.slice();
  const initialKeys = feed.reset(source).map((row) => row.key);
  source.length = 0;
  assert.equal(feed.totalCount(), catalogue.length);
  feed.nextPage();
  assert.deepEqual(feed.reset(catalogue).map((row) => row.key), initialKeys);
  assert.equal(feed.loadedCount(), 8);
});

test('new and persisted legacy IDs resolve to the same catalogue images', () => {
  for (const item of catalogue) assert.deepEqual(getCatalogueImage(item.id), item.image_url);
  const phone = catalogue.find((item) => item.id === 'product_001');
  assert.deepEqual(getCatalogueImage('1'), phone.image_url);
  assert.deepEqual(getCatalogueImage('001'), phone.image_url);
  assert.deepEqual(getCatalogueImage(undefined), phone.image_url);
  assert.deepEqual(getCatalogueImage('missing-product'), phone.image_url);
});

test('lazy data source appends rows and notifies each registered listener once', () => {
  const dataSource = new WaterFlowDataSource();
  const feed = new ProductFeed();
  let notifications = 0;
  const listener = { onDataReloaded: () => { notifications++; } };
  dataSource.registerDataChangeListener(listener);
  dataSource.registerDataChangeListener(listener);
  const initial = feed.reset(catalogue);
  dataSource.setDataArray(initial);
  const next = feed.nextPage();
  dataSource.appendData(next);
  dataSource.notifyDataReload();
  assert.equal(dataSource.totalCount(), initial.length + next.length);
  assert.equal(dataSource.getData(initial.length).key, next[0].key);
  assert.equal(notifications, 1);
  dataSource.unregisterDataChangeListener(listener);
  dataSource.notifyDataReload();
  assert.equal(notifications, 1);
});
