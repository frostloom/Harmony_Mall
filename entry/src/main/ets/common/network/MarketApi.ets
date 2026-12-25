/**
 * my-market customer & merchant APIs rendered by Harmony_Mall pages:
 * seckill, merchant center, addresses, after-sales and conversations.
 */
import { httpClient, HttpResponse } from './HttpClient';

export class SeckillActivity {
  id: number = 0;
  name: string = '';
  spec: string = '';
  subtitle: string = '';
  imageUrl: string = '';
  originalPriceCent: number = 0;
  seckillPriceCent: number = 0;
  remain: number = 0;
  startAt: string = '';
  endAt: string = '';
  status: string = '';
}

export class SeckillVoucherView {
  voucher: string = '';
  status: string = '';
  orderNo: string = '';
}

export class SavedSeckillVoucher {
  activityId: number = 0;
  name: string = '';
  voucher: string = '';
  status: string = '';
}

export class MerchantShop {
  shopId: number = 0;
  name: string = '';
  status: string = '';
  role: string = '';
}

export class MerchantApplication {
  applicationId: number = 0;
  shopName: string = '';
  contactPhone: string = '';
  status: string = '';
  version: number = 0;
}

export class ShopOverview {
  paidOrderCount: number = 0;
  paidSalesCents: number = 0;
  pendingShipmentCount: number = 0;
  pendingAfterSaleDecisionCount: number = 0;
  refundingAfterSaleCount: number = 0;
}

export class ShopOrderLine {
  lineId: number = 0;
  productId: number = 0;
  productName: string = '';
  quantity: number = 0;
  unitPriceCents: number = 0;
  allocatedCents: number = 0;
  fulfilmentState: string = '';
  version: number = 0;
}

export class ShopOrder {
  orderId: number = 0;
  shopId: number = 0;
  status: string = '';
  createdAt: string = '';
  lines: ShopOrderLine[] = [];
}

export class StockRow {
  skuId: number = 0;
  productId: number = 0;
  name: string = '';
  status: string = '';
  ordinaryAvailable: number = 0;
  seckillAllocated: number = 0;
  orderReserved: number = 0;
  sold: number = 0;
  returned: number = 0;
  traceableTotal: number = 0;
}

export class InventoryMovement {
  id: number = 0;
  kind: string = '';
  quantity: number = 0;
  reason: string = '';
  occurredAt: string = '';
}

export class AfterSaleEntry {
  requestId: number = 0;
  lineId: number = 0;
  shopId: number = 0;
  orderId: number = 0;
  productName: string = '';
  quantity: number = 0;
  refundCents: number = 0;
  reason: string = '';
  status: string = '';
  version: number = 0;
  createdAt: string = '';
}

export class ReviewItem {
  reviewId: number = 0;
  orderId: number = 0;
  shopId: number = 0;
  rating: number = 0;
  text: string = '';
  status: string = '';
  merchantReply: string = '';
  version: number = 0;
  createdAt: string = '';
}

export class AddressItem {
  addressId: number = 0;
  recipient: string = '';
  phone: string = '';
  province: string = '';
  city: string = '';
  district: string = '';
  detail: string = '';
  label: string = '';
  isDefault: boolean = false;
  version: number = 0;

  fullAddress(): string {
    return this.province + this.city + this.district + this.detail;
  }
}

export class AddressForm {
  recipient: string = '';
  phone: string = '';
  province: string = '';
  city: string = '';
  district: string = '';
  detail: string = '';
  label: string = '';
  isDefault: boolean = false;
}

export class ConversationItem {
  conversationId: number = 0;
  contextKind: string = '';
  contextRef: number = 0;
  shopId: number = 0;
  status: string = '';
  participants: string[] = [];
  blockedBy: string = '';
  version: number = 0;
}

export class ConversationMessage {
  messageId: number = 0;
  conversationId: number = 0;
  sequence: number = 0;
  sender: string = '';
  body: string = '';
  createdAt: string = '';
}

export class AfterSaleApplyResult {
  requestId: number = 0;
  lineId: number = 0;
  status: string = '';
}

