/**
 * API service layer backed by my-market trade-service / commerce-edge / gateway.
 * Response classes keep the shapes the existing Harmony_Mall managers expect.
 */
import { httpClient, HttpResponse } from './HttpClient';
import {
  ApiResponse,
  AuthResponse,
  UserResponse,
  CartResponse,
  OrderListResponse,
  OrderResponse,
  FavoriteListResponse,
  FollowListResponse,
  FollowStatsResponse,
  CheckFollowResponse,
  MessageListResponse,
  ConversationListResponse,
  UnreadCountResponse,
  CommentListResponse,
  CouponListResponse,
  CartItemInfo,
  CreateOrderRequest,
  AddFavoriteRequest,
  PostCommentRequest,
  ClaimCouponRequest,
  parseJsonSafe,
  UserInfo,
  OrderInfo,
  OrderListData,
  OrderItemInfo,
  FavoriteInfo,
  FavoriteListData,
  FollowListData,
  FollowStatsData,
  MessageListData,
  UnreadCountData,
  CommentListData,
  CouponInfo,
  CommentInfo,
  CommentReplyInfo,
  FollowUserInfo
} from './ApiModels';
import { getCatalogueProduct } from '../utils/ProductResources';
import { OidcAuth } from '../utils/OidcAuth';
import { parseProductNumericId } from '../utils/CatalogManager';

interface ProfileUpdatePayload {
  email: string;
  displayName: string;
  phone: string;
  avatarUrl: string;
  expectedVersion: number;
}

interface CartAddPayload {
  skuId: number;
  productId: number;
  quantity: number;
  operationId: string;
}

interface CartPatchPayload {
  quantity: number;
}

interface ReviewCreatePayload {
  rating: number;
  text: string;
  operationId: string;
}

interface ReplyCreatePayload {
  content: string;
  parentReplyId?: number;
}

interface CouponClaimPayload {
  operationId: string;
}

interface CouponClaimResult {
  id: number;
}

interface CouponCountResult {
  count: number;
}

function numericId(subjectId: string): number {
  let hash = 2166136261;
  for (let i = 0; i < subjectId.length; i++) {
    hash = (hash ^ subjectId.charCodeAt(i)) >>> 0;
    hash = Math.imul(hash, 16777619) >>> 0;
  }
  return (hash % 2147483647) + 1;
}

function messageFrom(response: HttpResponse, fallback: string): string {
  try {
    const data = JSON.parse(response.data) as Record<string, Object>;
    const error = data['error'] as Record<string, Object> | null;
    if (error && typeof error === 'object') {
      const msg = error['message'] as string;
      if (msg) return msg;
    }
    const msg = data['message'] as string;
    if (msg) return msg;
    const err = data['error'] as string;
    if (typeof err === 'string' && err.length > 0) return err;
  } catch (_) {}
  return fallback;
}

function responseOk(response: HttpResponse): boolean {
  return response.code >= 200 && response.code < 300;
}

function buildResponse(code: number, message: string, data: Object | null): ApiResponse {
  const result = new ApiResponse();
  result.code = code;
  result.message = message;
  result.data = data;
  return result;
}

function productForId(productId: number) {
  return getCatalogueProduct('product_' + productId.toString());
}

function userFromFields(subjectId: string, displayName: string, avatar: string): UserInfo {
  const user = new UserInfo();
  user.id = numericId(subjectId);
  user.username = subjectId;
  user.nickname = displayName || subjectId;
  user.avatar = avatar || '';
  user.gender = '';
  user.birthday = '';
  user.email = '';
  user.phone = '';
  user.location = '';
  user.bio = '';
  user.createdAt = '';
  return user;
}

/**
 * 认证 API
 */
export class AuthApi {
  static async login(username: string, password: string): Promise<AuthResponse> {
    const result = new AuthResponse();
    result.code = 400;
    result.message = '请使用统一账号登录';
    return result;
  }

  static async register(username: string, password: string, nickname: string, email?: string, phone?: string): Promise<AuthResponse> {
    const result = new AuthResponse();
    result.code = 400;
    result.message = '请使用统一账号注册';
    return result;
  }

