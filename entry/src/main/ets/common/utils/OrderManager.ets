import { preferences } from '@kit.ArkData';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { CartApi, OrderApi } from '../network/ApiService';
import { CartItemInfo } from '../network/ApiModels';
import { httpClient } from '../network/HttpClient';
import { AiApi } from '../network/AiApi';
import { CheckoutItem, checkoutTotals } from '../../viewmodel/CheckoutSummary';
import { CatalogManager, parseProductNumericId } from './CatalogManager';
import { getCatalogueProduct } from './ProductResources';

export interface IOrderItem extends CheckoutItem {
  id?: string;
  categoryId?: number;
  lineId?: number;
  fulfilmentState?: string;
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

interface CheckoutPreviewPayload {
  cartVersion: number;
  couponIds: number[];
  beneficiaryWorkspaceId?: number;
}

interface CheckoutConfirmPayload {
  previewId: number;
  previewHash: string;
  operationId: string;
}

interface PaymentBeginPayload {
  amountCents: number;
  quoteVersion: number;
  operationId: string;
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
  fromCart?: boolean;
}

let orderPreferences: preferences.Preferences | null = null;
let currentOrderUsername: string = '';
let cachedOrderList: IOrder[] = [];
let orderSaveInProgress: boolean = false;
let orderSession: number = 0;

function orderItemToServer(item: IOrderItem): CartItemInfo {
  const cartItem = new CartItemInfo();
  const product = getCatalogueProduct(item.id);
  let skuId = item.skuId && item.skuId > 0 ? item.skuId : 0;
  if (skuId <= 0 && product) {
    skuId = CatalogManager.skuIdFor(product, item.selectedColor || '', item.selectedCapacity || '');
  }
  if (skuId <= 0) skuId = parseProductNumericId(item.id);
  let productId = product?.productId && product.productId > 0 ? product.productId : parseProductNumericId(item.id);
  if (productId <= 0) productId = skuId;
  cartItem.skuId = skuId;
  cartItem.productId = productId;
  cartItem.productName = item.name;
  cartItem.productImage = item.image_url || '';
  cartItem.price = parseFloat(item.price.replace('¥', '').replace(',', ''));
  cartItem.quantity = item.quantity;
  cartItem.isSelected = true;
  cartItem.specs = (item.selectedColor || '') + '/' + (item.selectedCapacity || '');
  return cartItem;
}

function parseCartLines(responseData: string): CartItemInfo[] {
  const items: CartItemInfo[] = [];
  try {
    const cart = JSON.parse(responseData) as Record<string, Object>;
    const lines = cart['lines'] as Object[] | null;
    if (lines && Array.isArray(lines)) {
      for (let i = 0; i < lines.length; i++) {
        const line = lines[i] as Record<string, Object>;
        const item = new CartItemInfo();
        item.id = (line['skuId'] as number) || 0;
        item.skuId = item.id;
        item.productId = (line['productId'] as number) || 0;
        item.quantity = (line['quantity'] as number) || 0;
        items.push(item);
      }
    }
  } catch (_) {}
  return items;
}

export class OrderManager {
  private static readonly PREFERENCE_NAME = 'order_preferences';
  public static lastError: string = '';

  static async init(context: Context): Promise<void> {
    try {
      orderPreferences = await preferences.getPreferences(context, OrderManager.PREFERENCE_NAME);
      console.info('OrderManager: Preferences initialized');
    } catch (err) {
      console.error('OrderManager: Failed to init preferences', err);
    }
  }