function parseObject(data: string): Record<string, Object> | null {
  try {
    const parsed = JSON.parse(data) as Object;
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as Record<string, Object>;
    }
  } catch (_) {}
  return null;
}

function asList(data: string): Record<string, Object>[] {
  try {
    const parsed = JSON.parse(data) as Object;
    if (Array.isArray(parsed)) return parsed as Record<string, Object>[];
    if (parsed && typeof parsed === 'object') {
      const items = (parsed as Record<string, Object>)['items'];
      if (Array.isArray(items)) return items as Record<string, Object>[];
    }
  } catch (_) {}
  return [];
}

export function apiMessage(response: HttpResponse, fallback: string): string {
  const data = parseObject(response.data);
  if (data) {
    const error = data['error'];
    if (typeof error === 'string' && error.length > 0) return error;
    if (error && typeof error === 'object') {
      const msg = (error as Record<string, Object>)['message'];
      if (typeof msg === 'string' && msg.length > 0) return msg;
    }
    const message = data['message'];
    if (typeof message === 'string' && message.length > 0) return message;
  }
  return fallback;
}

function ok(response: HttpResponse): boolean {
  return response.code >= 200 && response.code < 300;
}

function textOf(data: Record<string, Object>, key: string, fallback: string = ''): string {
  const value = data[key];
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  return fallback;
}

function numOf(data: Record<string, Object>, key: string, fallback: number = 0): number {
  const value = data[key];
  if (typeof value === 'number') return value;
  if (typeof value === 'string') {
    const parsed = Number(value);
    if (!Number.isNaN(parsed)) return parsed;
  }
  return fallback;
}

function boolOf(data: Record<string, Object>, key: string): boolean {
  const value = data[key];
  return value === true || value === 'true';
}

function mapSeckill(raw: Record<string, Object>): SeckillActivity {
  const goods = raw['goods'] as Record<string, Object> | null;
  const source = goods && typeof goods === 'object' ? goods : raw;
  const item = new SeckillActivity();
  item.id = numOf(raw, 'id');
  item.name = textOf(source, 'name', '秒杀好物');
  item.spec = textOf(source, 'spec');
  item.subtitle = textOf(source, 'subtitle');
  item.imageUrl = textOf(source, 'image_url', textOf(source, 'imageUrl'));
  item.originalPriceCent = numOf(source, 'price_cent', numOf(source, 'priceCents'));
  item.seckillPriceCent = numOf(raw, 'seckill_price_cent');
  item.remain = numOf(raw, 'remain');
  item.startAt = textOf(raw, 'start_at');
  item.endAt = textOf(raw, 'end_at');
  item.status = textOf(raw, 'status');
  return item;
}

function mapVoucher(data: Record<string, Object>): SeckillVoucherView {
  const view = new SeckillVoucherView();
  view.voucher = textOf(data, 'voucher');
  view.status = textOf(data, 'status');
  view.orderNo = textOf(data, 'order_no');
  return view;
}

function mapShop(raw: Record<string, Object>): MerchantShop {
  const shop = new MerchantShop();
  shop.shopId = numOf(raw, 'shopId');
  shop.name = textOf(raw, 'name', '我的店铺');
  shop.status = textOf(raw, 'status');
  shop.role = textOf(raw, 'role');
  return shop;
}

function mapApplication(raw: Record<string, Object>): MerchantApplication {
  const item = new MerchantApplication();
  item.applicationId = numOf(raw, 'applicationId');
  item.shopName = textOf(raw, 'shopName');
  item.contactPhone = textOf(raw, 'contactPhone');
  item.status = textOf(raw, 'status');
  item.version = numOf(raw, 'version');
  return item;
}