  static async getCurrentUser(): Promise<UserResponse> {
    const response = await httpClient.get('/me/profile');
    const result = new UserResponse();
    if (responseOk(response)) {
      const data = JSON.parse(response.data) as Record<string, Object>;
      const claims = OidcAuth.getClaims();
      const user = new UserInfo();
      user.id = numericId(claims.sub);
      user.username = claims.sub;
      user.nickname = (data['displayName'] as string) || claims.name || claims.username;
      user.email = (data['email'] as string) || claims.email;
      user.phone = (data['phone'] as string) || '';
      user.avatar = (data['avatarUrl'] as string) || claims.avatar;
      result.code = 200;
      result.data = user;
    } else {
      result.code = response.code;
      result.message = messageFrom(response, '获取用户信息失败');
    }
    return result;
  }

  static logout(): void {
    httpClient.clearToken();
  }

  static setToken(token: string): void {
    httpClient.setToken(token);
  }

  /** Resolve a display name from the current user or follow lists. */
  static async getUserByUsername(username: string): Promise<UserResponse> {
    const result = new UserResponse();
    const claims = OidcAuth.getClaims();
    if (claims.sub === username) {
      const user = userFromFields(username, claims.name || claims.username, claims.avatar);
      result.code = 200;
      result.data = user;
      return result;
    }
    const endpoints: string[] = ['/me/follows', '/me/followers'];
    for (let i = 0; i < endpoints.length; i++) {
      try {
        const response = await httpClient.get(endpoints[i]);
        if (responseOk(response)) {
          const rows = JSON.parse(response.data) as Object[];
          for (let j = 0; j < rows.length; j++) {
            const row = rows[j] as Record<string, Object>;
            if ((row['subjectId'] as string) === username) {
              result.code = 200;
              result.data = userFromFields(username, (row['displayName'] as string) || username, '');
              return result;
            }
          }
        }
      } catch (_) {}
    }
    result.code = 200;
    result.data = userFromFields(username, username, '');
    return result;
  }

  static async updateProfile(updates: Record<string, string>): Promise<UserResponse> {
    const profile = await httpClient.get('/me/profile');
    let version = 0;
    if (responseOk(profile)) {
      const existing = JSON.parse(profile.data) as Record<string, Object>;
      version = (existing['version'] as number) || 0;
    }
    const payload: ProfileUpdatePayload = {
      email: updates['email'] || '',
      displayName: updates['nickname'] || updates['displayName'] || '',
      phone: updates['phone'] || '',
      avatarUrl: updates['avatar'] || updates['avatarUrl'] || '',
      expectedVersion: version
    };
    const response = await httpClient.put('/me/profile', JSON.stringify(payload));
    const result = new UserResponse();
    if (responseOk(response)) {
      const saved = JSON.parse(response.data) as Record<string, Object>;
      const claims = OidcAuth.getClaims();
      result.code = 200;
      result.data = userFromFields(claims.sub, (saved['displayName'] as string) || '',
        (saved['avatarUrl'] as string) || '');
    } else {
      result.code = response.code;
      result.message = messageFrom(response, '更新资料失败');
    }
    return result;
  }
}

/**
 * 购物车 API — reconciles the local cart against my-market's server cart lines.
 */
