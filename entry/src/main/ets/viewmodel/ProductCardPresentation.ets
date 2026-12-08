import { IProductItem, ProductTag } from './ProductItem';

/** Display only meaningful catalogue facts; ambiguous legacy numbers are not offers. */
export function productSubtitle(product: IProductItem): string {
  const text = product.discount.trim();
  if (/^限时省/.test(text) || /^[\d.,]+$/.test(text)) return '';
  return text;
}

export function productTags(product: IProductItem): ProductTag[] {
  const tags: ProductTag[] = [];
  const discount = product.discount.trim();
  const promotion = product.promotion.trim();
  if (/^限时省\d/.test(discount)) {
    tags.push({ text: discount, kind: 'offer' });
  }
  if (promotion && promotion !== '商品' && !(promotion === '限时' && tags.length > 0)) {
    tags.push({ text: promotion, kind: promotion === '新品' ? 'new' :
      (promotion === '限时' || promotion.includes('好价') ? 'offer' : 'feature') });
  }
  for (const tag of product.cardTags || []) {
    if (tag.text.trim() && !tags.some((existing: ProductTag) => existing.text === tag.text)) {
      tags.push(tag);
    }
  }
  const colors = product.colors || [];
  const capacities = product.capacities || [];
  let specification = '';
  if (capacities.length > 1) {
    specification = capacities.length + (product.categoryId === 8 ? '码可选' : '款可选');
  } else if (capacities.length === 1 && !['标准款', '官方标配', '默认'].includes(capacities[0])) {
    specification = capacities[0];
  } else if (colors.length > 1) {
    specification = colors.length + '色可选';
  }
  if (specification && !tags.some((tag: ProductTag) => tag.text === specification)) {
    tags.push({ text: specification, kind: 'spec' });
  }
  return tags.slice(0, 3);
}

export function needsProductOptions(product: IProductItem): boolean {
  return (product.colors?.length || 0) > 1 || (product.capacities?.length || 0) > 1;
}

export function hasValidProductOptions(product: IProductItem, color: string, capacity: string): boolean {
  const colors = product.colors || [];
  const capacities = product.capacities || [];
  return (colors.length === 0 ? color === '默认' : colors.includes(color)) &&
    (capacities.length === 0 ? capacity === '默认' : capacities.includes(capacity));
}
