import { waterFlowData } from './HomeViewModel';
import { IProductItem } from './ProductItem';

export interface MallPromotion {
  id: string;
  title: string;
  subtitle: string;
  action: string;
  productId: string;
  page: string;
  sort: string;
  tab?: number;
}

export const mallPromotions: MallPromotion[] = [
  { id: 'new-arrivals', title: '好物焕新季', subtitle: '给日常，加一点新鲜感', action: '逛上新',
    productId: 'orange_backpack', page: 'pages/SearchResultPage', sort: 'new' },
  { id: 'good-price', title: '日常好物，轻松挑', subtitle: '好价专区 · 按价格挑好物', action: '去看看',
    productId: 'orange_apple', page: 'pages/SearchResultPage', sort: 'asc' },
  { id: 'coupons', title: '福利中心', subtitle: '限时秒杀与好券，先看看再挑喜欢的', action: '看福利',
    productId: 'orange_sneaker', page: 'pages/BenefitsPage', sort: '', tab: 1 }
];

export function promotionById(id: string): MallPromotion {
  return mallPromotions.find((item: MallPromotion) => item.id === id) || mallPromotions[0];
}

export function promotionProduct(id: string): IProductItem {
  return waterFlowData.find((item: IProductItem) => item.id === id) || waterFlowData[0];
}

/** Count only foreground time; lock navigation so timeout, skip and tap cannot route twice. */
export class SplashCountdown {
  private remainingMs: number = 4000;
  private resumedAt: number = -1;
  private leaving: boolean = false;

  resume(now: number): void {
    if (!this.leaving && this.resumedAt < 0) this.resumedAt = now;
  }

  pause(now: number): void {
    if (this.resumedAt >= 0) {
      this.remainingMs = Math.max(0, this.remainingMs - Math.max(0, now - this.resumedAt));
      this.resumedAt = -1;
    }
  }

  seconds(now: number): number {
    const elapsed = this.resumedAt >= 0 ? Math.max(0, now - this.resumedAt) : 0;
    return Math.max(0, Math.ceil((this.remainingMs - elapsed) / 1000));
  }

  tryLeave(): boolean {
    if (this.leaving) return false;
    this.leaving = true;
    return true;
  }

  navigationFailed(): void { this.leaving = false; }
}
