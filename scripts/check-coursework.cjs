'use strict';

// Exercise the actual pure ArkTS models. UI syntax is checked by assembleHap,
// and gestures/layout are verified on the HarmonyOS emulator.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const vm = require('node:vm');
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
const { ProductFeed, queryProducts, refreshRecommendationOrder } = require(path.join(models, 'ProductFeed.ets'));
const { WaterFlowDataSource } = require(path.join(models, 'WaterFlowDataSource.ets'));
const { getCatalogueImage, getCatalogueProduct } = require(path.join(root, 'entry/src/main/ets/common/utils/ProductResources.ets'));
const { categoryNames, marketCategories } = require(path.join(models, 'CategoryItem.ets'));
const { productTags, productSubtitle, needsProductOptions, hasValidProductOptions } =
  require(path.join(models, 'ProductCardPresentation.ets'));
const query = (overrides = {}) => queryProducts(catalogue, { keyword: '', category: 0, sort: '', channel: 0, ...overrides });
const ids = (products) => products.map((item) => item.id);
const price = (item) => Number(item.price.replace('¥', ''));
const { ExperienceSettings, parseExperience, initialExperiencePage, initialExperienceStep, initialLaunchPage,
  sameExperiencePreferences, mergeExperienceDraft } =
  require(path.join(models, 'ExperienceSettings.ets'));
const { mallPromotions, promotionById, promotionProduct, SplashCountdown } =
  require(path.join(models, 'PromotionModel.ets'));
const { checkoutTotals, couponDiscountFor, quantityFromDraft, cartOptionLabel } =
  require(path.join(models, 'CheckoutSummary.ets'));
const { filterProfileOrders, normalizeOrderFilter, profileCount } =
  require(path.join(models, 'ProfileDashboardModel.ets'));
const { couponState, groupCoupons, couponExpiryLabel, canClaimDigitalCoupon, hasDigitalCoupon } =
  require(path.join(models, 'CouponPresentation.ets'));

function loadUnit(relative, dependencies, globals = {}, sourceOverride) {
  const mod = { exports: {} };
  const source = sourceOverride ?? fs.readFileSync(path.join(root, relative), 'utf8');
  vm.runInNewContext(ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText, { module: mod, exports: mod.exports, require: dependencies,
    console: { info() {}, log() {}, warn() {}, error() {} }, ...globals });
  return mod.exports;
}

function loadController(relative, name, boundary, dependencies, globals = {}) {
  const source = fs.readFileSync(path.join(root, relative), 'utf8');
  const declaration = ['export default struct ', 'export struct ', 'struct ']
    .map(prefix => prefix + name + ' {').find(value => source.includes(value));
  assert.ok(declaration, 'Controller exists: ' + name);
  const start = source.indexOf(declaration);
  const header = source.slice(0, source.indexOf('\n@'));
  const controller = (header + source.slice(start, source.indexOf(boundary, start)))
    .replace(/^\s*@(Entry|Component|CustomDialog)\s*$/gm, '')
    .replace(/@(State|StorageProp|StorageLink|Prop|Watch)(\([^\n]*?\))?\s*/g, '')
    .replace(declaration, 'export class ' + name + ' {') + '\n}';
  const exports = loadUnit(relative, dependencies, globals, controller);
  return exports[name] || exports.default;
}

test('coupon groups keep dates and used status separate and agree with checkout expiry', () => {
  const now = new Date('2026-12-09T12:00:00').getTime();
  const offer = { id: 1, name: '同名券', amount: 20, minSpend: 100, productCategory: '',
    expiryDate: '2026-12-09', isUsed: false, claimedAt: '' };
  const rows = [offer, { ...offer, id: 2 }, { ...offer, id: 3, expiryDate: '2026-12-10' },
    { ...offer, id: 4, isUsed: true }, { ...offer, id: 5, expiryDate: '2026-12-08' },
    { ...offer, id: 6, expiryDate: '2026-02-31' }];
  const groups = groupCoupons(rows, now);
  assert.equal(groups.length, 5);
  assert.equal(groups[0].count, 2);
  assert.equal(groups.filter(group => group.state === 'available').length, 2);
  assert.equal(groups.filter(group => group.state === 'used')[0].count, 1);
  assert.equal(couponState(offer, now), 'available');
  assert.equal(couponDiscountFor(offer, [{ name: 'A', price: '¥100', quantity: 1 }], now), 20);
  assert.equal(couponState(rows[5], now), 'invalid');
  assert.equal(couponExpiryLabel(''), '无固定到期日');
  assert.equal(couponExpiryLabel('bad'), '有效期异常');
  assert.equal(getCatalogueProduct('001').id, 'product_001');
  assert.equal(getCatalogueProduct('missing'), undefined);
  assert.equal(canClaimDigitalCoupon({ ...catalogue[0], categoryId: 1, price: '¥3000' }), true);
  assert.equal(canClaimDigitalCoupon({ ...catalogue[0], categoryId: 6, price: '¥6000' }), false);
  assert.equal(canClaimDigitalCoupon({ ...catalogue[0], categoryId: 2, price: '¥2999' }), false);
});

test('favorites recover a failed flush, preserve other accounts and normalize legacy IDs', async () => {
  const old = [{ productId: '001', productName: '手机', price: '¥100', imageUrl: '', username: 'a', timestamp: 1 },
    { productId: 'orange_apple', productName: '苹果', price: '¥49.9', imageUrl: '', username: 'b', timestamp: 2 }];
  let disk = JSON.stringify(old);
  let cache = disk;
  let fail = true;
  let release;
  let pending = Promise.resolve();
  const state = new Map();
  const prefs = { get: async () => cache, put: async (_key, value) => { cache = value; },
    flush: async () => { await pending; if (fail) throw new Error('flush failed'); disk = cache; } };
  const { FavoritesManager } = loadUnit('entry/src/main/ets/common/utils/FavoritesManager.ets', name => {
    if (name === '@ohos.data.preferences') return { default: { getPreferences: async () => prefs } };
    if (name.endsWith('/ServerConfig')) return { SERVER_ENABLED: false };
    if (name.endsWith('/ApiService') || name.endsWith('/ApiModels')) return {};
    if (name.endsWith('/ProductResources')) return { getCatalogueProduct };
    throw new Error('Unexpected favorites dependency: ' + name);
  }, { AppStorage: { get: key => state.get(key), setOrCreate: (key, value) => state.set(key, value) } });
  await FavoritesManager.init({});
  await FavoritesManager.loadUserFavorites('a');
  assert.equal(FavoritesManager.isFavoritedSync('product_001'), true);
  assert.equal(await FavoritesManager.removeFavorite('product_001', 'a'), false);
  assert.equal(FavoritesManager.isFavoritedSync('001'), true);
  assert.equal(cache, disk);
  assert.equal(await FavoritesManager.addFavorite('orange_backpack', '包', '¥349', '', 'a'), false);
  assert.equal(cache, disk);
  fail = false;
  pending = new Promise(resolve => { release = resolve; });
  const removing = FavoritesManager.removeFavorite('product_001', 'a');
  assert.equal(await FavoritesManager.addFavorite('orange_backpack', '包', '¥349', '', 'a'), false);
  await Promise.resolve(); await Promise.resolve();
  assert.equal((await FavoritesManager.getFavoritesByUsername('a')).length, 1, 'unflushed removals stay invisible');
  release();
  assert.equal(await removing, true);
  assert.equal(JSON.parse(disk).length, 1);
  assert.equal(JSON.parse(disk)[0].username, 'b');
  assert.equal(FavoritesManager.isFavoritedSync('001'), false);
  pending = Promise.resolve();
  await FavoritesManager.addFavorite('orange_backpack', '包', '¥349', '', 'a');
  const revision = state.get('favoriteUpdateTrigger');
  FavoritesManager.clearCache();
  assert.ok(state.get('favoriteUpdateTrigger') > revision);
  assert.equal(FavoritesManager.isFavoritedSync('orange_backpack'), false);
});