export class CartApi {
  static async getCart(): Promise<CartResponse> {
    const response = await httpClient.get('/cart');
    const result = new CartResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取购物车失败');
      return result;
    }
    result.code = 200;
    try {
      const cart = JSON.parse(response.data) as Record<string, Object>;
      const lines = cart['lines'] as Object[] | null;
      if (lines && Array.isArray(lines)) {
        for (let i = 0; i < lines.length; i++) {
          const line = lines[i] as Record<string, Object>;
          const item = new CartItemInfo();
          const skuId = (line['skuId'] as number) || 0;
          const productId = (line['productId'] as number) || 0;
          item.id = skuId;
          item.skuId = skuId;
          item.productId = productId;
          item.productName = (line['productName'] as string) || '';
          item.productImage = 'product_' + productId.toString();
          item.price = ((line['unitPriceCents'] as number) || 0) / 100;
          item.originalPrice = 0;
          item.quantity = (line['quantity'] as number) || 1;
          item.isSelected = true;
          const variant = productForId(productId)?.variants?.find(v => v.skuId === skuId);
          item.specs = variant ? variant.name : '';
          result.data.push(item);
        }
      }
    } catch (err) {
      result.code = 500;
      result.message = '解析购物车失败';
    }
    return result;
  }

  private static async serverLines(): Promise<Record<string, Object>[]> {
    const response = await httpClient.get('/cart');
    if (!responseOk(response)) return [];
    try {
      const cart = JSON.parse(response.data) as Record<string, Object>;
      const lines = cart['lines'] as Object[] | null;
      if (lines && Array.isArray(lines)) {
        const result: Record<string, Object>[] = [];
        for (let i = 0; i < lines.length; i++) {
          result.push(lines[i] as Record<string, Object>);
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  /** Make the server cart equal the given desired item list. */
  static async replaceCart(items: CartItemInfo[]): Promise<ApiResponse> {
    try {
      const existing = await CartApi.serverLines();
      const serverBySku: Map<number, number> = new Map();
      for (let i = 0; i < existing.length; i++) {
        const line = existing[i];
        serverBySku.set((line['skuId'] as number) || 0, (line['quantity'] as number) || 0);
      }
      const desiredBySku: Map<number, CartItemInfo> = new Map();
      for (let i = 0; i < items.length; i++) {
        const item = items[i];
        const skuId = item.skuId > 0 ? item.skuId : (item.id > 0 ? item.id : item.productId);
        if (skuId <= 0 || item.quantity <= 0) continue;
        item.skuId = skuId;
        if (item.productId <= 0) item.productId = parseProductNumericId('product_' + skuId.toString());
        desiredBySku.set(skuId, item);
      }
      // Remove server lines that are no longer desired.
      const serverSkus: number[] = [];
      serverBySku.forEach((_qty: number, sku: number) => serverSkus.push(sku));
      for (let i = 0; i < serverSkus.length; i++) {
        const sku = serverSkus[i];
        if (!desiredBySku.has(sku)) {
          const response = await httpClient.delete('/cart/lines/' + sku.toString());
          if (!responseOk(response)) {
            return buildResponse(response.code, messageFrom(response, '移除购物车商品失败'), null);
          }
        }
      }
      // Add or update desired lines.
      const desiredSkus: number[] = [];
      desiredBySku.forEach((_item: CartItemInfo, sku: number) => desiredSkus.push(sku));
      for (let i = 0; i < desiredSkus.length; i++) {
        const sku = desiredSkus[i];
        const item = desiredBySku.get(sku) as CartItemInfo;
        const existingQty = serverBySku.get(sku);
        if (existingQty === undefined) {
          const payload: CartAddPayload = {
            skuId: sku,
            productId: item.productId,
            quantity: item.quantity,
            operationId: 'cart-add-' + sku.toString() + '-' + Date.now().toString()
          };
          const response = await httpClient.post('/cart/lines', JSON.stringify(payload));
          if (!responseOk(response)) {
            return buildResponse(response.code, messageFrom(response, '加入购物车失败'), null);
          }
        } else if (existingQty !== item.quantity) {
          const payload: CartPatchPayload = { quantity: item.quantity };
          const response = await httpClient.patch('/cart/lines/' + sku.toString(), JSON.stringify(payload));
          if (!responseOk(response)) {
            return buildResponse(response.code, messageFrom(response, '更新购物车失败'), null);
          }
        }
      }
      return buildResponse(200, 'ok', null);
    } catch (err) {
      return buildResponse(500, '同步购物车失败', null);
    }
  }

  static async syncCart(items: CartItemInfo[]): Promise<ApiResponse> {
    return CartApi.replaceCart(items);
  }
}

/**
 * 订单 API
 */
export class OrderApi {
  static async getOrders(status: string, page: number, pageSize: number): Promise<OrderListResponse> {
    const response = await httpClient.get('/orders');
    const result = new OrderListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取订单失败');
      return result;
    }
    result.code = 200;
    const listData = new OrderListData();
    try {
      const raw = JSON.parse(response.data) as Object[];
      if (Array.isArray(raw)) {
        for (let i = 0; i < raw.length; i++) {
          listData.list.push(OrderApi.mapOrder(raw[i] as Record<string, Object>));
        }
      }
      listData.pagination.total = listData.list.length;
      listData.pagination.page = 1;
      listData.pagination.limit = listData.list.length;
      listData.pagination.totalPages = 1;
      result.data = listData;
    } catch (err) {
      result.code = 500;
      result.message = '解析订单失败';
    }
    return result;
  }

  static mapOrder(data: Record<string, Object>): OrderInfo {
    const order = new OrderInfo();
    order.id = (data['orderId'] as number) || 0;
    order.orderNo = order.id.toString();
    order.status = (data['status'] as string) || '';
    order.paymentAmount = ((data['payableCents'] as number) || 0) / 100;
    order.totalAmount = order.paymentAmount;
    order.discountAmount = 0;
    order.createdAt = (data['createdAt'] as string) || '';
    const address = data['shippingAddress'] as Record<string, Object> | null;
    if (address) {
      order.recipientName = (address['recipient'] as string) || '';
      order.recipientPhone = (address['phone'] as string) || '';
      order.shippingAddress = ((address['province'] as string) || '') + ((address['city'] as string) || '')
        + ((address['district'] as string) || '') + ((address['detail'] as string) || '');
    }
    const lines = data['lines'] as Object[] | null;
    if (lines && Array.isArray(lines)) {
      for (let i = 0; i < lines.length; i++) {
        const line = lines[i] as Record<string, Object>;
        const productId = (line['productId'] as number) || 0;
        const skuId = (line['skuId'] as number) || 0;
        const product = productForId(productId);
        const variant = product?.variants?.find(v => v.skuId === skuId);
        const orderProduct = new OrderItemInfo();
        orderProduct.productId = productId;
        orderProduct.skuId = skuId;
        orderProduct.lineId = (line['lineId'] as number) || 0;
        orderProduct.fulfilmentState = (line['fulfilmentState'] as string) || '';
        orderProduct.productName = (line['productName'] as string) || product?.name || '';
        orderProduct.productImage = 'product_' + productId.toString();
        orderProduct.price = ((line['unitPriceCents'] as number) || 0) / 100;
        orderProduct.quantity = (line['quantity'] as number) || 1;
        orderProduct.specs = variant ? variant.name : '';
        order.items.push(orderProduct);
      }
    }
    return order;
  }

  static async createOrder(request: CreateOrderRequest): Promise<OrderResponse> {
    // Full checkout is orchestrated in OrderManager; this fallback is kept for callers.
    const result = new OrderResponse();
    result.code = 400;
    result.message = '请通过结算页创建订单';
    return result;
  }

  static async cancelOrder(orderId: number): Promise<ApiResponse> {
    try {
      const response = await httpClient.post('/orders/' + orderId.toString() + '/cancel', '{}');
      if (responseOk(response)) return buildResponse(response.code, '', null);
      return buildResponse(response.code, messageFrom(response, '取消订单失败'), null);
    } catch (err) {
      return buildResponse(500, '取消订单失败', null);
    }
  }
}

/**
 * 收藏 API
 */
export class FavoriteApi {
  static async getFavorites(page: number, limit: number): Promise<FavoriteListResponse> {
    const response = await httpClient.get('/me/favorites');
    const result = new FavoriteListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取收藏失败');
      return result;
    }
    const listData = new FavoriteListData();
    try {
      const ids = JSON.parse(response.data) as Object[];
      if (Array.isArray(ids)) {
        for (let i = 0; i < ids.length; i++) {
          const id = Number(ids[i]);
          if (!Number.isFinite(id)) continue;
          const product = productForId(id);
          const favorite = new FavoriteInfo();
          favorite.id = id;
          favorite.productId = id;
          favorite.productName = product?.name || ('商品 ' + id.toString());
          favorite.productImage = product?.id || ('product_' + id.toString());
          favorite.productPrice = product ? Number(product.price.replace(/[¥￥,]/g, '')) : 0;
          favorite.createdAt = '';
          listData.list.push(favorite);
        }
      }
      listData.pagination.total = listData.list.length;
      listData.pagination.page = 1;
      listData.pagination.limit = limit;
      listData.pagination.totalPages = 1;
      result.data = listData;
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析收藏失败';
    }
    return result;
  }

  static async addFavorite(request: AddFavoriteRequest): Promise<ApiResponse> {
    try {
      const response = await httpClient.post('/me/favorites/' + request.productId.toString(), '{}');
      if (responseOk(response) || response.code === 400 || response.code === 409) {
        return buildResponse(200, '', null);
      }
      return buildResponse(response.code, messageFrom(response, '收藏失败'), null);
    } catch (err) {
      return buildResponse(500, '收藏失败', null);
    }
  }

  static async removeFavorite(productId: number): Promise<ApiResponse> {
    try {
      const response = await httpClient.delete('/me/favorites/' + productId.toString());
      if (responseOk(response) || response.code === 404) {
        return buildResponse(200, '', null);
      }
      return buildResponse(response.code, messageFrom(response, '取消收藏失败'), null);
    } catch (err) {
      return buildResponse(500, '取消收藏失败', null);
    }
  }

  static async getUserFavorites(userId: number, page: number, limit: number): Promise<FavoriteListResponse> {
    const result = new FavoriteListResponse();
    result.code = 200;
    result.data = new FavoriteListData();
    return result;
  }
}

function mapFollowViews(raw: Object[]): FollowUserInfo[] {
  const list: FollowUserInfo[] = [];
  if (!Array.isArray(raw)) return list;
  for (let i = 0; i < raw.length; i++) {
    const row = raw[i] as Record<string, Object>;
    const subjectId = (row['subjectId'] as string) || '';
    if (!subjectId) continue;
    const user = new FollowUserInfo();
    user.id = numericId(subjectId);
    user.username = subjectId;
    user.nickname = (row['displayName'] as string) || subjectId;
    user.avatar = '';
    user.createdAt = (row['followedAt'] as string) || '';
    list.push(user);
  }
  return list;
}

/**
 * 关注 API (subject-id based)
 */
export class FollowApi {
  static async follow(followeeId: number): Promise<ApiResponse> {
    return buildResponse(400, '请使用账号标识关注', null);
  }

  static async followSubject(subjectId: string): Promise<ApiResponse> {
    try {
      const response = await httpClient.post('/me/follows/' + encodeURIComponent(subjectId), '{}');
      if (responseOk(response)) return buildResponse(200, '', null);
      return buildResponse(response.code, messageFrom(response, '关注失败'), null);
    } catch (err) {
      return buildResponse(500, '关注失败', null);
    }
  }

  static async unfollowSubject(subjectId: string): Promise<ApiResponse> {
    try {
      const response = await httpClient.delete('/me/follows/' + encodeURIComponent(subjectId));
      if (responseOk(response)) return buildResponse(200, '', null);
      return buildResponse(response.code, messageFrom(response, '取消关注失败'), null);
    } catch (err) {
      return buildResponse(500, '取消关注失败', null);
    }
  }

  static async unfollow(followeeId: number): Promise<ApiResponse> {
    return FollowApi.unfollowSubject(followeeId.toString());
  }

  static async getFollowing(userId?: number): Promise<FollowListResponse> {
    const response = await httpClient.get('/me/follows');
    const result = new FollowListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取关注列表失败');
      return result;
    }
    const listData = new FollowListData();
    try {
      const raw = JSON.parse(response.data) as Object[];
      listData.list = mapFollowViews(raw);
      listData.pagination.total = listData.list.length;
      listData.pagination.page = 1;
      listData.pagination.limit = listData.list.length;
      listData.pagination.totalPages = 1;
      result.data = listData;
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析关注列表失败';
    }
    return result;
  }

  static async getFollowers(userId?: number): Promise<FollowListResponse> {
    const response = await httpClient.get('/me/followers');
    const result = new FollowListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取粉丝列表失败');
      return result;
    }
    const listData = new FollowListData();
    try {
      const raw = JSON.parse(response.data) as Object[];
      listData.list = mapFollowViews(raw);
      listData.pagination.total = listData.list.length;
      listData.pagination.page = 1;
      listData.pagination.limit = listData.list.length;
      listData.pagination.totalPages = 1;
      result.data = listData;
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析粉丝列表失败';
    }
    return result;
  }

  static async getStats(userId?: number): Promise<FollowStatsResponse> {
    const response = await httpClient.get('/me/follow-stats');
    const result = new FollowStatsResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取关注统计失败');
      return result;
    }
    try {
      const data = JSON.parse(response.data) as Record<string, Object>;
      const stats = new FollowStatsData();
      stats.followingCount = (data['following'] as number) || 0;
      stats.followerCount = (data['followers'] as number) || 0;
      result.data = stats;
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析关注统计失败';
    }
    return result;
  }

  static async checkFollow(followeeId: number): Promise<CheckFollowResponse> {
    const result = new CheckFollowResponse();
    result.code = 400;
    result.isFollowing = false;
    return result;
  }

  static async checkFollowSubject(subjectId: string): Promise<CheckFollowResponse> {
    const response = await httpClient.get('/me/follows/' + encodeURIComponent(subjectId) + '/status');
    const result = new CheckFollowResponse();
    if (responseOk(response)) {
      try {
        const data = JSON.parse(response.data) as Record<string, Object>;
        result.isFollowing = data['following'] === true;
        result.code = 200;
      } catch (err) {
        result.code = 500;
      }
    } else {
      result.code = response.code;
      result.message = messageFrom(response, '查询关注状态失败');
    }
    return result;
  }
}