  static async loadUserOrders(username: string): Promise<void> {
    const session = ++orderSession;
    currentOrderUsername = username;
    if (!orderPreferences || !username) {
      cachedOrderList = [];
      AppStorage.setOrCreate('orders_list', []);
      return;
    }
    currentOrderUsername = username;
    const key = `orders_${username}`;
    try {
      if (SERVER_ENABLED) {
        try {
          const response = await OrderApi.getOrders('', 1, 50);
          if (session !== orderSession) return;
          if (response.code === 200 && response.data) {
            const nextList: IOrder[] = [];
            const serverOrders = response.data.list;
            for (let i = 0; i < serverOrders.length; i++) {
              const serverOrder = serverOrders[i];
              const localItems: IOrderItem[] = [];
              for (let j = 0; j < serverOrder.items.length; j++) {
                const si = serverOrder.items[j];
                const specs = (si.specs || '').split('/');
                const product = getCatalogueProduct('product_' + si.productId.toString());
                const variant = product?.variants?.find(v => v.skuId === si.skuId);
                localItems.push({
                  id: 'product_' + si.productId.toString(),
                  skuId: si.skuId,
                  lineId: si.lineId,
                  fulfilmentState: si.fulfilmentState,
                  categoryId: product?.categoryId || 0,
                  name: si.productName,
                  price: '¥' + si.price,
                  quantity: si.quantity,
                  image_url: si.productImage,
                  selectedColor: variant ? variant.name : (specs[0] || '默认'),
                  selectedCapacity: specs.length > 1 && specs[1].length > 0 ? specs[1] : '默认'
                });
              }
              const cancelled = (serverOrder.status || '').toUpperCase().includes('CANCEL');
              nextList.push({
                orderId: serverOrder.id,
                items: localItems,
                baseTotal: serverOrder.totalAmount,
                couponUsed: serverOrder.discountAmount > 0,
                couponAmount: serverOrder.discountAmount,
                finalTotal: serverOrder.paymentAmount,
                paymentMethod: 'wechat',
                createdAt: serverOrder.createdAt,
                isCancelled: cancelled
              });
            }
            cachedOrderList = nextList;
            AppStorage.setOrCreate('orders_list', cachedOrderList.slice());
            await orderPreferences.put(key, JSON.stringify(cachedOrderList));
            await orderPreferences.flush();
            console.info('OrderManager: Loaded orders from server, count=' + cachedOrderList.length);
            return;
          }
        } catch (err) {
          console.warn('OrderManager: Failed to load from server, fallback to local');
        }
      }
      const ordersJson = await orderPreferences.get(key, '[]') as string;
      if (session !== orderSession) return;
      cachedOrderList = JSON.parse(ordersJson) as IOrder[];
      AppStorage.setOrCreate('orders_list', cachedOrderList);
    } catch (err) {
      console.error('OrderManager: Failed to load orders', err);
      if (session !== orderSession) return;
      cachedOrderList = [];
      AppStorage.setOrCreate('orders_list', []);
    }
  }

  private static async saveOrders(next: IOrder[]): Promise<boolean> {
    if (orderSaveInProgress || !orderPreferences || !currentOrderUsername) return false;
    orderSaveInProgress = true;
    const session = orderSession;
    const previous = JSON.stringify(cachedOrderList);
    const key = `orders_${currentOrderUsername}`;
    try {
      await orderPreferences.put(key, JSON.stringify(next));
      await orderPreferences.flush();
      if (session === orderSession) {
        cachedOrderList = next;
        AppStorage.setOrCreate('orders_list', next.slice());
      }
      return true;
    } catch (err) {
      try { await orderPreferences.put(key, previous); } catch (_) {}
      console.error('OrderManager: Failed to save orders', err);
      return false;
    } finally { orderSaveInProgress = false; }
  }

  static getOrders(): IOrder[] {
    return cachedOrderList;
  }

  static async addOrder(order: IOrder): Promise<boolean> {
    return OrderManager.saveOrders([order, ...cachedOrderList]);
  }

  static clearSession(): void {
    orderSession += 1;
    currentOrderUsername = '';
    cachedOrderList = [];
    AppStorage.setOrCreate('orders_list', []);
  }

  private static newOperationId(prefix: string): string {
    return prefix + '-' + Date.now().toString() + '-' + Math.floor(Math.random() * 1000000).toString();
  }