test('coupon count excludes expired records and concurrent use consumes a coupon once', async () => {
  const rows = [
    { id: 1, username: 'a', name: '可用券', amount: 20, minSpend: 0, productCategory: '', expiryDate: '2099-12-31', isUsed: 0, claimedAt: '' },
    { id: 2, username: 'a', name: '过期券', amount: 20, minSpend: 0, productCategory: '', expiryDate: '2020-01-01', isUsed: 0, claimedAt: '' },
    { id: 3, username: 'a', name: '已用券', amount: 20, minSpend: 0, productCategory: '', expiryDate: '2099-12-31', isUsed: 1, claimedAt: '' },
    { id: 4, username: 'b', name: '其他账号券', amount: 20, minSpend: 0, productCategory: '', expiryDate: '2099-12-31', isUsed: 0, claimedAt: '' }
  ];
  class Predicates {
    constructor() { this.conditions = []; }
    equalTo(key, value) { this.conditions.push([key, value]); return this; }
    orderByDesc() { return this; }
    matches(row) { return this.conditions.every(([key, value]) => row[key] === value); }
  }
  const store = { executeSql: async () => {},
    query: async predicates => {
      const selected = rows.filter(row => predicates.matches(row)).map(row => ({ ...row }));
      let index = -1;
      return { goToNextRow: () => ++index < selected.length, getColumnIndex: key => key,
        getString: key => selected[index][key], getLong: key => selected[index][key], close() {} };
    },
    update: async (values, predicates) => {
      const selected = rows.filter(row => predicates.matches(row));
      selected.forEach(row => Object.assign(row, values)); return selected.length;
    }
  };
  const service = loadUnit('entry/src/main/ets/common/utils/CouponManager.ets', name => {
    if (name === '@kit.ArkData') return { relationalStore: { SecurityLevel: { S1: 1 }, RdbPredicates: Predicates, getRdbStore: async () => store } };
    if (name.endsWith('/ServerConfig')) return { SERVER_ENABLED: false };
    if (name.endsWith('/ApiService') || name.endsWith('/ApiModels')) return {};
    if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
    if (name.endsWith('/CouponPresentation')) return require(path.join(models, 'CouponPresentation.ets'));
    throw new Error('Unexpected coupon dependency: ' + name);
  });
  await service.initializeCouponManager({});
  service.setCurrentCouponUser('a');
  assert.equal(await service.getUnusedCouponCount(), 1);
  assert.equal(await service.useCoupon(2), false);
  assert.equal(await service.useCoupon(4), false);
  const uses = await Promise.all([service.useCoupon(1), service.useCoupon(1)]);
  assert.equal(uses.filter(Boolean).length, 1);
  assert.equal(await service.getUnusedCouponCount(), 0);
  assert.equal(await service.restoreCoupon(1), true);
  assert.equal(await service.getUnusedCouponCount(), 1);
});

test('detail claims only after saving and purchase sends original price once', async () => {
  let coupons = [];
  let savingSucceeds = false;
  let claims = 0;
  const routes = [];
  const notices = [];
  let release;
  let pending = Promise.resolve();
  const Page = loadController('entry/src/main/ets/pages/ProductDetailPage.ets', 'ProductDetailPage', '  @Builder', name => {
    if (name === '@ohos.router') return { default: { pushUrl: async params => { routes.push(params); await pending; } } };
    if (name === '@ohos.promptAction') return { default: { showToast: value => notices.push(value.message) } };
    if (name.endsWith('/CouponManager')) return { getAllCoupons: async () => coupons,
      addCoupon: async value => { claims++; if (savingSucceeds) coupons.push({ ...value, id: 1, isUsed: false, claimedAt: '' }); return savingSucceeds; } };
    if (name.endsWith('/ProductCardPresentation')) return { hasValidProductOptions };
    if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
    if (name.endsWith('/CouponPresentation')) return require(path.join(models, 'CouponPresentation.ets'));
    if (name.endsWith('/CouponDialog') || name.endsWith('/AIChatDialog')) return { default: () => ({}) };
    if (name.endsWith('/FavoritesManager')) return { FavoritesManager: {} };
    if (name.endsWith('/CartManager')) return { CartManager: {} };
    if (name.endsWith('/UserManager') || name.endsWith('/CommentManager') || name.endsWith('/FootprintManager') ||
      name.endsWith('/Comment') || name === '@ohos.inputMethod') return {};
    throw new Error('Unexpected detail dependency: ' + name);
  }, { CustomDialogController: class { close() {} }, DialogAlignment: { Bottom: 1 }, Scroller: class {} });
  const page = new Page();
  page.currentUsername = 'a';
  page.product = { ...catalogue.find(item => item.id === 'product_001'), price: '¥4000' };
  await page.checkCoupon();
  assert.equal(page.hasCoupon, true);
  assert.equal(await page.claimCoupon(), false);
  assert.equal(page.isCouponClaimed, false);
  assert.equal(notices.length, 0, 'failed persistence cannot toast success');
  savingSucceeds = true;
  assert.equal(await page.claimCoupon(), true);
  assert.equal(page.isCouponClaimed, true);
  assert.equal(await page.claimCoupon(), true);
  assert.equal(claims, 2, 'existing available coupon is not inserted again');
  page.buyQuantity = 2;
  pending = new Promise(resolve => { release = resolve; });
  const buying = page.purchase(true);
  await page.purchase(true);
  assert.equal(routes.length, 1);
  assert.equal(routes[0].params.baseTotal, 8000);
  assert.equal(routes[0].params.items[0].price, '¥4000');
  assert.equal(routes[0].params.appliedDiscount, 0);
  release(); await buying;
});

test('coupon dialog stays open on failure and ignores repeated taps during save', async () => {
  const Dialog = loadController('entry/src/main/ets/view/CouponDialog.ets', 'CouponDialog', '  build()', () => ({}));
  const dialog = new Dialog();
  let closed = 0;
  let calls = 0;
  let resolve;
  dialog.controller = { close: () => closed++ };
  dialog.onReceive = async () => { calls++; return await new Promise(done => { resolve = done; }); };
  const first = dialog.receive();
  await dialog.receive();
  assert.equal(calls, 1);
  resolve(false); await first;
  assert.equal(closed, 0);
  assert.ok(dialog.error);
  dialog.onReceive = async () => true;
  await dialog.receive();
  assert.equal(closed, 1);
  assert.equal(dialog.receiving, false);
});

test('cancelled order reports failed coupon return honestly and never restores twice', async () => {
  const order = { orderId: 1, isCancelled: false, couponUsed: true, usedCouponId: 7 };
  let returned = 0;
  const notices = [];
  const Page = loadController('entry/src/main/ets/pages/OrderListPage.ets', 'OrderListPage', '  build()', name => {
    if (name.endsWith('/OrderManager')) return { OrderManager: { getOrders: () => [order], cancelOrder: async () => { order.isCancelled = true; return true; } } };
    if (name.endsWith('/CouponManager')) return { restoreCoupon: async () => { returned++; return false; } };
    if (name === '@ohos.promptAction') return { default: { showToast: value => notices.push(value.message) } };
    if (name.endsWith('/ProductResources')) return { getCatalogueImage };
    if (name.endsWith('/ProfileDashboardModel')) return { filterProfileOrders, normalizeOrderFilter };
    if (name.endsWith('/Theme')) return { Theme: { accent: '#CF461C' } };
    if (name === '@ohos.router' || name.endsWith('/CartManager')) return {};
    throw new Error('Unexpected order-list dependency: ' + name);
  });
  const page = new Page();
  await page.cancel(1);
  assert.equal(returned, 1);
  assert.ok(notices[0].includes('未退回'));
  assert.equal(page.cancelling, false);
  await page.cancel(1);
  assert.equal(returned, 1, 'repeated cancel cannot revive a coupon already returned and reused');
});

