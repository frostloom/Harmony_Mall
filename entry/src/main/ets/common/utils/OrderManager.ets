import { preferences } from '@kit.ArkData';

export interface IOrderItem {
  id?: string;
  name: string;
  price: string;
  quantity: number;
  image_url?: string; // 改为 string 以支持 JSON 序列化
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

// 模块级变量
let orderPreferences: preferences.Preferences | null = null;
let currentOrderUsername: string = '';
let cachedOrderList: IOrder[] = [];

export class OrderManager {
  private static readonly PREFERENCE_NAME = 'order_preferences';

  /**
   * Initialize order manager with context
   */
  static async init(context: Context): Promise<void> {
    try {
      orderPreferences = await preferences.getPreferences(context, OrderManager.PREFERENCE_NAME);
      console.info('OrderManager: Preferences initialized');
    } catch (err) {
      console.error('OrderManager: Failed to init preferences', err);
    }
  }

  /**
   * Load orders for specific user
   */
  static async loadUserOrders(username: string): Promise<void> {
    if (!orderPreferences || !username) {
      cachedOrderList = [];
      return;
    }
    
    currentOrderUsername = username;
    const key = `orders_${username}`;
    
    try {
      const ordersJson = await orderPreferences.get(key, '[]') as string;
      cachedOrderList = JSON.parse(ordersJson);
      // 同步到 AppStorage 供 UI 响应式更新
      AppStorage.setOrCreate('orders_list', cachedOrderList);
      console.info(`OrderManager: Loaded ${cachedOrderList.length} orders for user ${username}`);
    } catch (err) {
      console.error('OrderManager: Failed to load orders', err);
      cachedOrderList = [];
    }
  }

  /**
   * Save orders to persistent storage
   */
  private static async saveOrders(): Promise<void> {
    if (!orderPreferences || !currentOrderUsername) return;
    
    const key = `orders_${currentOrderUsername}`;
    try {
      await orderPreferences.put(key, JSON.stringify(cachedOrderList));
      await orderPreferences.flush();
      // 同步到 AppStorage 供 UI 响应式更新
      AppStorage.setOrCreate('orders_list', [...cachedOrderList]);
    } catch (err) {
      console.error('OrderManager: Failed to save orders', err);
    }
  }

  static getOrders(): IOrder[] {
    return cachedOrderList;
  }

  static async addOrder(order: IOrder): Promise<void> {
    // prepend newest order
    cachedOrderList = [order, ...cachedOrderList];
    AppStorage.setOrCreate('orders_list', cachedOrderList);
    await OrderManager.saveOrders();
  }

  static async createOrder(params: ICreateOrderParams): Promise<IOrder> {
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
    await OrderManager.addOrder(order);
    return order;
  }

  // 取消订单
  static async cancelOrder(orderId: number): Promise<boolean> {
    const idx = cachedOrderList.findIndex(o => o.orderId === orderId);
    if (idx === -1) return false;
    
    cachedOrderList[idx].isCancelled = true;
    cachedOrderList = [...cachedOrderList]; // 创建新数组触发更新
    AppStorage.setOrCreate('orders_list', cachedOrderList);
    await OrderManager.saveOrders();
    return true;
  }

  /**
   * Get current username
   */
  static getCurrentUsername(): string {
    return currentOrderUsername;
  }
}

