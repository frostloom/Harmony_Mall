/**
 * Merchant workspace APIs that are not part of the customer MarketApi:
 * Java catalog product publishing/styling (/api/products) and seckill
 * configuration on the mall's seckill catalog (/api/seckill/*).
 */
import { httpClient, HttpResponse } from './HttpClient';

export class SellerVariant {
  skuId: number = 0;
  variantKey: string = '';
  name: string = '';
  spec: string = '';
  priceCents: number = 0;
  sortOrder: number = 0;
}

export class SellerProduct {
  productId: number = 0;
  shopId: number = 0;
  name: string = '';
  spec: string = '';
  priceCents: number = 0;
  status: string = '';
  version: number = 0;
  priceVersion: number = 0;
  category: string = '';
  attributes: Record<string, string> = {};
  variants: SellerVariant[] = [];

  styleLabel(): string {
    return this.attributes['风格'] || '简约';
  }

  coverLabel(): string {
    return this.attributes['封面风格'] || '暖橙';
  }
}

export class SellerProductForm {
  name: string = '';
  spec: string = '';
  priceCents: number = 0;
  category: string = '';
  style: string = '简约';
  cover: string = '暖橙';
}

export class SellerSeckillGood {
  id: number = 0;
  type: string = 'general';
  name: string = '';
  subtitle: string = '';
  priceCent: number = 0;
  origPriceCent: number = 0;
  stock: number = 0;
  saleMode: string = '';
  saleModeVersion: number = 0;
  onSale: boolean = false;
}

export class SellerSeckillPromotion {
  activityId: number = 0;
  goodsId: number = 0;
  ordinaryPriceCent: number = 0;
  seckillPriceCent: number = 0;
  quantity: number = 0;
  startAtMs: number = 0;
  endAtMs: number = 0;
  promotionVersion: number = 0;
  saleModeVersion: number = 0;
  promotionState: string = '';
}

export class SellerSeckillForm {
  goodsId: number = 0;
  expectedSaleModeVersion: number = 0;
  seckillPriceCent: number = 0;
  quantity: number = 0;
  startAtMs: number = 0;
  endAtMs: number = 0;
}

function ok(response: HttpResponse): boolean {
  return response.code >= 200 && response.code < 300;
}

function parseObject(data: string): Record<string, Object> | null {
  try {
    const parsed = JSON.parse(data) as Object;
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as Record<string, Object>;
    }
  } catch (_) {}
  return null;
}

function asList(data: string): Record<string, Object>[] {
  try {
    const parsed = JSON.parse(data) as Object;
    if (Array.isArray(parsed)) return parsed as Record<string, Object>[];
    if (parsed && typeof parsed === 'object') {
      const items = (parsed as Record<string, Object>)['items'];
      if (Array.isArray(items)) return items as Record<string, Object>[];
    }
  } catch (_) {}
  return [];
}

function apiMessage(response: HttpResponse, fallback: string): string {
  const data = parseObject(response.data);
  if (data) {
    const error = data['error'];
    if (typeof error === 'string' && error.length > 0) return error;
    if (error && typeof error === 'object') {
      const msg = (error as Record<string, Object>)['message'];
      if (typeof msg === 'string' && msg.length > 0) return msg;
    }
    const message = data['message'];
    if (typeof message === 'string' && message.length > 0) return message;
  }
  return fallback;
}

function textOf(data: Record<string, Object>, key: string, fallback: string = ''): string {
  const value = data[key];
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  return fallback;
}

function numOf(data: Record<string, Object>, key: string, fallback: number = 0): number {
  const value = data[key];
  if (typeof value === 'number') return value;
  if (typeof value === 'string') {
    const parsed = Number(value);
    if (!Number.isNaN(parsed)) return parsed;
  }
  return fallback;
}

function attributesOf(raw: Object | undefined): Record<string, string> {
  const result: Record<string, string> = {};
  if (raw && typeof raw === 'object') {
    const source = raw as Record<string, Object>;
    const keys = Object.keys(source);
    for (let i = 0; i < keys.length; i++) {
      const value = source[keys[i]];
      if (value !== undefined && value !== null) result[keys[i]] = String(value);
    }
  }
  return result;
}

function buildAttributes(style: string, cover: string): Record<string, string> {
  const attrs: Record<string, string> = {};
  attrs['品牌'] = '好物';
  attrs['风格'] = style;
  attrs['封面风格'] = cover;
  return attrs;
}

function mapVariant(raw: Record<string, Object>): SellerVariant {
  const item = new SellerVariant();
  item.skuId = numOf(raw, 'skuId');
  item.variantKey = textOf(raw, 'variantKey');
  item.name = textOf(raw, 'name');
  item.spec = textOf(raw, 'spec');
  item.priceCents = numOf(raw, 'priceCents');
  item.sortOrder = numOf(raw, 'sortOrder');
  return item;
}