function mapShopOrder(raw: Record<string, Object>): ShopOrder {
  const order = new ShopOrder();
  order.orderId = numOf(raw, 'orderId');
  order.shopId = numOf(raw, 'shopId');
  order.status = textOf(raw, 'status');
  order.createdAt = textOf(raw, 'createdAt');
  const rawLines = raw['lines'] as Object[] | null;
  if (rawLines && Array.isArray(rawLines)) {
    for (let i = 0; i < rawLines.length; i++) {
      const lineRaw = rawLines[i] as Record<string, Object>;
      const line = new ShopOrderLine();
      line.lineId = numOf(lineRaw, 'lineId');
      line.productId = numOf(lineRaw, 'productId');
      line.productName = textOf(lineRaw, 'productName', '商品 #' + line.productId.toString());
      line.quantity = numOf(lineRaw, 'quantity');
      line.unitPriceCents = numOf(lineRaw, 'unitPriceCents');
      line.allocatedCents = numOf(lineRaw, 'allocatedCents');
      line.fulfilmentState = textOf(lineRaw, 'fulfilmentState');
      line.version = numOf(lineRaw, 'version');
      order.lines.push(line);
    }
  }
  return order;
}

function mapStock(raw: Record<string, Object>): StockRow {
  const row = new StockRow();
  row.skuId = numOf(raw, 'skuId');
  row.productId = numOf(raw, 'productId');
  row.name = textOf(raw, 'name', 'SKU #' + row.skuId.toString());
  row.status = textOf(raw, 'status');
  row.ordinaryAvailable = numOf(raw, 'ordinaryAvailable');
  row.seckillAllocated = numOf(raw, 'seckillAllocated');
  row.orderReserved = numOf(raw, 'orderReserved');
  row.sold = numOf(raw, 'sold');
  row.returned = numOf(raw, 'returned');
  row.traceableTotal = numOf(raw, 'traceableTotal');
  return row;
}

function mapMovement(raw: Record<string, Object>): InventoryMovement {
  const row = new InventoryMovement();
  row.id = numOf(raw, 'id');
  row.kind = textOf(raw, 'kind');
  row.quantity = numOf(raw, 'quantity');
  row.reason = textOf(raw, 'reason');
  row.occurredAt = textOf(raw, 'occurredAt');
  return row;
}

function mapAfterSale(raw: Record<string, Object>): AfterSaleEntry {
  const entry = new AfterSaleEntry();
  entry.requestId = numOf(raw, 'requestId');
  entry.lineId = numOf(raw, 'lineId');
  entry.shopId = numOf(raw, 'shopId');
  entry.orderId = numOf(raw, 'orderId');
  entry.productName = textOf(raw, 'productName', '商品');
  entry.quantity = numOf(raw, 'quantity');
  entry.refundCents = numOf(raw, 'refundCents');
  entry.reason = textOf(raw, 'reason');
  entry.status = textOf(raw, 'status');
  entry.version = numOf(raw, 'version');
  entry.createdAt = textOf(raw, 'createdAt');
  return entry;
}

function mapReview(raw: Record<string, Object>): ReviewItem {
  const review = new ReviewItem();
  review.reviewId = numOf(raw, 'reviewId');
  review.orderId = numOf(raw, 'orderId');
  review.shopId = numOf(raw, 'shopId');
  review.rating = numOf(raw, 'rating');
  review.text = textOf(raw, 'text');
  review.status = textOf(raw, 'status');
  review.merchantReply = textOf(raw, 'merchantReply');
  review.version = numOf(raw, 'version');
  review.createdAt = textOf(raw, 'createdAt');
  return review;
}

function mapAddress(raw: Record<string, Object>): AddressItem {
  const item = new AddressItem();
  item.addressId = numOf(raw, 'addressId');
  item.recipient = textOf(raw, 'recipient');
  item.phone = textOf(raw, 'phone');
  item.province = textOf(raw, 'province');
  item.city = textOf(raw, 'city');
  item.district = textOf(raw, 'district');
  item.detail = textOf(raw, 'detail');
  item.label = textOf(raw, 'label');
  item.isDefault = boolOf(raw, 'isDefault');
  item.version = numOf(raw, 'version');
  return item;
}

function addressPayload(form: AddressForm, version?: number): string {
  if (version !== undefined) {
    return JSON.stringify({
      recipient: form.recipient,
      phone: form.phone,
      province: form.province,
      city: form.city,
      district: form.district,
      detail: form.detail,
      label: form.label,
      isDefault: form.isDefault,
      expectedVersion: version
    });
  }
  return JSON.stringify({
    recipient: form.recipient,
    phone: form.phone,
    province: form.province,
    city: form.city,
    district: form.district,
    detail: form.detail,
    label: form.label,
    isDefault: form.isDefault
  });
}