test('profile order shortcuts filter actual placed and cancelled orders without inventing delivery states', () => {
  const orders = [
    { orderId: 1, isCancelled: false },
    { orderId: 2, isCancelled: true },
    { orderId: 3 }
  ];
  assert.deepEqual(filterProfileOrders(orders, 'all').map(order => order.orderId), [1, 2, 3]);
  assert.deepEqual(filterProfileOrders(orders, 'active').map(order => order.orderId), [1, 3]);
  assert.deepEqual(filterProfileOrders(orders, 'cancelled').map(order => order.orderId), [2]);
  assert.equal(normalizeOrderFilter('shipped'), 'all');
  orders[0].isCancelled = true;
  assert.deepEqual(filterProfileOrders(orders, 'active').map(order => order.orderId), [3]);
  assert.deepEqual(filterProfileOrders(orders, 'cancelled').map(order => order.orderId), [1, 2]);
  assert.deepEqual(filterProfileOrders([], 'active'), []);
  assert.equal(orders.length, 3);
});

test('profile counters handle empty, invalid and large values', () => {
  for (const value of [0, -1, NaN, Infinity]) assert.equal(profileCount(value), '0');
  assert.equal(profileCount(7), '7');
  assert.equal(profileCount(99), '99');
  assert.equal(profileCount(100), '99+');
});

test('first launch, interrupted onboarding and completed launches route correctly', () => {
  const settings = new ExperienceSettings();
  assert.equal(initialExperiencePage(settings, true), 'pages/OnboardingPage');
  settings.step = 3;
  assert.equal(initialExperiencePage(settings, false), 'pages/OnboardingPage');
  settings.completed = true;
  assert.equal(initialExperiencePage(settings, true), 'pages/MainPage');
  assert.equal(initialExperiencePage(settings, false), 'pages/LoginPage');
});

test('launch promotion respects its toggle and exits into the existing welcome and login flow', () => {
  const settings = new ExperienceSettings();
  assert.equal(initialLaunchPage(settings, false), 'pages/SplashPage');
  assert.equal(initialExperiencePage(settings, false), 'pages/OnboardingPage');
  settings.completed = true;
  assert.equal(initialLaunchPage(settings, true), 'pages/SplashPage');
  assert.equal(initialExperiencePage(settings, true), 'pages/MainPage');
  assert.equal(initialExperiencePage(settings, false), 'pages/LoginPage');
  settings.showWelcomeOnLaunch = true;
  assert.equal(initialExperiencePage(settings, true), 'pages/OnboardingPage');
  settings.showLaunchPromotion = false;
  assert.equal(initialLaunchPage(settings, true), 'pages/OnboardingPage');
  settings.showWelcomeOnLaunch = false;
  assert.equal(initialLaunchPage(settings, true), 'pages/MainPage');
  assert.equal(initialLaunchPage(settings, false), 'pages/LoginPage');
  assert.equal(parseExperience('{}').showLaunchPromotion, true);
  assert.equal(parseExperience('{"showLaunchPromotion":false}').showLaunchPromotion, false);
});

test('splash countdown pauses in background and permits only one navigation until an explicit failure', () => {
  const timer = new SplashCountdown();
  assert.equal(timer.seconds(100), 4);
  timer.resume(1000);
  assert.equal(timer.seconds(1999), 4);
  assert.equal(timer.seconds(2000), 3);
  timer.pause(2500);
  assert.equal(timer.seconds(50000), 3);
  timer.resume(50000);
  assert.equal(timer.seconds(51500), 1);
  assert.equal(timer.seconds(52500), 0);
  assert.equal(timer.tryLeave(), true);
  assert.equal(timer.tryLeave(), false);
  timer.navigationFailed();
  assert.equal(timer.tryLeave(), true);
  assert.equal(timer.tryLeave(), false);
  const skip = new SplashCountdown();
  skip.resume(0);
  assert.equal(skip.tryLeave(), true, 'skip is available immediately');
  assert.equal(skip.tryLeave(), false, 'a second ad click cannot push another page');
});

test('promotional placements point to existing products and working catalogue or coupon pages', () => {
  const pages = JSON.parse(fs.readFileSync(path.join(root, 'entry/src/main/resources/base/profile/main_pages.json'), 'utf8')).src;
  for (const promotion of mallPromotions) {
    assert.ok(pages.includes(promotion.page));
    const product = catalogue.find(item => item.id === promotion.productId);
    assert.ok(product, promotion.productId);
    assert.equal(promotionProduct(promotion.productId), product);
    assert.equal(promotionById(promotion.id), promotion);
    if (promotion.page === 'pages/SearchResultPage') assert.ok(query({ sort: promotion.sort }).length > 0);
  }
  assert.ok(pages.includes('pages/SplashPage'));
  assert.equal(promotionById('unknown').id, 'new-arrivals');
});

test('pending splash activity opens once after entry, routes correctly and does not loop after a failure', async () => {
  const appState = new Map([['pendingPromotionId', 'new-arrivals']]);
  const calls = [];
  let release;
  let navigation = new Promise(resolve => { release = resolve; });
  const fakeRouter = { pushUrl: async options => {
    calls.push(JSON.parse(JSON.stringify(options)));
    await navigation;
  } };
  const mod = { exports: {} };
  const source = fs.readFileSync(path.join(root, 'entry/src/main/ets/common/utils/PromotionNavigator.ets'), 'utf8');
  const compiled = ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText;
  vm.runInNewContext(compiled, {
    module: mod, exports: mod.exports,
    require(name) {
      if (name === '@ohos.router') return { default: fakeRouter };
      if (name.endsWith('/PromotionModel')) return require(path.join(models, 'PromotionModel.ets'));
      throw new Error('Unexpected promotion dependency: ' + name);
    },
    AppStorage: { get: key => appState.get(key), setOrCreate: (key, value) => appState.set(key, value) }
  });
  const { openPromotion, openPendingPromotion } = mod.exports;
  const first = openPendingPromotion();
  await openPromotion('coupons');
  assert.equal(appState.get('pendingPromotionId'), '');
  assert.equal(await openPendingPromotion(), true);
  assert.equal(calls.length, 1, 'another page-show cannot consume the same pending click');
  release();
  assert.equal(await first, true);
  assert.deepEqual(calls[0], { url: 'pages/SearchResultPage', params: { keyword: '', sort: 'new' } });
  navigation = Promise.resolve();
  await openPromotion('good-price');
  assert.deepEqual(calls[1], { url: 'pages/SearchResultPage', params: { keyword: '', sort: 'asc' } });
  await openPromotion('coupons');
  assert.equal(calls[2].url, 'pages/CouponListPage');
  appState.set('pendingPromotionId', 'new-arrivals');
  navigation = Promise.reject(new Error('injected router failure'));
  assert.equal(await openPendingPromotion(), false, 'caller can display a retry message');
  assert.equal(appState.get('pendingPromotionId'), '');
  assert.equal(await openPendingPromotion(), true);
  assert.equal(calls.length, 4, 'returning to main does not reopen a failed activity automatically');
  navigation = Promise.resolve();
  await openPromotion('new-arrivals');
  assert.equal(calls.length, 5, 'explicit retry from the home activity still works');
});

