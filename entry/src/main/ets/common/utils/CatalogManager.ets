/**
 * Syncs the my-market catalog into the app's existing waterFlowData catalogue.
 * Keeps the Harmony_Mall product feeds, detail page and dialogs unchanged.
 */
import { waterFlowData } from '../../viewmodel/HomeViewModel';
import ProductItem, { IProductItem, IProductVariant } from '../../viewmodel/ProductItem';
import { httpClient } from '../network/HttpClient';
import Logger from './Logger';

export function formatYuan(cents: number): string {
  const value = cents / 100;
  if (Number.isInteger(value)) return '¥' + value.toString();
  return '¥' + value.toFixed(2).replace(/0$/, '');
}

export function parseProductNumericId(productId: string | undefined): number {
  if (!productId) return 0;
  const match = productId.match(/\d+/);
  return match ? parseInt(match[0]) : 0;
}

function categoryIdFor(name: string, spec: string): number {
  const text = (name + ' ' + spec).toLowerCase();
  if (text.includes('ai token') || text.includes('ai 月卡') || text.includes('token 充值')) return 2;
  if (text.includes('鞋') || text.includes('sneaker')) return 8;
  if (text.includes('服饰') || text.includes('卫衣') || text.includes('t恤') || text.includes('外套') || text.includes('包')) return 4;
  if (text.includes('美妆') || text.includes('护手') || text.includes('香水') || text.includes('护肤')) return 7;
  if (text.includes('食品') || text.includes('坚果') || text.includes('零食') || text.includes('咖啡')) return 3;
  if (text.includes('家居') || text.includes('杯') || text.includes('沙发') || text.includes('摆件') || text.includes('桌')) return 6;
  if (text.includes('生鲜') || text.includes('水果') || text.includes('苹果') || text.includes('虾')) return 5;
  if (text.includes('亲子') || text.includes('玩具')) return 9;
  if (text.includes('手机') || text.includes('数码') || text.includes('耳机') || text.includes('充电') || text.includes('手表') || text.includes('穿戴')) return 2;
  return 0;
}

function defaultImageFor(text: string): Resource {
  if (text.includes('手表') || text.includes('穿戴')) return $r('app.media.orange_watch');
  if (text.includes('耳机') || text.includes('headphone')) return $r('app.media.orange_headphones');
  if (text.includes('音箱') || text.includes('充电') || text.includes('手机') || text.includes('数码')) return $r('app.media.orange_speaker');
  if (text.includes('包') || text.includes('卫衣') || text.includes('服饰') || text.includes('t恤')) return $r('app.media.orange_backpack');
  if (text.includes('鞋')) return $r('app.media.orange_sneaker');
  if (text.includes('沙发') || text.includes('家具')) return $r('app.media.orange_sofa');
  if (text.includes('咖啡') || text.includes('杯') || text.includes('家居') || text.includes('植物')) return $r('app.media.orange_plant');
  if (text.includes('美妆') || text.includes('护手') || text.includes('香水')) return $r('app.media.orange_perfume');
  if (text.includes('食品') || text.includes('坚果') || text.includes('水果') || text.includes('苹果')) return $r('app.media.orange_apple');
  return $r('app.media.orange_ball');
}

function coverStyleOf(rawAttributes: Object | undefined): string {
  if (!rawAttributes || typeof rawAttributes !== 'object') return '';
  const attrs = rawAttributes as Record<string, Object>;
  const cover = attrs['封面风格'];
  return typeof cover === 'string' ? cover : '';
}

function imageFor(productName: string, category: string, rawAttributes?: Object): Resource {
  const text = (productName + ' ' + category);
  if (text.includes('AI Token') || text.includes('AI 月卡') || text.includes('AI 权益') || category.includes('AI 服务')) {
    return $r('app.media.haowu_brand_mark');
  }
  const cover = coverStyleOf(rawAttributes);
  if (cover === '清新') return $r('app.media.orange_plant');
  if (cover === '深蓝') return $r('app.media.orange_speaker');
  if (cover === '黑白') return $r('app.media.orange_headphones');
  if (cover === '自然') return $r('app.media.orange_apple');
  return defaultImageFor(text);
}

function descriptionFor(data: Record<string, Object>, spec: string): string {
  const parts: string[] = [];
  if (spec && spec.length > 0) parts.push(spec);
  const attrs = data['attributes'] as Record<string, Object> | null;
  if (attrs) {
    const keys = Object.keys(attrs);
    for (let i = 0; i < keys.length && i < 3; i++) {
      const value = attrs[keys[i]];
      if (value !== undefined && value !== null && String(value).length > 0) {
        parts.push(keys[i] + '：' + String(value));
      }
    }
  }
  const shopName = (data['shopName'] as string) || '';
  if (shopName.length > 0) parts.push(shopName);
  return parts.join(' · ');
}