function mapConversation(raw: Record<string, Object>): ConversationItem {
  const item = new ConversationItem();
  item.conversationId = numOf(raw, 'conversationId');
  item.contextKind = textOf(raw, 'contextKind');
  item.contextRef = numOf(raw, 'contextRef');
  item.shopId = numOf(raw, 'shopId');
  item.status = textOf(raw, 'status');
  item.blockedBy = textOf(raw, 'blockedBy');
  item.version = numOf(raw, 'version');
  const participants = raw['participants'] as Object[] | null;
  if (participants && Array.isArray(participants)) {
    for (let i = 0; i < participants.length; i++) {
      item.participants.push(String(participants[i]));
    }
  }
  return item;
}

function mapMessage(raw: Record<string, Object>): ConversationMessage {
  const item = new ConversationMessage();
  item.messageId = numOf(raw, 'messageId');
  item.conversationId = numOf(raw, 'conversationId');
  item.sequence = numOf(raw, 'sequence');
  item.sender = textOf(raw, 'sender');
  item.body = textOf(raw, 'body');
  item.createdAt = textOf(raw, 'createdAt');
  return item;
}

function operationId(prefix: string): string {
  return prefix + '-' + Date.now().toString() + '-' + Math.floor(Math.random() * 1000000).toString();
}

export class SeckillApi {
  static async activities(): Promise<SeckillActivity[]> {
    const response = await httpClient.get('/seckill/activities');
    if (!ok(response)) throw new Error(apiMessage(response, '秒杀活动暂未加载，请重试'));
    const list = asList(response.data);
    const result: SeckillActivity[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapSeckill(list[i]));
    return result;
  }

  static async buy(activityId: number): Promise<SeckillVoucherView> {
    const response = await httpClient.post('/seckill/' + activityId.toString() + '/buy', '{}');
    if (!ok(response)) throw new Error(apiMessage(response, '抢购失败，请稍后再试'));
    return mapVoucher(parseObject(response.data) || {});
  }

  static async reservation(activityId: number): Promise<SeckillVoucherView> {
    const response = await httpClient.get('/seckill/' + activityId.toString() + '/reservation');
    if (!ok(response)) throw new Error(apiMessage(response, '暂未查询到抢购资格'));
    return mapVoucher(parseObject(response.data) || {});
  }

  static async voucher(voucher: string): Promise<SeckillVoucherView> {
    const response = await httpClient.get('/seckill/orders/' + encodeURIComponent(voucher));
    if (!ok(response)) throw new Error(apiMessage(response, '秒杀订单暂未加载'));
    return mapVoucher(parseObject(response.data) || {});
  }
}

export class MerchantApi {
  static async myShops(): Promise<MerchantShop[]> {
    const response = await httpClient.get('/me/shops');
    if (!ok(response)) throw new Error(apiMessage(response, '店铺信息暂未加载'));
    const list = asList(response.data);
    const result: MerchantShop[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapShop(list[i]));
    return result;
  }

  static async myApplication(): Promise<MerchantApplication | null> {
    const response = await httpClient.get('/merchants/applications/mine');
    if (response.code === 204) return null;
    if (!ok(response)) throw new Error(apiMessage(response, '入驻申请暂未加载'));
    const data = parseObject(response.data);
    return data ? mapApplication(data) : null;
  }

  static async apply(shopName: string, contactPhone: string): Promise<void> {
    const response = await httpClient.post('/merchants/applications',
      JSON.stringify({ shopName: shopName, contactPhone: contactPhone }));
    if (!ok(response)) throw new Error(apiMessage(response, '入驻申请提交失败，请重试'));
  }