  private static isAiEntitlementItem(item: CheckoutItem): boolean {
    const product = getCatalogueProduct(item.id);
    if (product && product.entitlementKind && product.entitlementKind !== 'NONE') return true;
    const numericId = parseProductNumericId(item.id);
    if (numericId > 0) {
      const byNumeric = getCatalogueProduct('product_' + numericId.toString());
      if (byNumeric && byNumeric.entitlementKind && byNumeric.entitlementKind !== 'NONE') return true;
    }
    return false;
  }

  /** AI token/month-card products fulfil into the buyer's personal AI workspace. */
  private static async resolveBeneficiaryWorkspace(items: CheckoutItem[]): Promise<number> {
    let workspaceId = AppStorage.get<number>('checkoutWorkspaceId') || 0;
    if (workspaceId > 0) return workspaceId;
    let hasAiEntitlement = false;
    for (let i = 0; i < items.length; i++) {
      if (OrderManager.isAiEntitlementItem(items[i])) {
        hasAiEntitlement = true;
        break;
      }
    }
    if (!hasAiEntitlement) return 0;
    try {
      const workspaces = await AiApi.workspaces();
      if (workspaces.length === 0) return 0;
      let chosen = workspaces[0];
      for (let i = 0; i < workspaces.length; i++) {
        if (workspaces[i].kind === 'PERSONAL') {
          chosen = workspaces[i];
          break;
        }
      }
      workspaceId = chosen.workspaceId;
      if (workspaceId > 0) AppStorage.setOrCreate('checkoutWorkspaceId', workspaceId);
      return workspaceId;
    } catch (_) {
      return 0;
    }
  }