function mapProduct(data: Record<string, Object>): IProductItem {
  const productId = (data['productId'] as number) || 0;
  const name = (data['name'] as string) || '商品';
  const spec = (data['spec'] as string) || '';
  const category = (data['category'] as string) || '';
  const baseSkuId = (data['skuId'] as number) || productId;
  const basePriceCents = (data['priceCents'] as number) || 0;
  const rawVariants = data['variants'] as Object[] | null;
  const variants: IProductVariant[] = [];
  if (rawVariants && Array.isArray(rawVariants)) {
    for (let i = 0; i < rawVariants.length; i++) {
      const raw = rawVariants[i] as Record<string, Object>;
      variants.push({
        skuId: (raw['skuId'] as number) || baseSkuId,
        name: (raw['name'] as string) || '默认规格',
        spec: (raw['spec'] as string) || spec,
        priceCents: (raw['priceCents'] as number) || basePriceCents,
        availableStock: (raw['availableStock'] as number) || 0
      });
    }
  }
  if (variants.length === 0) {
    variants.push({
      skuId: baseSkuId,
      name: '默认规格',
      spec: spec,
      priceCents: basePriceCents,
      availableStock: (data['availableStock'] as number) || 0
    });
  }
  const first = variants[0];
  const colors: string[] = [];
  for (let i = 0; i < variants.length; i++) {
    if (!colors.includes(variants[i].name)) colors.push(variants[i].name);
  }
  const listingPriceCents = data['priceCents'] !== undefined ? (data['priceCents'] as number) : first.priceCents;
  const item: IProductItem = {
    id: 'product_' + productId.toString(),
    productId: productId,
    skuId: first.skuId,
    image_url: imageFor(name, category, data['attributes']),
    name: name,
    discount: spec,
    price: formatYuan(listingPriceCents),
    promotion: category,
    bonus_points: '',
    categoryId: categoryIdFor(name + ' ' + category, spec),
    description: descriptionFor(data, spec),
    colors: colors,
    capacities: [],
    variants: variants,
    availableStock: (data['availableStock'] as number) || 0,
    shopName: (data['shopName'] as string) || '',
    shopId: (data['shopId'] as number) || 0,
    rawPriceCents: listingPriceCents,
    entitlementKind: (data['entitlementKind'] as string) || 'NONE'
  };
  return item;
}

export class CatalogManager {
  private static syncing: boolean = false;

  static async syncCatalog(): Promise<boolean> {
    if (CatalogManager.syncing) return false;
    CatalogManager.syncing = true;
    try {
      const response = await httpClient.get('/catalog/products?limit=100');
      if (response.code !== 200) {
        Logger.warn('CatalogManager', `Catalog request failed: HTTP ${response.code}`);
        return false;
      }
      const raw = JSON.parse(response.data) as Object[];
      if (!Array.isArray(raw) || raw.length === 0) return false;
      const mapped: ProductItem[] = [];
      for (let i = 0; i < raw.length; i++) {
        mapped.push(new ProductItem(mapProduct(raw[i] as Record<string, Object>)));
      }
      waterFlowData.splice(0, waterFlowData.length, ...mapped);
      AppStorage.setOrCreate('catalogRevision', (AppStorage.get<number>('catalogRevision') || 0) + 1);
      Logger.info('CatalogManager', `Synced ${mapped.length} products from my-market`);
      return true;
    } catch (err) {
      Logger.warn('CatalogManager', `Catalog sync failed: ${JSON.stringify(err)}`);
      return false;
    } finally {
      CatalogManager.syncing = false;
    }
  }

  static variantFor(product: IProductItem, color: string, capacity: string): IProductVariant | null {
    const variants = product.variants || [];
    if (variants.length === 0) return null;
    let target = color;
    if (!target || target === '默认') {
      target = variants[0].name;
    }
    for (let i = 0; i < variants.length; i++) {
      if (variants[i].name === target || variants[i].spec === target) return variants[i];
    }
    return variants[0];
  }

  static skuIdFor(product: IProductItem, color: string, capacity: string): number {
    const variant = CatalogManager.variantFor(product, color, capacity);
    if (variant) return variant.skuId;
    if (product.skuId && product.skuId > 0) return product.skuId;
    return parseProductNumericId(product.id);
  }

  static priceFor(product: IProductItem, color: string, capacity: string): string {
    const variant = CatalogManager.variantFor(product, color, capacity);
    if (variant && variant.priceCents > 0) return formatYuan(variant.priceCents);
    return product.price;
  }

  static variantBySku(productId: string, skuId: number): IProductVariant | null {
    const id = productId.startsWith('product_') ? productId : 'product_' + productId;
    const product = waterFlowData.find((item: ProductItem) => item.id === id);
    if (!product || !product.variants) return null;
    for (let i = 0; i < product.variants.length; i++) {
      if (product.variants[i].skuId === skuId) return product.variants[i];
    }
    return null;
  }
}