/**
 * 消息 API — my-market messaging endpoints are not exposed in the app's current UI;
 * report an empty inbox so pages stay stable.
 */
export class MessageApi {
  static async sendMessage(receiverId: number, content: string): Promise<ApiResponse> {
    return buildResponse(200, '消息功能暂未开放', null);
  }

  static async getMessages(otherUserId: number, page: number = 1, pageSize: number = 50): Promise<MessageListResponse> {
    const result = new MessageListResponse();
    result.code = 200;
    result.data = new MessageListData();
    return result;
  }

  static async getConversations(): Promise<ConversationListResponse> {
    const result = new ConversationListResponse();
    result.code = 200;
    result.data = [];
    return result;
  }

  static async getUnreadCount(): Promise<UnreadCountResponse> {
    const result = new UnreadCountResponse();
    result.code = 200;
    const data = new UnreadCountData();
    data.count = 0;
    result.data = data;
    return result;
  }

  static async deleteConversation(otherUserId: number): Promise<ApiResponse> {
    return buildResponse(200, '', null);
  }
}

/**
 * 商品评价 API
 */
export class CommentApi {
  static async getProductComments(productId: number, page: number = 1, pageSize: number = 50): Promise<CommentListResponse> {
    const response = await httpClient.get('/catalog/products/' + productId.toString()
      + '/reviews?page=' + page.toString() + '&limit=' + pageSize.toString());
    const result = new CommentListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取评价失败');
      return result;
    }
    try {
      const data = JSON.parse(response.data) as Record<string, Object>;
      const pageData = new CommentListData();
      pageData.pagination.total = (data['total'] as number) || 0;
      pageData.pagination.page = (data['page'] as number) || 1;
      pageData.pagination.limit = (data['limit'] as number) || pageSize;
      pageData.pagination.totalPages = Math.ceil(pageData.pagination.total / Math.max(1, pageData.pagination.limit));
      const list = data['list'] as Object[] | null;
      if (list && Array.isArray(list)) {
        for (let i = 0; i < list.length; i++) {
          pageData.list.push(CommentApi.mapReview(list[i] as Record<string, Object>, productId));
        }
      }
      result.data = pageData;
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析评价失败';
    }
    return result;
  }

  static mapReview(row: Record<string, Object>, productId: number): CommentInfo {
    const comment = new CommentInfo();
    comment.id = (row['id'] as number) || 0;
    comment.productId = productId;
    comment.content = (row['content'] as string) || '';
    comment.rating = (row['rating'] as number) || 5;
    comment.likeCount = (row['likes'] as number) || 0;
    comment.dislikeCount = (row['dislikes'] as number) || 0;
    comment.userVote = (row['userVote'] as string) || null;
    comment.createdAt = (row['createdAt'] as string) || '';
    comment.user = userFromFields((row['authorId'] as string) || '',
      (row['authorName'] as string) || '', (row['authorAvatar'] as string) || '');
    const images = row['images'] as Object[] | null;
    if (images && Array.isArray(images)) {
      const imgs: string[] = [];
      for (let i = 0; i < images.length; i++) imgs.push(String(images[i]));
      comment.images = imgs;
    }
    const replies = row['replies'] as Object[] | null;
    if (replies && Array.isArray(replies)) {
      for (let i = 0; i < replies.length; i++) {
        const r = replies[i] as Record<string, Object>;
        const reply = new CommentReplyInfo();
        reply.id = (r['id'] as number) || 0;
        reply.content = (r['content'] as string) || '';
        reply.likeCount = (r['likes'] as number) || 0;
        reply.dislikeCount = (r['dislikes'] as number) || 0;
        reply.userVote = (r['userVote'] as string) || null;
        reply.createdAt = (r['createdAt'] as string) || '';
        reply.user = userFromFields((r['authorId'] as string) || '',
          (r['authorName'] as string) || '', (r['authorAvatar'] as string) || '');
        const replyToId = (r['replyToId'] as string) || '';
        const replyToName = (r['replyToName'] as string) || '';
        if (replyToId.length > 0 || replyToName.length > 0) {
          reply.replyToUser = userFromFields(replyToId, replyToName, '');
        }
        comment.replies.push(reply);
      }
    }
    return comment;
  }

  static async postComment(request: PostCommentRequest): Promise<ApiResponse> {
    const payload: ReviewCreatePayload = {
      rating: request.rating,
      text: request.content,
      operationId: 'app-review-' + request.productId.toString() + '-' + Date.now().toString()
    };
    const response = await httpClient.post('/catalog/products/' + request.productId.toString() + '/reviews',
      JSON.stringify(payload));
    if (responseOk(response)) {
      return buildResponse(response.code, '', parseJsonSafe(response.data));
    }
    return buildResponse(response.code, messageFrom(response, '发布评价失败'), null);
  }

  static async replyComment(commentId: number, content: string, parentReplyId?: number): Promise<ApiResponse> {
    const payload: ReplyCreatePayload = { content: content };
    if (parentReplyId !== undefined && parentReplyId > 0) {
      payload.parentReplyId = parentReplyId;
    }
    const response = await httpClient.post('/reviews/' + commentId.toString() + '/replies', JSON.stringify(payload));
    if (responseOk(response)) {
      return buildResponse(response.code, '', parseJsonSafe(response.data));
    }
    return buildResponse(response.code, messageFrom(response, '回复失败'), null);
  }

  static async likeComment(commentId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/' + commentId.toString() + '/like');
  }

  static async unlikeComment(commentId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/' + commentId.toString() + '/unlike');
  }

  static async dislikeComment(commentId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/' + commentId.toString() + '/dislike');
  }

  static async undislikeComment(commentId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/' + commentId.toString() + '/undislike');
  }

  static async likeReply(replyId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/replies/' + replyId.toString() + '/like');
  }

  static async unlikeReply(replyId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/replies/' + replyId.toString() + '/unlike');
  }

  static async dislikeReply(replyId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/replies/' + replyId.toString() + '/dislike');
  }

  static async undislikeReply(replyId: number): Promise<ApiResponse> {
    return CommentApi.vote('/reviews/replies/' + replyId.toString() + '/undislike');
  }

  private static async vote(path: string): Promise<ApiResponse> {
    const response = await httpClient.post(path, '{}');
    if (responseOk(response)) {
      const data = parseJsonSafe(response.data);
      const apiResponse = buildResponse(200, '', data);
      return apiResponse;
    }
    return buildResponse(response.code, messageFrom(response, '操作失败'), null);
  }

  static async deleteReply(replyId: number): Promise<ApiResponse> {
    const response = await httpClient.delete('/reviews/replies/' + replyId.toString());
    if (responseOk(response)) return buildResponse(200, '', null);
    return buildResponse(response.code, messageFrom(response, '删除回复失败'), null);
  }

  static async deleteComment(commentId: number): Promise<ApiResponse> {
    return buildResponse(405, '已发布的评价暂不支持删除', null);
  }

  static async getUserComments(username: string, page: number = 1, pageSize: number = 50): Promise<CommentListResponse> {
    const result = new CommentListResponse();
    result.code = 200;
    result.data = new CommentListData();
    return result;
  }
}