function mapProduct(raw: Record<string, Object>): SellerProduct {
  const item = new SellerProduct();
  item.productId = numOf(raw, 'productId');
  item.shopId = numOf(raw, 'shopId');
  item.name = textOf(raw, 'name');
  item.spec = textOf(raw, 'spec');
  item.priceCents = numOf(raw, 'priceCents');
  item.status = textOf(raw, 'status');
  item.version = numOf(raw, 'version');
  item.priceVersion = numOf(raw, 'priceVersion');
  item.category = textOf(raw, 'category');
  item.attributes = attributesOf(raw['attributes']);
  const variants = raw['variants'];
  if (variants && Array.isArray(variants)) {
    const list = variants as Object[];
    for (let i = 0; i < list.length; i++) {
      item.variants.push(mapVariant(list[i] as Record<string, Object>));
    }
  }
  return item;
}

function mapGood(raw: Record<string, Object>): SellerSeckillGood {
  const item = new SellerSeckillGood();
  item.id = numOf(raw, 'id');
  item.type = textOf(raw, 'type', 'general');
  item.name = textOf(raw, 'name');
  item.subtitle = textOf(raw, 'subtitle');
  item.priceCent = numOf(raw, 'price_cent');
  item.origPriceCent = numOf(raw, 'orig_price_cent');
  item.stock = numOf(raw, 'stock');
  item.saleMode = textOf(raw, 'sale_mode', 'ordinary');
  item.saleModeVersion = numOf(raw, 'sale_mode_version');
  item.onSale = raw['on_sale'] === true;
  return item;
}

function mapPromotion(raw: Record<string, Object>): SellerSeckillPromotion {
  const item = new SellerSeckillPromotion();
  item.activityId = numOf(raw, 'activity_id');
  item.goodsId = numOf(raw, 'goods_id');
  item.ordinaryPriceCent = numOf(raw, 'ordinary_price_cent');
  item.seckillPriceCent = numOf(raw, 'seckill_price_cent');
  item.quantity = numOf(raw, 'quantity');
  item.startAtMs = numOf(raw, 'start_at_ms');
  item.endAtMs = numOf(raw, 'end_at_ms');
  item.promotionVersion = numOf(raw, 'promotion_version');
  item.saleModeVersion = numOf(raw, 'sale_mode_version');
  item.promotionState = textOf(raw, 'promotion_state');
  return item;
}

class CreateProductBody {
  shopId: number = 0;
  name: string = '';
  spec: string = '';
  priceCents: number = 0;
  aiProduct: boolean = false;
  entitlementKind: string = 'NONE';
  attributes: Record<string, string> = {};
  category: string = '';

  constructor(shopId: number, form: SellerProductForm, attributes: Record<string, string>) {
    this.shopId = shopId;
    this.name = form.name;
    this.spec = form.spec;
    this.priceCents = form.priceCents;
    this.category = form.category;
    this.attributes = attributes;
  }
}

class UpdateProductBody {
  expectedVersion: number = 0;
  name: string = '';
  spec: string = '';
  aiProduct: boolean = false;
  entitlementKind: string = 'NONE';
  attributes: Record<string, string> = {};
  category: string = '';

  constructor(expectedVersion: number, product: SellerProduct, attributes: Record<string, string>) {
    this.expectedVersion = expectedVersion;
    this.name = product.name;
    this.spec = product.spec;
    this.category = product.category;
    this.attributes = attributes;
  }
}

class VersionBody {
  expectedVersion: number = 0;

  constructor(expectedVersion: number) {
    this.expectedVersion = expectedVersion;
  }
}

class ReviewBody {
  decision: string = 'APPROVE';
  expectedVersion: number = 0;

  constructor(expectedVersion: number) {
    this.expectedVersion = expectedVersion;
  }
}

class VariantBody {
  variantKey: string = '';
  name: string = '';
  spec: string = '';
  attributes: Record<string, string> = {};
  priceCents: number = 0;
  sortOrder: number = 0;

  constructor(variantKey: string, name: string, spec: string, attributes: Record<string, string>,
    priceCents: number, sortOrder: number) {
    this.variantKey = variantKey;
    this.name = name;
    this.spec = spec;
    this.attributes = attributes;
    this.priceCents = priceCents;
    this.sortOrder = sortOrder;
  }
}

class ConfigureSeckillBody {
  goods_id: number = 0;
  expected_sale_mode_version: number = 0;
  seckill_price_cent: number = 0;
  quantity: number = 0;
  start_at_ms: number = 0;
  end_at_ms: number = 0;

