import { waterFlowData } from './HomeViewModel';
import { categoryNames, marketCategories } from './CategoryItem';

export interface CheckoutItem {
  id?: string;
  skuId?: number;
  name: string;
  price: string;
  quantity: number;
  categoryId?: number;
  originalPrice?: string;
}

export interface CheckoutTotals {
  productTotal: number;
  productDiscount: number;
  subtotal: number;
  couponDiscount: number;
  payable: number;
}

export interface CouponOffer {
  amount: number;
  minSpend: number;
  productCategory: string;
  expiryDate: string;
  isUsed: boolean;
}

/** A calendar-only expiry includes that whole local day; blank means no expiry. */
export function couponExpiryTime(value: string): number {
  const text = (value || '').trim();
  if (!text) return Number.POSITIVE_INFINITY;
  const dateOnly = /^\d{4}-\d{2}-\d{2}$/.test(text);
  const date = new Date(dateOnly ? text + 'T23:59:59.999' : text);
  if (dateOnly && (date.getFullYear() !== Number(text.slice(0, 4)) ||
    date.getMonth() + 1 !== Number(text.slice(5, 7)) || date.getDate() !== Number(text.slice(8, 10)))) return NaN;
  return date.getTime();
}

/** Use integer cents so the total and its breakdown always agree. */
export function priceCents(value: string): number {
  const amount = Number(value.replace(/[¥￥,\s]/g, ''));
  return Number.isFinite(amount) && amount >= 0 ? Math.round(amount * 100) : 0;
}

export function checkoutTotals(items: CheckoutItem[], couponAmount: number = 0): CheckoutTotals {
  let original = 0;
  let subtotal = 0;
  items.forEach((item: CheckoutItem) => {
    if (!Number.isInteger(item.quantity) || item.quantity < 1) return;
    const current = priceCents(item.price);
    const before = item.originalPrice ? Math.max(current, priceCents(item.originalPrice)) : current;
    subtotal += current * item.quantity;
    original += before * item.quantity;
  });
  const coupon = Number.isFinite(couponAmount) ? Math.min(subtotal, Math.max(0, Math.round(couponAmount * 100))) : 0;
  return { productTotal: original / 100, productDiscount: (original - subtotal) / 100,
    subtotal: subtotal / 100, couponDiscount: coupon / 100, payable: (subtotal - coupon) / 100 };
}

function itemMatchesCategory(item: CheckoutItem, category: string): boolean {
  if (!category || ['all', '全部', '全品类', '0'].includes(category)) return true;
  const id = item.id || '';
  const catalogueId = /^\d+$/.test(id) ? 'product_' + id.padStart(3, '0') : id;
  const product = waterFlowData.find(candidate => candidate.id === catalogueId);
  const categoryId = item.categoryId || product?.categoryId || 0;
  if (category === '数码产品') return categoryId === 1 || categoryId === 2;
  if (category === categoryId.toString() || category === categoryNames[categoryId]) return true;
  const marketCategory = marketCategories.find(candidate => candidate.id === categoryId);
  return category === marketCategory?.name || item.name.toLowerCase().includes(category);
}

/** Category coupons use only matching goods to meet their minimum spend. */
export function couponDiscountFor(coupon: CouponOffer, items: CheckoutItem[], now: number = Date.now()): number {
  if (coupon.isUsed || !Number.isFinite(coupon.amount) || coupon.amount <= 0 ||
    !Number.isFinite(coupon.minSpend) || coupon.minSpend < 0) return 0;
  const expiry = couponExpiryTime(coupon.expiryDate);
  if (Number.isNaN(expiry) || expiry < now) return 0;
  const category = (coupon.productCategory || '').trim().toLowerCase();
  const subtotal = checkoutTotals(items.filter(item => itemMatchesCategory(item, category))).subtotal;
  if (Math.round(subtotal * 100) < Math.round(coupon.minSpend * 100)) return 0;
  return checkoutTotals([{ name: '', price: subtotal.toString(), quantity: 1 }], coupon.amount).couponDiscount;
}

export function quantityFromDraft(value: string, previous: number): number {
  if (value === previous.toString()) return previous;
  if (!/^\d+$/.test(value)) return previous;
  return Math.min(99, Math.max(1, Number(value)));
}

export function cartOptionLabel(color: string, capacity: string): string {
  return [color, capacity].filter(value => value && value !== '默认').join(' · ') || '默认规格';
}
