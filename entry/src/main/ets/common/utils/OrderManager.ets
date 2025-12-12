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
  finalTotal: number;
  paymentMethod: PaymentChannel;
  createdAt: string;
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
      finalTotal,
      paymentMethod: params.paymentMethod,
      createdAt: new Date().toISOString()
    };
    OrderManager.addOrder(order);
    return order;
  }
}