  static async overview(shopId: number): Promise<ShopOverview> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/overview');
    if (!ok(response)) throw new Error(apiMessage(response, '经营概览暂未加载'));
    const data = parseObject(response.data) || {};
    const view = new ShopOverview();
    view.paidOrderCount = numOf(data, 'paidOrderCount');
    view.paidSalesCents = numOf(data, 'paidSalesCents');
    view.pendingShipmentCount = numOf(data, 'pendingShipmentCount');
    view.pendingAfterSaleDecisionCount = numOf(data, 'pendingAfterSaleDecisionCount');
    view.refundingAfterSaleCount = numOf(data, 'refundingAfterSaleCount');
    return view;
  }

  static async orders(shopId: number): Promise<ShopOrder[]> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/orders');
    if (!ok(response)) throw new Error(apiMessage(response, '店铺订单暂未加载'));
    const list = asList(response.data);
    const result: ShopOrder[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapShopOrder(list[i]));
    return result;
  }

  static async ship(shopId: number, orderId: number, lineId: number,
    trackingRef: string, expectedVersion: number): Promise<void> {
    const path = '/shops/' + shopId.toString() + '/orders/' + orderId.toString() +
      '/lines/' + lineId.toString() + '/ship';
    const response = await httpClient.post(path,
      JSON.stringify({ trackingRef: trackingRef, expectedVersion: expectedVersion }));
    if (!ok(response)) throw new Error(apiMessage(response, '发货操作失败，请刷新后重试'));
  }

  static async inventory(shopId: number): Promise<StockRow[]> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/inventory');
    if (!ok(response)) throw new Error(apiMessage(response, '库存信息暂未加载'));
    const list = asList(response.data);
    const result: StockRow[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapStock(list[i]));
    return result;
  }

  static async movements(shopId: number, skuId: number, limit: number = 20): Promise<InventoryMovement[]> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/inventory/' +
      skuId.toString() + '/movements?limit=' + limit.toString());
    if (!ok(response)) throw new Error(apiMessage(response, '库存流水暂未加载'));
    const list = asList(response.data);
    const result: InventoryMovement[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapMovement(list[i]));
    return result;
  }

  static async stockIn(shopId: number, skuId: number, quantity: number, reason: string): Promise<StockRow> {
    const path = '/shops/' + shopId.toString() + '/inventory/' + skuId.toString() + '/stock-in';
    const response = await httpClient.post(path, JSON.stringify({
      quantity: quantity,
      reason: reason,
      idemKey: operationId('stock')
    }));
    if (!ok(response)) throw new Error(apiMessage(response, '入库失败，请重试'));
    return mapStock(parseObject(response.data) || {});
  }

  static async afterSales(shopId: number): Promise<AfterSaleEntry[]> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/after-sales');
    if (!ok(response)) throw new Error(apiMessage(response, '售后列表暂未加载'));
    const list = asList(response.data);
    const result: AfterSaleEntry[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapAfterSale(list[i]));
    return result;
  }

  static async decideAfterSale(requestId: number, decision: string, expectedVersion: number,
    shopId: number): Promise<void> {
    const response = await httpClient.post('/after-sales/' + requestId.toString() + '/decision',
      JSON.stringify({ decision: decision, expectedVersion: expectedVersion, shopId: shopId }));
    if (!ok(response)) throw new Error(apiMessage(response, '售后处理失败，请刷新后重试'));
  }

  static async reviewQueue(shopId: number): Promise<ReviewItem[]> {
    const response = await httpClient.get('/shops/' + shopId.toString() + '/reviews/queue');
    if (!ok(response)) throw new Error(apiMessage(response, '店铺评价暂未加载'));
    const list = asList(response.data);
    const result: ReviewItem[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapReview(list[i]));
    return result;
  }

  static async replyReview(reviewId: number, reply: string, expectedVersion: number): Promise<void> {
    const response = await httpClient.post('/reviews/' + reviewId.toString() + '/reply',
      JSON.stringify({ reply: reply, expectedVersion: expectedVersion }));
    if (!ok(response)) throw new Error(apiMessage(response, '回复保存失败，请刷新后重试'));
  }
}

export class CustomerExtrasApi {
  static async addresses(): Promise<AddressItem[]> {
    const response = await httpClient.get('/me/addresses');
    if (!ok(response)) throw new Error(apiMessage(response, '地址暂未加载，请重试'));
    const list = asList(response.data);
    const result: AddressItem[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapAddress(list[i]));
    return result;
  }

