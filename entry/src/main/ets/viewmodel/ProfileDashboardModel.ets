import { IOrder } from '../common/utils/OrderManager';

export type ProfileOrderFilter = 'all' | 'active' | 'cancelled';

export function normalizeOrderFilter(value: string): ProfileOrderFilter {
  return value === 'active' || value === 'cancelled' ? value : 'all';
}

/** The local demo records placed/cancelled orders, not fulfilment or delivery states. */
export function filterProfileOrders(orders: IOrder[], filter: string): IOrder[] {
  const normalized = normalizeOrderFilter(filter);
  return orders.filter((order: IOrder) =>
    normalized === 'all' || (normalized === 'cancelled' ? order.isCancelled === true : order.isCancelled !== true));
}

export function profileCount(value: number): string {
  if (!Number.isFinite(value) || value <= 0) return '0';
  return value > 99 ? '99+' : Math.floor(value).toString();
}