/**
 * 优惠券 API
 */
export class CouponApi {
  static async getCoupons(): Promise<CouponListResponse> {
    const response = await httpClient.get('/me/coupons');
    const result = new CouponListResponse();
    if (!responseOk(response)) {
      result.code = response.code;
      result.message = messageFrom(response, '获取优惠券失败');
      return result;
    }
    try {
      const data = JSON.parse(response.data) as Record<string, Object>;
      const offers = data['offers'] as Object[] | null;
      const discountByTitle: Map<string, number> = new Map();
      if (offers && Array.isArray(offers)) {
        for (let i = 0; i < offers.length; i++) {
          const offer = offers[i] as Record<string, Object>;
          discountByTitle.set((offer['title'] as string) || '', (offer['discountCents'] as number) || 0);
        }
      }
      const coupons = data['coupons'] as Object[] | null;
      if (coupons && Array.isArray(coupons)) {
        for (let i = 0; i < coupons.length; i++) {
          const row = coupons[i] as Record<string, Object>;
          const title = (row['title'] as string) || '';
          const item = new CouponInfo();
          item.id = (row['couponId'] as number) || 0;
          item.title = title;
          item.type = 'discount';
          item.value = (discountByTitle.get(title) || 0) / 100;
          const isDigital = title === '数码产品专属优惠券';
          item.minAmount = isDigital ? 3000 : 0;
          item.productCategory = isDigital ? '数码产品' : '全品类';
          const expiry = new Date(Date.now() + (isDigital ? 7 : 30) * 24 * 3600 * 1000);
          item.expireTime = expiry.toISOString();
          item.isUsed = ((row['status'] as string) || 'AVAILABLE') !== 'AVAILABLE';
          item.createdAt = '';
          result.data.push(item);
        }
      }
      result.code = 200;
    } catch (err) {
      result.code = 500;
      result.message = '解析优惠券失败';
    }
    return result;
  }