  static async createAddress(form: AddressForm): Promise<AddressItem> {
    const response = await httpClient.post('/me/addresses', addressPayload(form));
    if (!ok(response)) throw new Error(apiMessage(response, '地址保存失败，请重试'));
    return mapAddress(parseObject(response.data) || {});
  }

  static async updateAddress(addressId: number, form: AddressForm, expectedVersion: number): Promise<AddressItem> {
    const response = await httpClient.put('/me/addresses/' + addressId.toString(),
      addressPayload(form, expectedVersion));
    if (!ok(response)) throw new Error(apiMessage(response, '地址更新失败，请重试'));
    return mapAddress(parseObject(response.data) || {});
  }

  static async deleteAddress(addressId: number): Promise<void> {
    const response = await httpClient.delete('/me/addresses/' + addressId.toString());
    if (!ok(response)) throw new Error(apiMessage(response, '地址删除失败，请重试'));
  }

  static async afterSales(): Promise<AfterSaleEntry[]> {
    const response = await httpClient.get('/me/after-sales');
    if (!ok(response)) throw new Error(apiMessage(response, '售后记录暂未加载'));
    const list = asList(response.data);
    const result: AfterSaleEntry[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapAfterSale(list[i]));
    return result;
  }

  static async applyAfterSale(lineId: number, quantity: number, reason: string): Promise<AfterSaleApplyResult> {
    const response = await httpClient.post('/orders/lines/' + lineId.toString() + '/after-sales',
      JSON.stringify({
        quantity: quantity,
        reason: reason,
        operationId: operationId('after-sale'),
        evidenceRefs: []
      }));
    if (!ok(response)) throw new Error(apiMessage(response, '售后申请提交失败，请重试'));
    const data = parseObject(response.data) || {};
    const result = new AfterSaleApplyResult();
    result.requestId = numOf(data, 'requestId');
    result.lineId = numOf(data, 'lineId');
    result.status = textOf(data, 'status');
    return result;
  }

  static async conversations(): Promise<ConversationItem[]> {
    const response = await httpClient.get('/conversations');
    if (!ok(response)) throw new Error(apiMessage(response, '消息列表暂未加载'));
    const list = asList(response.data);
    const result: ConversationItem[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapConversation(list[i]));
    return result;
  }

  static async createConversation(contextKind: string, contextRef: number, shopId: number): Promise<ConversationItem> {
    const response = await httpClient.post('/conversations', JSON.stringify({
      contextKind: contextKind,
      contextRef: contextRef,
      shopId: shopId,
      operationId: operationId('conv')
    }));
    if (!ok(response)) throw new Error(apiMessage(response, '咨询会话创建失败，请重试'));
    return mapConversation(parseObject(response.data) || {});
  }

  static async openConversation(conversationId: number, expectedVersion: number): Promise<ConversationItem> {
    const response = await httpClient.post('/conversations/' + conversationId.toString() + '/open',
      JSON.stringify({ expectedVersion: expectedVersion }));
    if (!ok(response)) throw new Error(apiMessage(response, '会话开启失败，请重试'));
    return mapConversation(parseObject(response.data) || {});
  }

  static async conversationMessages(conversationId: number): Promise<ConversationMessage[]> {
    const response = await httpClient.get('/conversations/' + conversationId.toString() + '/messages?after=0');
    if (!ok(response)) throw new Error(apiMessage(response, '聊天记录暂未加载'));
    const list = asList(response.data);
    const result: ConversationMessage[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapMessage(list[i]));
    return result;
  }

  static async sendMessage(conversationId: number, body: string): Promise<ConversationMessage> {
    const response = await httpClient.post('/conversations/' + conversationId.toString() + '/messages',
      JSON.stringify({ clientMessageId: operationId('msg'), body: body, attachmentRefs: [] }));
    if (!ok(response)) throw new Error(apiMessage(response, '消息发送失败，请重试'));
    return mapMessage(parseObject(response.data) || {});
  }

  static async markRead(conversationId: number, sequence: number): Promise<void> {
    await httpClient.post('/conversations/' + conversationId.toString() + '/read',
      JSON.stringify({ sequence: sequence }));
  }
}