  constructor(form: SellerSeckillForm) {
    this.goods_id = form.goodsId;
    this.expected_sale_mode_version = form.expectedSaleModeVersion;
    this.seckill_price_cent = form.seckillPriceCent;
    this.quantity = form.quantity;
    this.start_at_ms = form.startAtMs;
    this.end_at_ms = form.endAtMs;
  }
}

class StopSeckillBody {
  expected_promotion_version: number = 0;

  constructor(expectedPromotionVersion: number) {
    this.expected_promotion_version = expectedPromotionVersion;
  }
}

export class SellerApi {
  static buildAttributes(style: string, cover: string): Record<string, string> {
    return buildAttributes(style, cover);
  }

  static async listProducts(shopId: number): Promise<SellerProduct[]> {
    const response = await httpClient.get('/products?shopId=' + shopId.toString());
    if (!ok(response)) throw new Error(apiMessage(response, '商品列表暂未加载，请重试'));
    const list = asList(response.data);
    const result: SellerProduct[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapProduct(list[i]));
    return result;
  }

  static async createProduct(shopId: number, form: SellerProductForm): Promise<SellerProduct> {
    const attributes = buildAttributes(form.style, form.cover);
    const response = await httpClient.post('/products',
      JSON.stringify(new CreateProductBody(shopId, form, attributes)));
    if (!ok(response)) throw new Error(apiMessage(response, '商品创建失败，请重试'));
    return mapProduct(parseObject(response.data) || {});
  }

  static async updateStyle(product: SellerProduct, style: string, cover: string): Promise<SellerProduct> {
    const attributes = buildAttributes(style, cover);
    const response = await httpClient.put('/products/' + product.productId.toString(),
      JSON.stringify(new UpdateProductBody(product.version, product, attributes)));
    if (!ok(response)) throw new Error(apiMessage(response, '样式保存失败，请重试'));
    return mapProduct(parseObject(response.data) || {});
  }

  static async submitProduct(productId: number, expectedVersion: number): Promise<SellerProduct> {
    const response = await httpClient.post('/products/' + productId.toString() + '/submit',
      JSON.stringify(new VersionBody(expectedVersion)));
    if (!ok(response)) throw new Error(apiMessage(response, '提交审核失败，请重试'));
    return mapProduct(parseObject(response.data) || {});
  }

  static async approveProduct(productId: number, expectedVersion: number): Promise<SellerProduct> {
    const response = await httpClient.post('/products/' + productId.toString() + '/review',
      JSON.stringify(new ReviewBody(expectedVersion)));
    if (!ok(response)) throw new Error(apiMessage(response, '平台审核暂未通过，商品保持待审核状态'));
    return mapProduct(parseObject(response.data) || {});
  }

  static async addStyleVariant(product: SellerProduct, style: string, cover: string,
    name: string, priceCents: number): Promise<SellerVariant> {
    const attributes = buildAttributes(style, cover);
    const variantKey = 'style-' + Date.now().toString();
    const response = await httpClient.post('/products/' + product.productId.toString() + '/variants',
      JSON.stringify(new VariantBody(variantKey, name, name, attributes, priceCents, product.variants.length)));
    if (!ok(response)) throw new Error(apiMessage(response, '风格款添加失败，请重试'));
    return mapVariant(parseObject(response.data) || {});
  }

  static async seckillCatalog(): Promise<SellerSeckillGood[]> {
    const response = await httpClient.get('/seckill/catalog');
    if (!ok(response)) throw new Error(apiMessage(response, '商城秒杀商品暂未加载，请重试'));
    const list = asList(response.data);
    const result: SellerSeckillGood[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapGood(list[i]));
    return result;
  }

  static async seckillPromotions(): Promise<SellerSeckillPromotion[]> {
    const response = await httpClient.get('/seckill/admin/activities?limit=50');
    if (!ok(response)) throw new Error(apiMessage(response, '秒杀活动暂未加载，请检查商家权限'));
    const list = asList(response.data);
    const result: SellerSeckillPromotion[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapPromotion(list[i]));
    return result;
  }

  static async configureSeckill(form: SellerSeckillForm): Promise<SellerSeckillPromotion> {
    const response = await httpClient.post('/seckill/admin/activities',
      JSON.stringify(new ConfigureSeckillBody(form)));
    if (!ok(response)) throw new Error(apiMessage(response, '秒杀设置失败，请重试'));
    return mapPromotion(parseObject(response.data) || {});
  }

  static async stopSeckill(activityId: number, expectedPromotionVersion: number): Promise<void> {
    const response = await httpClient.post('/seckill/admin/activities/' + activityId.toString() + '/stop',
      JSON.stringify(new StopSeckillBody(expectedPromotionVersion)));
    if (!ok(response)) throw new Error(apiMessage(response, '秒杀停止失败，请重试'));
  }
}