  static async claimCoupon(request: ClaimCouponRequest): Promise<ApiResponse> {
    try {
      const welfareResp = await httpClient.get('/me/coupons');
      if (!responseOk(welfareResp)) {
        return buildResponse(welfareResp.code, messageFrom(welfareResp, '领券失败'), null);
      }
      const data = JSON.parse(welfareResp.data) as Record<string, Object>;
      const offers = data['offers'] as Object[] | null;
      if (!offers || !Array.isArray(offers)) {
        return buildResponse(404, '暂无可领取的优惠券', null);
      }
      let templateId = 0;
      let claimable = false;
      const wantedCents = Math.round(request.value * 100);
      for (let i = 0; i < offers.length; i++) {
        const offer = offers[i] as Record<string, Object>;
        const title = (offer['title'] as string) || '';
        const cents = (offer['discountCents'] as number) || 0;
        if (title === request.title || Math.abs(cents - wantedCents) < 1) {
          templateId = (offer['templateId'] as number) || 0;
          claimable = offer['claimable'] === true;
          break;
        }
      }
      if (templateId <= 0) return buildResponse(404, '优惠券活动不存在', null);
      if (!claimable) return buildResponse(409, '该优惠券暂不可领取', null);
      const payload: CouponClaimPayload = { operationId: 'app-claim-' + templateId.toString() + '-' + Date.now().toString() };
      const response = await httpClient.post('/me/coupons/' + templateId.toString() + '/claim', JSON.stringify(payload));
      if (responseOk(response)) {
        const saved = parseJsonSafe(response.data) as Record<string, Object> | null;
        const resultData: CouponClaimResult = { id: saved ? ((saved['couponId'] as number) || 0) : 0 };
        return buildResponse(response.code, '', resultData);
      }
      return buildResponse(response.code, messageFrom(response, '领券失败'), null);
    } catch (err) {
      return buildResponse(500, '领券失败', null);
    }
  }

