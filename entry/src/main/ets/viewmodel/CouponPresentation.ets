import { CouponOffer, couponExpiryTime, priceCents } from './CheckoutSummary';
import { IProductItem } from './ProductItem';
import { categoryNames } from './CategoryItem';

export type CouponState = 'available' | 'used' | 'expired' | 'invalid';

export interface CouponRecord extends CouponOffer {
  id: number;
  name: string;
  claimedAt: string;
}

export interface CouponGroup {
  key: string;
  coupon: CouponRecord;
  count: number;
  state: CouponState;
}

export function couponState(coupon: CouponOffer, now: number = Date.now()): CouponState {
  if (!Number.isFinite(coupon.amount) || coupon.amount <= 0 || !Number.isFinite(coupon.minSpend) || coupon.minSpend < 0 ||
    Number.isNaN(couponExpiryTime(coupon.expiryDate))) return 'invalid';
  if (coupon.isUsed) return 'used';
  return couponExpiryTime(coupon.expiryDate) < now ? 'expired' : 'available';
}

export function groupCoupons(coupons: CouponRecord[], now: number = Date.now()): CouponGroup[] {
  const groups: CouponGroup[] = [];
  coupons.forEach((coupon: CouponRecord) => {
    const state = couponState(coupon, now);
    const key = JSON.stringify([coupon.name, coupon.amount, coupon.minSpend, coupon.productCategory, coupon.expiryDate, state]);
    const found = groups.find(group => group.key === key);
    if (found) found.count += 1;
    else groups.push({ key: key, coupon: coupon, count: 1, state: state });
  });
  const states: CouponState[] = ['available', 'used', 'expired', 'invalid'];
  return groups.sort((a, b) => states.indexOf(a.state) - states.indexOf(b.state) ||
    couponExpiryTime(a.coupon.expiryDate) - couponExpiryTime(b.coupon.expiryDate) || a.coupon.id - b.coupon.id);
}

export function couponCategoryLabel(value: string): string {
  const category = (value || '').trim();
  if (!category || ['all', '全部', '全品类', '0'].includes(category.toLowerCase())) return '全品类';
  return /^\d+$/.test(category) ? (categoryNames[Number(category)] || '指定品类') : category;
}

export function couponExpiryLabel(value: string): string {
  if (!(value || '').trim()) return '无固定到期日';
  const time = couponExpiryTime(value);
  if (Number.isNaN(time)) return '有效期异常';
  const date = new Date(time);
  return date.getFullYear() + '.' + (date.getMonth() + 1).toString().padStart(2, '0') + '.' +
    date.getDate().toString().padStart(2, '0') + ' 到期';
}

export function canClaimDigitalCoupon(product: IProductItem): boolean {
  return [1, 2].includes(product.categoryId) && priceCents(product.price) >= 300000;
}

export function hasDigitalCoupon(coupons: CouponRecord[], now: number = Date.now()): boolean {
  return coupons.some(coupon => coupon.name === '数码产品专属优惠券' && coupon.amount === 200 &&
    coupon.minSpend === 3000 && coupon.productCategory === '数码产品' && couponState(coupon, now) === 'available');
}
