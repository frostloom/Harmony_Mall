import router from '@ohos.router';
import { promotionById } from '../../viewmodel/PromotionModel';

let openingPromotion: boolean = false;

export async function openPromotion(id: string): Promise<void> {
  if (openingPromotion) return;
  openingPromotion = true;
  try {
    const promotion = promotionById(id);
    await router.pushUrl({
      url: promotion.page,
      params: { keyword: '', sort: promotion.sort, tab: promotion.tab === 1 ? 1 : 0 }
    });
  } finally { openingPromotion = false; }
}

/** A splash click waits until welcome/login has completed and the main page exists. */
export async function openPendingPromotion(): Promise<boolean> {
  const id = AppStorage.get<string>('pendingPromotionId') || '';
  if (!id) return true;
  AppStorage.setOrCreate('pendingPromotionId', '');
  try {
    await openPromotion(id);
    return true;
  } catch (_) {
    // Keep an explicit retry path in the home activity area, not another automatic navigation loop.
    return false;
  }
}