  /** Checkout consumes the coupon through preview/confirm; verify it is still available. */
  static async useCoupon(couponId: number): Promise<ApiResponse> {
    const response = await httpClient.get('/me/coupons');
    if (!responseOk(response)) {
      return buildResponse(response.code, messageFrom(response, '优惠券校验失败'), null);
    }
    try {
      const data = JSON.parse(response.data) as Record<string, Object>;
      const coupons = data['coupons'] as Object[] | null;
      if (coupons && Array.isArray(coupons)) {
        for (let i = 0; i < coupons.length; i++) {
          const row = coupons[i] as Record<string, Object>;
          if ((row['couponId'] as number) === couponId) {
            if (((row['status'] as string) || '') === 'AVAILABLE') return buildResponse(200, '', null);
            return buildResponse(409, '优惠券不可用', null);
          }
        }
      }
      return buildResponse(404, '优惠券不存在', null);
    } catch (err) {
      return buildResponse(500, '优惠券校验失败', null);
    }
  }

  static async getCount(): Promise<ApiResponse> {
    const response = await CouponApi.getCoupons();
    if (response.code !== 200) return buildResponse(response.code, response.message, null);
    let count = 0;
    for (let i = 0; i < response.data.length; i++) {
      if (!response.data[i].isUsed) count++;
    }
    const data: CouponCountResult = { count: count };
    return buildResponse(200, '', data);
  }
}