  static async createOrder(params: ICreateOrderParams): Promise<IOrder | null> {
    if (!params.items?.length || !orderPreferences || !currentOrderUsername || orderSaveInProgress) return null;
    OrderManager.lastError = '';
    const totals = checkoutTotals(params.items, params.couponUsed ? params.couponAmount : 0);
    const localOrder: IOrder = {
      orderId: Date.now(),
      items: params.items || [],
      baseTotal: totals.subtotal,
      couponUsed: params.couponUsed,
      couponAmount: totals.couponDiscount,
      usedCouponId: params.usedCouponId,
      finalTotal: totals.payable,
      paymentMethod: params.paymentMethod,
      createdAt: new Date().toISOString(),
      isCancelled: false
    };

    if (SERVER_ENABLED) {
      let snapshot: CartItemInfo[] = [];
      try {
        const cartResp = await httpClient.get('/cart');
        if (cartResp.code === 200) snapshot = parseCartLines(cartResp.data);
      } catch (_) {}
      let orderCreated = false;
      try {
        const desired: CartItemInfo[] = [];
        for (let i = 0; i < params.items.length; i++) {
          desired.push(orderItemToServer(params.items[i]));
        }
        const replaceResp = await CartApi.replaceCart(desired);
        if (replaceResp.code !== 200) {
          OrderManager.lastError = replaceResp.message || '购物车同步失败';
          return null;
        }
        const cartResp = await httpClient.get('/cart');
        if (cartResp.code !== 200) {
          OrderManager.lastError = '读取购物车失败';
          return null;
        }
        const cartData = JSON.parse(cartResp.data) as Record<string, Object>;
        const cartVersion = (cartData['cartVersion'] as number) || 0;
        const couponIds: number[] = [];
        if (params.couponUsed && params.usedCouponId !== undefined && params.usedCouponId > 0) {
          couponIds.push(params.usedCouponId);
        }
        const previewPayload: CheckoutPreviewPayload = {
          cartVersion: cartVersion,
          couponIds: couponIds
        };
        const workspaceId = await OrderManager.resolveBeneficiaryWorkspace(params.items);
        if (workspaceId > 0) previewPayload.beneficiaryWorkspaceId = workspaceId;
        const previewResp = await httpClient.post('/checkout/preview', JSON.stringify(previewPayload));
        if (previewResp.code !== 200) {
          OrderManager.lastError = OrderManager.errorMessage(previewResp.data, '结算预览失败');
          return null;
        }
        const preview = JSON.parse(previewResp.data) as Record<string, Object>;
        const previewId = (preview['previewId'] as number) || 0;
        const previewHash = (preview['hash'] as string) || '';
        const payableCents = (preview['payableCents'] as number) || 0;
        const discountCents = (preview['discountCents'] as number) || 0;
        const confirmPayload: CheckoutConfirmPayload = {
          previewId: previewId,
          previewHash: previewHash,
          operationId: OrderManager.newOperationId('app-order')
        };
        const confirmResp = await httpClient.post('/checkout/confirm', JSON.stringify(confirmPayload));
        if (confirmResp.code !== 200 && confirmResp.code !== 201) {
          OrderManager.lastError = OrderManager.errorMessage(confirmResp.data, '提交订单失败');
          return null;
        }
        const confirmed = JSON.parse(confirmResp.data) as Record<string, Object>;
        const orderId = (confirmed['orderId'] as number) || 0;
        const quoteVersion = (confirmed['quoteVersion'] as number) || 0;
        const serverStatus = (confirmed['status'] as string) || '';
        localOrder.orderId = orderId;
        localOrder.couponAmount = discountCents / 100;
        localOrder.couponUsed = discountCents > 0;
        localOrder.finalTotal = payableCents / 100;
        localOrder.createdAt = new Date().toISOString();
        localOrder.isCancelled = serverStatus.toUpperCase().includes('CANCEL');
        orderCreated = true;
        AppStorage.setOrCreate('checkoutWorkspaceId', 0);
        // Complete the mock payment through trade-service so the order becomes paid.
        try {
          const beginPayload: PaymentBeginPayload = {
            amountCents: payableCents,
            quoteVersion: quoteVersion,
            operationId: OrderManager.newOperationId('app-pay')
          };
          const beginResp = await httpClient.post('/payments/checkouts/' + orderId.toString() + '/begin',
            JSON.stringify(beginPayload));
          if (beginResp.code === 200) {
            const beginData = JSON.parse(beginResp.data) as Record<string, Object>;
            const tradeId = (beginData['tradeId'] as number) || 0;
            if (tradeId > 0) {
              await httpClient.post('/payments/mock/' + tradeId.toString() + '/complete', '{}');
            }
          } else {
            console.warn('OrderManager: Payment begin failed HTTP ' + beginResp.code);
          }
        } catch (payErr) {
          console.warn('OrderManager: Payment completion failed ' + JSON.stringify(payErr));
        }
        return (await OrderManager.addOrder(localOrder)) ? localOrder : null;
      } catch (err) {
        console.error('OrderManager: Failed to create order on server', err);
        OrderManager.lastError = '订单创建失败，请重试';
        return null;
      } finally {
        if (!orderCreated || params.fromCart !== true) {
          try {
            if (snapshot.length > 0) {
              await CartApi.replaceCart(snapshot);
            } else {
              await CartApi.replaceCart([]);
            }
          } catch (_) {}
        }
      }
    }
    return await OrderManager.addOrder(localOrder) ? localOrder : null;
  }

  private static errorMessage(body: string, fallback: string): string {
    try {
      const data = JSON.parse(body) as Record<string, Object>;
      const error = data['error'] as Record<string, Object> | null;
      if (error && typeof error === 'object') {
        const msg = error['message'] as string;
        if (msg) return msg;
      }
    } catch (_) {}
    return fallback;
  }

  static async cancelOrder(orderId: number): Promise<boolean> {
    if (orderSaveInProgress) return false;
    const idx = cachedOrderList.findIndex(o => o.orderId === orderId);
    if (idx === -1) return false;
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
    const next: IOrder[] = JSON.parse(JSON.stringify(cachedOrderList)) as IOrder[];
    next[idx].isCancelled = true;
    return OrderManager.saveOrders(next);
  }

  static getCurrentUsername(): string {
    return currentOrderUsername;
  }
}
