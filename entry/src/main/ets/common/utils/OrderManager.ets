import { preferences } from '@kit.ArkData';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { OrderApi } from '../network/ApiService';
import { CreateOrderRequest, OrderItemInfo } from '../network/ApiModels';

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
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await OrderApi.getOrders('', 1, 50);
          if (response.code === 200 && response.data && response.data.list.length > 0) {
            cachedOrderList = [];
            const serverOrders = response.data.list;
            for (let i = 0; i < serverOrders.length; i++) {
              const serverOrder = serverOrders[i];
              const localItems: IOrderItem[] = [];
              for (let j = 0; j < serverOrder.items.length; j++) {
                const si = serverOrder.items[j];
                const localItem: IOrderItem = {
                  id: String(si.productId),
                  name: si.productName,
                  price: '¥' + si.price,
                  quantity: si.quantity,
                  image_url: si.productImage,
                  selectedColor: si.specs.split('/')[0] || '',
                  selectedCapacity: si.specs.split('/')[1] || ''
                };
                localItems.push(localItem);
              }
              const localOrder: IOrder = {
                orderId: serverOrder.id,
                items: localItems,
                baseTotal: serverOrder.totalAmount,
                couponUsed: serverOrder.discountAmount > 0,
                couponAmount: serverOrder.discountAmount,
                finalTotal: serverOrder.paymentAmount,
                paymentMethod: 'wechat',
                createdAt: serverOrder.createdAt,
                isCancelled: serverOrder.status === 'cancelled'
              };
              cachedOrderList.push(localOrder);
            }
            AppStorage.setOrCreate('orders_list', cachedOrderList);
            console.info('OrderManager: Loaded orders from server');
            return;
          }
        } catch (err) {
          console.warn('OrderManager: Failed to load from server, fallback to local');
        }
      }
      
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

  static async createOrder(params: ICreateOrderParams): Promise<IOrder | null> {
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
    
    // 强制服务器模式：必须服务器确认后才保存本地
    if (SERVER_ENABLED) {
      try {
        const request = new CreateOrderRequest();
        for (let i = 0; i < params.items.length; i++) {
          const item = params.items[i];
          const orderItem = new OrderItemInfo();
          // 从 item.id 中提取数字（如 "product_003" -> 3）
          let productIdNum = 0;
          if (item.id) {
            const numMatch = item.id.match(/\d+/);
            if (numMatch) {
              productIdNum = parseInt(numMatch[0]);
            }
          }
          orderItem.productId = productIdNum;
          orderItem.productName = item.name;
          orderItem.productImage = item.image_url || '';
          orderItem.price = parseFloat(item.price.replace('¥', '').replace(',', ''));
          orderItem.quantity = item.quantity;
          orderItem.specs = (item.selectedColor || '') + '/' + (item.selectedCapacity || '');
          request.items.push(orderItem);
        }
        // 设置金额字段（服务器必需）
        request.totalAmount = params.baseTotal;
        request.paymentAmount = finalTotal;
        request.discountAmount = params.couponUsed ? params.couponAmount : 0;
        request.couponId = params.usedCouponId || 0;
        
        const response = await OrderApi.createOrder(request);
        console.info('OrderManager: Server response code=' + response.code + ', message=' + response.message);
        // 接受 200 或 201 作为成功响应
        if ((response.code === 200 || response.code === 201) && response.data) {
          order.orderId = response.data.id;
        } else if (response.code === 200 || response.code === 201) {
          // 服务器成功但没有返回 data，使用本地生成的 orderId
          console.warn('OrderManager: Server returned success but no data');
        } else {
          console.error('OrderManager: Server rejected order creation, code=' + response.code);
          return null;
        }
      } catch (err) {
        console.error('OrderManager: Failed to create order on server', err);
        return null;
      }
    }
    
    await OrderManager.addOrder(order);
    return order;
  }

  // 取消订单
  static async cancelOrder(orderId: number): Promise<boolean> {
    const idx = cachedOrderList.findIndex(o => o.orderId === orderId);
    if (idx === -1) return false;
    
    // 强制服务器模式：必须服务器确认后才更新本地
    if (SERVER_ENABLED) {
      try {
        const response = await OrderApi.cancelOrder(orderId);
        if (response.code !== 200 && response.code !== 204) {
          console.error('OrderManager: Server rejected order cancellation');
          return false;
        }
      } catch (err) {
        console.error('OrderManager: Failed to cancel order on server', err);
        return false;
      }
    }
    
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