test('welcome replay starts at page one and can be disabled without losing completed onboarding', () => {
  const settings = parseExperience(JSON.stringify({ completed: true, step: 3, showWelcomeOnLaunch: true,
    careMode: true, interests: [5, 8], personalized: false }));
  assert.equal(initialExperiencePage(settings, true), 'pages/OnboardingPage');
  assert.equal(initialExperiencePage(settings, false), 'pages/OnboardingPage');
  assert.equal(initialExperienceStep(settings, false), 0);
  assert.equal(initialExperienceStep(settings, true), 0);
  settings.showWelcomeOnLaunch = false;
  assert.equal(initialExperiencePage(settings, true), 'pages/MainPage');
  assert.equal(initialExperiencePage(settings, false), 'pages/LoginPage');
  assert.equal(settings.completed, true);
  assert.equal(settings.careMode, true);
  assert.equal(settings.personalized, false);
  assert.deepEqual(settings.interests, [5, 8]);
  settings.completed = false;
  settings.step = 2;
  assert.equal(initialExperiencePage(settings, true), 'pages/OnboardingPage');
  assert.equal(initialExperienceStep(settings, false), 2);
  assert.equal(initialExperienceStep(settings, true), 0);
});

test('existing settings keep welcome replay off and malformed replay values are rejected', () => {
  for (const raw of ['{}', '{"completed":true}', '{"showWelcomeOnLaunch":"true"}',
    '{"showWelcomeOnLaunch":1}', '{"showWelcomeOnLaunch":null}']) {
    assert.equal(parseExperience(raw).showWelcomeOnLaunch, false);
  }
  assert.equal(parseExperience('{"showWelcomeOnLaunch":true}').showWelcomeOnLaunch, true);
});

test('experience preferences recover malformed data and reject invalid category IDs', () => {
  for (const raw of ['broken', 'null', '42', '[]']) {
    assert.equal(parseExperience(raw).completed, false);
    assert.equal(parseExperience(raw).careMode, false);
  }
  const settings = parseExperience(JSON.stringify({
    completed: true, careMode: true, personalized: false, step: 18,
    interests: [5, 5, 9, 0, -1, 1.5, '4', 100]
  }));
  assert.deepEqual(settings.interests, [5, 9]);
  assert.equal(settings.step, 3);
  assert.equal(settings.careMode, true);
  assert.equal(settings.personalized, false);
});

test('interest ranking keeps all products, respects explicit price order and leaves catalogue untouched', () => {
  const before = ids(catalogue);
  const ranked = query({ preferredCategories: [5, 8] });
  assert.deepEqual(ids(ranked), [
    ...ids(catalogue.filter(item => [5, 8].includes(item.categoryId))),
    ...ids(catalogue.filter(item => ![5, 8].includes(item.categoryId)))
  ]);
  assert.equal(new Set(ids(ranked)).size, catalogue.length);
  assert.deepEqual(ids(query({ preferredCategories: [5], sort: 'asc' })), ids(query({ sort: 'asc' })));
  assert.deepEqual(ids(query({ preferredCategories: [], category: 2 })), ids(query({ category: 2 })));
  assert.deepEqual(ids(catalogue), before);
});

test('recommendation refresh changes the visible batch repeatedly without losing or duplicating products', () => {
  const original = ids(catalogue);
  let displayed = query();
  for (const random of [() => 0, () => 0.5, () => 0.999999, () => 0.999999]) {
    const previous = ids(displayed);
    const recommendationIds = refreshRecommendationOrder(displayed, [], random);
    displayed = query({ recommendationIds });
    assert.notEqual(displayed[0].id, previous[0]);
    assert.ok(ids(displayed.slice(0, 8)).some(id => !previous.slice(0, 8).includes(id)));
    assert.deepEqual(ids(displayed).slice().sort(), original.slice().sort());
    assert.equal(new Set(ids(displayed)).size, original.length);
    assert.deepEqual(ids(query({ recommendationIds })), ids(displayed), 'layout rebuild keeps the chosen batch');
  }
  assert.deepEqual(ids(catalogue), original);
});

test('refreshed recommendations honor interests, filters and explicit price sorting', () => {
  const preferredCategories = [5, 8];
  const current = query({ preferredCategories });
  const recommendationIds = refreshRecommendationOrder(current, preferredCategories, () => 0.999999);
  const refreshed = query({ preferredCategories, recommendationIds });
  const preferredCount = current.filter(item => preferredCategories.includes(item.categoryId)).length;
  assert.ok(refreshed.slice(0, preferredCount).every(item => preferredCategories.includes(item.categoryId)));
  assert.ok(refreshed.slice(preferredCount).every(item => !preferredCategories.includes(item.categoryId)));
  assert.notDeepEqual(ids(refreshed.slice(0, 8)), ids(current.slice(0, 8)));
  for (const filters of [{ category: 1 }, { keyword: 'huawei' }, { channel: 1 }, { channel: 2 }, { sort: 'new' }]) {
    const filtered = query(filters);
    const order = refreshRecommendationOrder(filtered, [], () => 0.999999);
    const next = query({ ...filters, recommendationIds: order });
    assert.deepEqual(ids(next).slice().sort(), ids(filtered).slice().sort());
    if (filtered.length > 1) assert.notEqual(next[0].id, filtered[0].id);
  }
  for (const filters of [{ sort: 'asc' }, { sort: 'desc' }, { channel: 3 }]) {
    assert.deepEqual(ids(query({ ...filters, preferredCategories, recommendationIds })), ids(query(filters)));
  }
});

test('refresh handles empty and single-item feeds and pagination restarts with the new order', () => {
  assert.deepEqual(refreshRecommendationOrder([], [], () => 0), []);
  assert.deepEqual(refreshRecommendationOrder(catalogue.slice(0, 1), [], () => 0), ids(catalogue.slice(0, 1)));
  const pair = catalogue.slice(0, 2);
  assert.deepEqual(refreshRecommendationOrder(pair, [], () => 0.999999), ids(pair).reverse());
  const feed = new ProductFeed();
  feed.reset(catalogue);
  feed.nextPage();
  const recommendationIds = refreshRecommendationOrder(catalogue, [], () => 0.5);
  const refreshed = query({ recommendationIds });
  const items = feed.reset(refreshed);
  assert.equal(items.length, 8);
  assert.equal(feed.loadedCount(), 8);
  assert.deepEqual(ids(items), ids(refreshed.slice(0, 8)));
  while (feed.hasMore()) items.push(...feed.nextPage());
  assert.deepEqual(ids(items), ids(refreshed));
  assert.equal(new Set(ids(items)).size, catalogue.length);
  assert.deepEqual(feed.nextPage(), []);
});

