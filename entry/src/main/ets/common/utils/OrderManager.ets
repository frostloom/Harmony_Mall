export interface IOrderItem {
  id?: string;
  name: string;
  price: string;
  quantity: number;
  image_url?: Resource | string;
  selectedColor?: string;
  selectedCapacity?: string;
}

export type PaymentChannel = 'wechat' | 'alipay';

export interface IOrder {
  orderId: number;
  items: IOrderItem[];
  baseTotal: number;
  couponUsed: boolean;
  couponAmount: number;
  usedCouponId?: number; // 使用的优惠券ID，取消订单时退回
  finalTotal: number;
  paymentMethod: PaymentChannel;
  createdAt: string;
  isCancelled?: boolean; // 是否已取消
}

export interface IPaymentPageParams {
  items: IOrderItem[];
  baseTotal: number;
  appliedDiscount?: number;
  suggestedCouponAmount?: number;
  fromCart?: boolean;
  cartIds?: number[];
  paymentMethod: PaymentChannel;
}

export interface ICreateOrderParams {
  items: IOrderItem[];
  baseTotal: number;
  couponUsed: boolean;
  couponAmount: number;
  usedCouponId?: number;
  paymentMethod: PaymentChannel;
}

export class OrderManager {
  private static readonly STORAGE_KEY = 'orders_list';

  static getOrders(): IOrder[] {
    return AppStorage.Get<IOrder[]>(OrderManager.STORAGE_KEY) || [];
  }

  static addOrder(order: IOrder): void {
    const current = OrderManager.getOrders();
    // prepend newest order
    const newList = [order, ...current];
    AppStorage.SetOrCreate(OrderManager.STORAGE_KEY, newList);
  }

  static createOrder(params: ICreateOrderParams): IOrder {
    const finalTotal = Math.max(
      0,
      params.baseTotal - (params.couponUsed ? params.couponAmount : 0)
    );
    const order: IOrder = {
      orderId: Date.now(),
      items: params.items || [],
      baseTotal: params.baseTotal || 0,
      couponUsed: params.couponUsed,
      couponAmount: params.couponUsed ? params.couponAmount : 0,
      usedCouponId: params.usedCouponId,
      finalTotal,
      paymentMethod: params.paymentMethod,
      createdAt: new Date().toISOString(),
      isCancelled: false
    };
    OrderManager.addOrder(order);
    return order;
  }

  // 取消订单
  static cancelOrder(orderId: number): boolean {
    const orders = OrderManager.getOrders();
    const idx = orders.findIndex(o => o.orderId === orderId);
    if (idx === -1) return false;
    orders[idx].isCancelled = true;
    AppStorage.SetOrCreate(OrderManager.STORAGE_KEY, [...orders]);
    return true;
  }
}