test('experience drafts and completion survive restart; failed flush keeps last published settings', async () => {
  let disk = '{}';
  let cache = disk;
  let failFlush = false;
  const appState = new Map();
  const prefs = {
    get: async () => cache,
    put: async (_key, value) => { cache = value; },
    flush: async () => { if (failFlush) throw new Error('disk unavailable'); disk = cache; }
  };
  const source = fs.readFileSync(path.join(root, 'entry/src/main/ets/common/utils/ExperienceManager.ets'), 'utf8');
  const compiled = ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText;
  function loadManager() {
    const mod = { exports: {} };
    vm.runInNewContext(compiled, {
      module: mod, exports: mod.exports,
      require(name) {
        if (name === '@kit.ArkData') return { preferences: { getPreferences: async () => prefs } };
        if (name.endsWith('/ExperienceSettings')) return require(path.join(models, 'ExperienceSettings.ets'));
        throw new Error('Unexpected dependency: ' + name);
      },
      AppStorage: { get: key => appState.get(key), setOrCreate: (key, value) => appState.set(key, value) }
    });
    return mod.exports.ExperienceManager;
  }
  let manager = loadManager();
  await manager.init({});
  const draft = new ExperienceSettings();
  draft.step = 2;
  draft.careMode = true;
  draft.interests = [5];
  assert.equal(await manager.save(draft), true);
  cache = disk;
  manager = loadManager();
  await manager.init({});
  assert.equal(manager.snapshot().step, 2);
  assert.equal(manager.snapshot().completed, false);
  assert.equal(appState.get('careMode'), true);
  const final = manager.snapshot();
  final.completed = true;
  final.step = 3;
  final.showWelcomeOnLaunch = true;
  final.showLaunchPromotion = false;
  assert.equal(await manager.save(final), true);
  const revision = appState.get('experienceRevision');
  failFlush = true;
  const changed = manager.snapshot();
  changed.careMode = false;
  changed.showWelcomeOnLaunch = false;
  changed.showLaunchPromotion = true;
  changed.interests.push(9);
  assert.equal(await manager.save(changed), false);
  assert.equal(appState.get('experienceRevision'), revision);
  assert.equal(appState.get('careMode'), true);
  assert.deepEqual(manager.snapshot().interests, [5]);
  assert.equal(manager.snapshot().showWelcomeOnLaunch, true);
  assert.equal(manager.snapshot().showLaunchPromotion, false);
  assert.equal(cache, disk);
  cache = disk;
  manager = loadManager();
  await manager.init({});
  assert.equal(manager.snapshot().completed, true);
  assert.equal(manager.snapshot().careMode, true);
  assert.equal(manager.snapshot().showWelcomeOnLaunch, true);
  assert.equal(manager.snapshot().showLaunchPromotion, false);
  assert.equal(initialLaunchPage(manager.snapshot(), true), 'pages/OnboardingPage');
  assert.equal(initialExperiencePage(manager.snapshot(), true), 'pages/OnboardingPage');
  assert.equal(initialExperienceStep(manager.snapshot(), false), 0);
  failFlush = false;
  const replayPage = manager.snapshot();
  replayPage.step = 1;
  assert.equal(await manager.save(replayPage), true);
  cache = disk;
  manager = loadManager();
  await manager.init({});
  assert.equal(manager.snapshot().completed, true);
  assert.equal(manager.snapshot().showWelcomeOnLaunch, true);
  assert.equal(manager.snapshot().showLaunchPromotion, false);
  assert.equal(initialExperienceStep(manager.snapshot(), false), 0);
});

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

test('pagination delivers every product once in order and ends with no extra items', () => {
  const feed = new ProductFeed();
  const products = feed.reset(catalogue);
  assert.equal(feed.loadedCount(), 8);
  assert.equal(products.length, 8);
  assert.equal(feed.totalCount(), catalogue.length);
  while (feed.hasMore()) products.push(...feed.nextPage());
  assert.equal(feed.loadedCount(), catalogue.length);
  assert.deepEqual(ids(products), ids(catalogue));
  assert.equal(new Set(ids(products)).size, products.length);
  assert.deepEqual(feed.nextPage(), []);
});

test('odd final product is preserved and empty/reset feeds discard the previous page', () => {
  const feed = new ProductFeed();
  feed.reset(catalogue);
  feed.nextPage();
  const odd = feed.reset(catalogue.slice(0, 3));
  assert.equal(odd.length, 3);
  assert.deepEqual(ids(odd), ids(catalogue.slice(0, 3)));
  assert.equal(feed.hasMore(), false);
  assert.deepEqual(feed.reset([]), []);
  assert.equal(feed.totalCount(), 0);
  assert.equal(feed.loadedCount(), 0);
  assert.equal(feed.hasMore(), false);
});

test('refresh resets to the first page and isolates its source array', () => {
  const feed = new ProductFeed();
  const source = catalogue.slice();
  const initialKeys = ids(feed.reset(source));
  source.length = 0;
  assert.equal(feed.totalCount(), catalogue.length);
  feed.nextPage();
  assert.deepEqual(ids(feed.reset(catalogue)), initialKeys);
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

test('lazy data source appends products and notifies each registered listener once', () => {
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
  assert.equal(dataSource.getData(initial.length).id, next[0].id);
  assert.equal(notifications, 1);
  dataSource.unregisterDataChangeListener(listener);
  dataSource.notifyDataReload();
  assert.equal(notifications, 1);
});

test('product cards show meaningful tags without ambiguous legacy discounts or repeated filler', () => {
  for (const product of catalogue) {
    const tags = productTags(product);
    assert.ok(tags.length <= 3);
    assert.equal(new Set(tags.map((tag) => tag.text)).size, tags.length);
    assert.ok(tags.every((tag) => tag.text.trim() && tag.text !== '商品'));
    if (/^[\d.,]+$/.test(product.discount)) assert.equal(productSubtitle(product), '');
    if (/^限时省\d/.test(product.discount)) {
      assert.ok(tags.some((tag) => tag.text === product.discount && tag.kind === 'offer'));
      assert.equal(productSubtitle(product), '');
    }
  }
  const apple = catalogue.find((item) => item.id === 'orange_apple');
  assert.ok(productTags(apple).some((tag) => tag.text === '6个装' && tag.kind === 'spec'));
});

test('quick add requires actual options for multi-variant products and supports single/default options', () => {
  const apple = catalogue.find((item) => item.id === 'orange_apple');
  const shoe = catalogue.find((item) => item.id === 'orange_sneaker');
  const phone = catalogue.find((item) => item.id === 'product_001');
  assert.equal(needsProductOptions(apple), false);
  assert.equal(needsProductOptions(shoe), true);
  assert.equal(needsProductOptions(phone), true);
  assert.equal(hasValidProductOptions(apple, '默认', '6个装'), true);
  assert.equal(hasValidProductOptions(shoe, '白红', ''), false);
  assert.equal(hasValidProductOptions(shoe, '白红', '99'), false);
  assert.equal(hasValidProductOptions(shoe, '白红', '40'), true);
  assert.equal(hasValidProductOptions(phone, '', phone.capacities[0]), false);
  assert.equal(hasValidProductOptions(phone, phone.colors[0], phone.capacities[0]), true);
});

test('checkout totals keep decimal cents exact and discount breakdown balances', () => {
  const totals = checkoutTotals([
    { name: 'A', price: '¥49.90', originalPrice: '¥59.90', quantity: 3 },
    { name: 'B', price: '￥1,299.99', originalPrice: '¥1000', quantity: 2 }
  ], 80.5);
  assert.deepEqual(totals, { productTotal: 2779.68, productDiscount: 30,
    subtotal: 2749.68, couponDiscount: 80.5, payable: 2669.18 });
  assert.equal(checkoutTotals([{ name: 'A', price: '¥0.1', quantity: 3 }]).subtotal, 0.3);
  assert.equal(checkoutTotals([{ name: 'A', price: '¥10', quantity: 1 }], 200).couponDiscount, 10);
  assert.equal(checkoutTotals([{ name: 'A', price: '¥10', quantity: 1 }], -3).payable, 10);
  assert.equal(checkoutTotals([{ name: 'A', price: '¥10', quantity: NaN }]).subtotal, 0);
});

test('coupon eligibility uses category subtotal, expiry day and actual discount', () => {
  const phone = { id: 'product_001', name: '手机', price: '¥500', quantity: 2, categoryId: 1 };
  const apple = { id: 'orange_apple', name: '苹果', price: '¥50', quantity: 2, categoryId: 5 };
  const offer = { amount: 200, minSpend: 1000, productCategory: '数码产品', expiryDate: '2026-12-09', isUsed: false };
  const noon = new Date('2026-12-09T12:00:00').getTime();
  assert.equal(couponDiscountFor(offer, [phone, apple], noon), 200);
  assert.equal(couponDiscountFor({ ...offer, minSpend: 1050 }, [phone, apple], noon), 0);
  assert.equal(couponDiscountFor(offer, [apple], noon), 0);
  assert.equal(couponDiscountFor({ ...offer, productCategory: '1' }, [phone], noon), 200);
  assert.equal(couponDiscountFor(offer, [{ ...phone, id: '001', categoryId: undefined }], noon), 200);
  assert.equal(couponDiscountFor(offer, [phone], new Date('2026-12-10T00:00:00').getTime()), 0);
  assert.equal(couponDiscountFor({ ...offer, expiryDate: 'bad' }, [phone], noon), 0);
  assert.equal(couponDiscountFor({ ...offer, isUsed: true }, [phone], noon), 0);
  assert.equal(couponDiscountFor({ ...offer, minSpend: 0, productCategory: 'ALL' }, [apple], noon), 100);
});

test('quantity drafts preserve blank edits and clamp committed values without ambiguous specs', () => {
  assert.equal(quantityFromDraft('', 12), 12);
  assert.equal(quantityFromDraft('24', 12), 24);
  assert.equal(quantityFromDraft('0', 12), 1);
  assert.equal(quantityFromDraft('999', 12), 99);
  assert.equal(quantityFromDraft('1.5', 12), 12);
  assert.equal(quantityFromDraft('120', 120), 120, 'focusing an inherited quantity must not silently reduce it');
  assert.equal(cartOptionLabel('默认', '6个装'), '6个装');
  assert.equal(cartOptionLabel('', ''), '默认规格');
  assert.equal(cartOptionLabel('白红', '40'), '白红 · 40');
});

test('quantity dialog commits only after confirmation and keeps failed edits available for retry', async () => {
  const Dialog = loadController('entry/src/main/ets/view/QuantityDialog.ets', 'QuantityDialog', '  build()', name => {
    if (name.endsWith('/CheckoutSummary')) return { quantityFromDraft };
    return {};
  });
  const dialog = new Dialog();
  let closes = 0;
  let fail = true;
  let release;
  let pending = Promise.resolve();
  const saved = [];
  dialog.controller = { close: () => closes++ };
  dialog.initialQuantity = 12;
  dialog.onConfirm = async quantity => { saved.push(quantity); await pending; return !fail; };
  dialog.aboutToAppear();
  assert.equal(dialog.quantityText, '12');
  dialog.quantityText = '24';
  dialog.cancel();
  assert.deepEqual(saved, [], 'cancel leaves the cart quantity unchanged');
  assert.equal(closes, 1);
  dialog.aboutToAppear();
  dialog.quantityText = '';
  await dialog.confirm();
  assert.deepEqual(saved, [], 'blank or unchanged input does not require a save');
  assert.equal(closes, 2);
  dialog.quantityText = '24';
  await dialog.confirm();
  assert.equal(closes, 2, 'failed persistence keeps the editor open');
  assert.equal(dialog.saving, false);
  fail = false;
  pending = new Promise(resolve => { release = resolve; });
  const confirming = dialog.confirm();
  await dialog.confirm();
  dialog.cancel();
  assert.deepEqual(saved, [24, 24], 'repeated confirmation while saving is ignored');
  assert.equal(closes, 2);
  release();
  await confirming;
  assert.equal(closes, 3);
  pending = Promise.resolve();
  dialog.quantityText = '999';
  await dialog.confirm();
  assert.equal(saved.at(-1), 99);
  dialog.quantityText = '0';
  await dialog.confirm();
  assert.equal(saved.at(-1), 1);
});

test('cart decrement from one requests deletion without saving zero', async () => {
  const updates = [];
  const Item = loadController('entry/src/main/ets/pages/CartPage.ets', 'CartItemView', '  @Builder', name => {
    if (name.endsWith('/CartManager')) return { CartManager: { updateQuantity: async (id, quantity) => {
      updates.push([id, quantity]); return true;
    } } };
    return {};
  });
  const item = new Item();
  item.cartId = 7;
  item.cartList = [{ cartId: 7, quantity: 2 }];
  let confirmations = 0;
  item.onRemove = () => confirmations++;
  await item.decreaseQuantity();
  assert.deepEqual(updates, [[7, 1]]);
  assert.equal(confirmations, 0);
  item.cartList = [{ cartId: 7, quantity: 1 }];
  await item.decreaseQuantity();
  assert.equal(confirmations, 1);
  assert.equal(item.cartList[0].quantity, 1);
  assert.deepEqual(updates, [[7, 1]], 'zero is never saved while the removal prompt is open');
  item.cartSaving = true;
  await item.decreaseQuantity();
  assert.equal(confirmations, 1);
});

test('cart checkout uses selected saved quantities and deletion requires explicit confirmation', async () => {
  const routes = [];
  const removals = [];
  const Page = loadController('entry/src/main/ets/pages/CartPage.ets', 'CartView', '  @Builder', name => {
    if (name === '@ohos.router') return { default: { pushUrl: async route => routes.push(route) } };
    if (name.endsWith('/Theme')) return { Theme: { muted: '#666666', accent: '#FF5500' } };
    if (name.endsWith('/CheckoutSummary')) return { checkoutTotals, couponDiscountFor };
    if (name.endsWith('/CouponManager')) return { getAllCoupons: async () => [] };
    if (name.endsWith('/CartManager')) return { CartManager: { removeSelectedItems: async ids => {
      removals.push(Array.from(ids)); return true;
    } } };
    return {};
  });
  const page = new Page();
  let prompt;
  page.getUIContext = () => ({ showAlertDialog: value => { prompt = value; },
    getPromptAction: () => ({ showToast() {} }) });
  page.cartList = [
    { cartId: 7, id: 'orange_apple', name: '苹果', price: '¥49.90', quantity: 3,
      selectedColor: '默认', selectedCapacity: '6个装', isSelected: true },
    { cartId: 8, id: 'orange_ball', name: '篮球', price: '¥89', quantity: 2, isSelected: false }
  ];
  page.refresh();
  await page.checkAvailableCoupons();
  await page.checkout();
  assert.equal(routes.length, 1, 'checkout does not require opening a quantity input');
  assert.equal(routes[0].url, 'pages/PaymentPage');
  assert.equal(routes[0].params.items.length, 1);
  assert.equal(routes[0].params.items[0].quantity, 3);
  assert.equal(routes[0].params.items[0].selectedCapacity, '6个装');
  assert.equal(routes[0].params.baseTotal, 149.7);
  assert.deepEqual(Array.from(routes[0].params.cartIds), [7]);
  page.cartSaving = true;
  await page.checkout();
  assert.equal(routes.length, 1, 'pending cart saves cannot send stale quantities to checkout');
  page.cartSaving = false;
  page.confirmRemove([7], '删除商品？');
  assert.deepEqual(removals, []);
  prompt.primaryButton.action();
  assert.deepEqual(removals, [], 'keeping an item does not mutate the cart');
  prompt.secondaryButton.action();
  await Promise.resolve();
  assert.deepEqual(removals, [[7]]);
});

test('product cards support repeated additions and reopen variant selection', async () => {
  let count = 0;
  let fail = false;
  let release;
  let pending = Promise.resolve();
  let optionsOpened = 0;
  const Card = loadController('entry/src/main/ets/view/FlowItemComponent.ets', 'FlowItemComponent', '  @Builder', name => {
    if (name.endsWith('/HomeViewModel')) return { waterFlowData: catalogue };
    if (name.endsWith('/ProductCardPresentation')) return { needsProductOptions };
    if (name.endsWith('/UserManager')) return { UserManager: { getCurrentUser: async () => ({ username: 'buyer' }) } };
    if (name.endsWith('/FavoritesManager')) return { FavoritesManager: { isFavoritedSync: () => false } };
    if (name.endsWith('/QuickAddDialog')) return { default: () => ({}) };
    if (name.endsWith('/CartManager')) return { CartManager: { addToCart: async (_item, quantity) => {
      await pending; if (fail) throw new Error('save failed'); count += quantity; return true;
    } } };
    return {};
  }, { CustomDialogController: class { open() { optionsOpened++; } close() {} }, DialogAlignment: { Bottom: 1 } });
  const card = new Card();
  card.item = catalogue.find(item => item.id === 'orange_apple');
  card.getUIContext = () => ({ getPromptAction: () => ({ showToast() {} }) });
  await card.quickAdd();
  await card.quickAdd();
  assert.equal(count, 2);
  card.aboutToDisappear();
  card.aboutToAppear();
  await card.quickAdd();
  assert.equal(count, 3);
  fail = true;
  await card.quickAdd();
  assert.equal(card.adding, false, 'failed saves release the button for retry');
  fail = false;
  pending = new Promise(resolve => { release = resolve; });
  const adding = card.quickAdd();
  await card.quickAdd();
  release();
  await adding;
  assert.equal(count, 4, 'a tap during an unfinished save does not duplicate an addition');
  card.item = catalogue.find(item => item.id === 'orange_sneaker');
  await card.quickAdd();
  await card.quickAdd();
  assert.equal(optionsOpened, 2);
  assert.equal(count, 4, 'opening options never silently adds a default variant');
});

test('settings preview merges saved preferences with unsaved draft fields', () => {
  const before = parseExperience('{"completed":true,"interests":[5,8]}');
  const draft = parseExperience(JSON.stringify(before));
  draft.showLaunchPromotion = false;
  const latest = parseExperience(JSON.stringify(before));
  latest.careMode = true;
  latest.interests = [2];
  const merged = mergeExperienceDraft(before, draft, latest);
  assert.equal(merged.showLaunchPromotion, false);
  assert.equal(merged.careMode, true);
  assert.deepEqual(merged.interests, [2]);
  assert.equal(merged.completed, true);
  assert.equal(sameExperiencePreferences(merged, latest), false);
  const reordered = parseExperience(JSON.stringify(before));
  reordered.interests.reverse();
  assert.equal(sameExperiencePreferences(before, reordered), true);
  draft.interests = [9];
  assert.deepEqual(mergeExperienceDraft(before, draft, latest).interests, [9]);
});

test('actual cart persists quick additions, merges matching specs and rolls back a failed save', async () => {
  const stored = new Map();
  const appState = new Map();
  let failWrite = false;
  const fakePreferences = {
    get: async (key, fallback) => stored.get(key) ?? fallback,
    put: async (key, value) => {
      if (failWrite) throw new Error('injected storage failure');
      stored.set(key, value);
    },
    flush: async () => {}
  };
  const cartModule = { exports: {} };
  const cartSource = fs.readFileSync(path.join(root, 'entry/src/main/ets/common/utils/CartManager.ets'), 'utf8');
  const compiled = ts.transpileModule(cartSource, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText;
  vm.runInNewContext(compiled, {
    module: cartModule, exports: cartModule.exports,
    require: (name) => {
      if (name === '@kit.ArkData') return { preferences: { getPreferences: async () => fakePreferences } };
      if (name.endsWith('/ServerConfig')) return { SERVER_ENABLED: false };
      if (name.endsWith('/ApiService')) return { CartApi: {} };
      if (name.endsWith('/ApiModels')) return { CartItemInfo: class {} };
      if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
      throw new Error('Unexpected CartManager dependency: ' + name);
    },
    AppStorage: { get: (key) => appState.get(key), setOrCreate: (key, value) => appState.set(key, value) },
    console: { info() {}, log() {}, warn() {}, error() {} }
  });
  const { CartManager } = cartModule.exports;
  const apple = catalogue.find((item) => item.id === 'orange_apple');
  const shoe = catalogue.find((item) => item.id === 'orange_sneaker');
  assert.equal(await CartManager.addToCart(apple, 1, '默认', '6个装'), false);
  await CartManager.init({});
  await CartManager.loadUserCart('coursework_test');
  assert.equal(await CartManager.addToCart(apple, 1, '默认', '6个装'), true);
  assert.equal(await CartManager.addToCart(apple, 1, '默认', '6个装'), true);
  assert.equal(CartManager.getCartItems().length, 1);
  assert.equal(CartManager.getCartItems()[0].quantity, 2);
  assert.equal(CartManager.getTotalPrice(), 99.8);
  assert.equal(await CartManager.addToCart(shoe, 2, '白红', '40'), true);
  assert.equal(await CartManager.addToCart(shoe, 1, '白红', '41'), true);
  assert.equal(CartManager.getCartItems().length, 3);
  const snapshot = JSON.stringify(CartManager.getCartItems());
  assert.equal(stored.get('cart_coursework_test'), snapshot);
  failWrite = true;
  assert.equal(await CartManager.addToCart(apple, 1, '默认', '6个装'), false);
  assert.equal(JSON.stringify(CartManager.getCartItems()), snapshot);
  assert.equal(JSON.stringify(appState.get('shopping_cart_list')), snapshot);
  failWrite = false;
  assert.equal(await CartManager.addToCart(apple, 0, '默认', '6个装'), false);
  assert.equal(await CartManager.addToCart(apple, 1.5, '默认', '6个装'), false);
  await CartManager.loadUserCart('coursework_test');
  assert.equal(JSON.stringify(CartManager.getCartItems()), snapshot);
});

test('cart edits commit atomically, reject overlap, recover failed flush and isolate sign-out', async () => {
  const stored = new Map();
  const cache = new Map();
  const appState = new Map();
  let failFlush = false;
  let release;
  let pending = Promise.resolve();
  const prefs = {
    get: async (key, fallback) => cache.get(key) ?? stored.get(key) ?? fallback,
    put: async (key, value) => { cache.set(key, value); },
    flush: async () => {
      await pending;
      if (failFlush) throw new Error('injected flush failure');
      for (const [key, value] of cache) stored.set(key, value);
    }
  };
  const mod = { exports: {} };
  const source = fs.readFileSync(path.join(root, 'entry/src/main/ets/common/utils/CartManager.ets'), 'utf8');
  vm.runInNewContext(ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText, {
    module: mod, exports: mod.exports,
    require(name) {
      if (name === '@kit.ArkData') return { preferences: { getPreferences: async () => prefs } };
      if (name.endsWith('/ServerConfig')) return { SERVER_ENABLED: false };
      if (name.endsWith('/ApiService')) return { CartApi: {} };
      if (name.endsWith('/ApiModels')) return { CartItemInfo: class {} };
      if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
      throw new Error('Unexpected cart dependency: ' + name);
    },
    AppStorage: { get: key => appState.get(key), setOrCreate: (key, value) => appState.set(key, value) },
    console: { info() {}, log() {}, warn() {}, error() {} }
  });
  const { CartManager } = mod.exports;
  await CartManager.init({});
  await CartManager.loadUserCart('a');
  const apple = catalogue.find(item => item.id === 'orange_apple');
  const shoe = catalogue.find(item => item.id === 'orange_sneaker');
  await CartManager.addToCart(apple, 1, '默认', '6个装');
  await CartManager.addToCart(shoe, 1, '白红', '40');
  const [first, second] = CartManager.getCartItems().map(item => item.cartId);
  const original = JSON.stringify(CartManager.getCartItems());
  failFlush = true;
  for (const edit of [() => CartManager.updateQuantity(first, 7), () => CartManager.toggleSelection(first),
    () => CartManager.removeSelectedItems([first, second]), () => CartManager.setAllSelection(false)]) {
    assert.equal(await edit(), false);
    assert.equal(JSON.stringify(CartManager.getCartItems()), original);
    assert.equal(JSON.stringify(appState.get('shopping_cart_list')), original);
    assert.equal(cache.get('cart_a'), stored.get('cart_a'));
  }
  await CartManager.loadUserCart('a');
  assert.equal(JSON.stringify(CartManager.getCartItems()), original);
  failFlush = false;
  for (const value of [0, -1, 1.5, NaN, 100]) assert.equal(await CartManager.updateQuantity(first, value), false);
  pending = new Promise(resolve => { release = resolve; });
  const edit = CartManager.updateQuantity(first, 9);
  assert.equal(appState.get('cartSaving'), true);
  assert.equal(await CartManager.removeFromCart(second), false);
  assert.equal(CartManager.getCartItems()[0].quantity, 1);
  release();
  assert.equal(await edit, true);
  assert.equal(CartManager.getCartItems()[0].quantity, 9);
  assert.equal(appState.get('cartSaving'), false);
  pending = Promise.resolve();
  assert.equal(await CartManager.removeSelectedItems([first, second]), true);
  assert.equal(CartManager.getCartItems().length, 0);
  assert.equal(stored.get('cart_a'), '[]');
  await CartManager.addToCart(apple, 1, '默认', '6个装');
  const id = CartManager.getCartItems()[0].cartId;
  pending = new Promise(resolve => { release = resolve; });
  const delayed = CartManager.updateQuantity(id, 2);
  CartManager.clearSession();
  release();
  await delayed;
  assert.equal(CartManager.getCurrentUsername(), '');
  assert.equal(CartManager.getCartItems().length, 0);
  assert.equal(appState.get('shopping_cart_list').length, 0);
});

test('orders publish only after durable save and failed cancellation preserves the placed order', async () => {
  let disk = '[]';
  let cache = disk;
  let failFlush = true;
  const appState = new Map();
  const prefs = { get: async () => cache, put: async (_key, value) => { cache = value; },
    flush: async () => { if (failFlush) throw new Error('disk full'); disk = cache; } };
  const mod = { exports: {} };
  const source = fs.readFileSync(path.join(root, 'entry/src/main/ets/common/utils/OrderManager.ets'), 'utf8');
  vm.runInNewContext(ts.transpileModule(source, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText, {
    module: mod, exports: mod.exports,
    require(name) {
      if (name === '@kit.ArkData') return { preferences: { getPreferences: async () => prefs } };
      if (name.endsWith('/ServerConfig')) return { SERVER_ENABLED: false };
      if (name.endsWith('/ApiService')) return { OrderApi: {} };
      if (name.endsWith('/ApiModels')) return {};
      if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
      throw new Error('Unexpected order dependency: ' + name);
    },
    AppStorage: { get: key => appState.get(key), setOrCreate: (key, value) => appState.set(key, value) },
    console: { info() {}, log() {}, warn() {}, error() {} }
  });
  const { OrderManager } = mod.exports;
  await OrderManager.init({});
  await OrderManager.loadUserOrders('a');
  const params = { items: [{ name: 'A', price: '¥49.90', quantity: 3 }], baseTotal: 999,
    couponUsed: true, couponAmount: 20, paymentMethod: 'wechat' };
  assert.equal(await OrderManager.createOrder(params), null);
  assert.equal(OrderManager.getOrders().length, 0);
  assert.equal(appState.get('orders_list').length, 0);
  assert.equal(cache, disk);
  failFlush = false;
  const order = await OrderManager.createOrder(params);
  assert.equal(order.baseTotal, 149.7);
  assert.equal(order.finalTotal, 129.7);
  failFlush = true;
  assert.equal(await OrderManager.cancelOrder(order.orderId), false);
  assert.equal(OrderManager.getOrders()[0].isCancelled, false);
  assert.equal(cache, disk);
  failFlush = false;
  assert.equal(await OrderManager.cancelOrder(order.orderId), true);
  assert.equal(JSON.parse(disk)[0].isCancelled, true);
  OrderManager.clearSession();
  assert.equal(OrderManager.getOrders().length, 0);
  assert.equal(appState.get('orders_list').length, 0);
});

test('checkout restores coupon on failed order and retries navigation without paying twice', async () => {
  // Exercise actual page controller methods; native ArkUI layout is checked by assembleHap.
  const file = fs.readFileSync(path.join(root, 'entry/src/main/ets/pages/PaymentPage.ets'), 'utf8');
  const controller = file.slice(0, file.indexOf('  @Builder'))
    .replace(/^\s*@(Entry|Component)\s*$/gm, '')
    .replace(/@(State|StorageProp|StorageLink)(\([^\n]*?\))?\s*/g, '')
    .replace('struct PaymentPage', 'export class PaymentPage') + '\n}';
  const mod = { exports: {} };
  const coupon = { id: 7, amount: 20, minSpend: 0, productCategory: '', expiryDate: '', isUsed: false };
  const params = { items: [{ name: 'A', price: '¥50', quantity: 2 }], baseTotal: 999,
    fromCart: true, cartIds: [1], appliedDiscount: 20 };
  let creates = 0;
  let uses = 0;
  let restores = 0;
  let navigations = 0;
  let removals = 0;
  let failOrder = true;
  let failRouter = true;
  let release;
  let pending = Promise.resolve();
  vm.runInNewContext(ts.transpileModule(controller, {
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 }
  }).outputText, {
    module: mod, exports: mod.exports,
    require(name) {
      if (name === '@ohos.router') return { default: { getParams: () => params, replaceUrl: async () => {
        navigations++; if (failRouter) throw new Error('injected navigation failure');
      } } };
      if (name === '@ohos.promptAction') return { default: { showToast() {} } };
      if (name.endsWith('/ProductResources')) return { getCatalogueImage() {} };
      if (name.endsWith('/CartManager')) return { CartManager: { removeSelectedItems: async () => { removals++; return true; } } };
      if (name.endsWith('/OrderManager')) return { OrderManager: { createOrder: async () => {
        creates++; await pending; return failOrder ? null : { orderId: 1 };
      } } };
      if (name.endsWith('/CouponManager')) return {
        findBestCoupon: async () => coupon,
        useCoupon: async () => { uses++; return true; },
        restoreCoupon: async () => { restores++; return true; }
      };
      if (name.endsWith('/CheckoutSummary')) return require(path.join(models, 'CheckoutSummary.ets'));
      throw new Error('Unexpected payment dependency: ' + name);
    },
    console: { info() {}, log() {}, warn() {}, error() {} }
  });
  const page = new mod.exports.PaymentPage();
  await page.aboutToAppear();
  assert.equal(page.baseTotal, 100, 'recomputes total from actual items');
  assert.equal(page.getFinalTotal(), 80);
  await page.handleSimulatedPayment();
  assert.equal(restores, 1);
  assert.equal(page.orderCreated, false);
  assert.equal(removals, 0);
  failOrder = false;
  pending = new Promise(resolve => { release = resolve; });
  const paying = page.handleSimulatedPayment();
  await page.handleSimulatedPayment();
  assert.equal(page.onBackPress(), true);
  release();
  await paying;
  assert.equal(page.orderCreated, true);
  assert.equal(removals, 1);
  assert.equal(navigations, 1);
  assert.equal(creates, 2);
  failRouter = false;
  await page.handleSimulatedPayment();
  assert.equal(navigations, 2);
  assert.equal(creates, 2, 'view-orders retry cannot create another order');
  assert.equal(uses, 2, 'coupon is not consumed again on navigation retry');
  assert.equal(page.isProcessing, false);
});
