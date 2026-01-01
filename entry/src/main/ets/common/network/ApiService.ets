/**
 * API 服务层
 * 封装所有后端 API 调用
 */
import { httpClient } from './HttpClient';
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
  LoginRequest,
  RegisterRequest,
  CartSyncRequest,
  CartItemInfo,
  CreateOrderRequest,
  AddFavoriteRequest,
  FollowRequest,
  SendMessageRequest,
  PostCommentRequest,
  ClaimCouponRequest,
  parseJsonSafe,
  createAuthResponse,
  createUserInfo,
  createCartItemInfo,
  createOrderInfo,
  createFavoriteInfo,
  createCouponInfo,
  createCommentInfo,
  createMessageInfo,
  createConversationInfo,
  createFollowUserInfo,
  UserInfo,
  OrderInfo,
  FavoriteInfo,
  CouponInfo,
  CommentInfo,
  MessageInfo,
  ConversationInfo,
  FollowUserInfo
} from './ApiModels';

/**
 * 从响应数据中获取响应码
 * 优先使用服务器返回的 code 字段，否则使用 HTTP 状态码
 */
function getResponseCode(data: Record<string, Object>, httpCode: number): number {
  if (data['code'] !== undefined && data['code'] !== null) {
    return data['code'] as number;
  }
  // 如果服务器没有返回 code 字段，使用 HTTP 状态码
  return httpCode;
}

/**
 * 认证 API
 */
export class AuthApi {
  /**
   * 登录
   */
  static async login(username: string, password: string): Promise<AuthResponse> {
    const request = new LoginRequest(username, password);
    const response = await httpClient.post('/auth/login', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const authResponse = createAuthResponse(result);
      // 保存 token
      if (authResponse.code === 200 && authResponse.data) {
        httpClient.setToken(authResponse.data.token);
      }
      return authResponse;
    }
    
    const errorResponse = new AuthResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 注册
   */
  static async register(username: string, password: string, nickname: string): Promise<AuthResponse> {
    const request = new RegisterRequest(username, password, nickname);
    const response = await httpClient.post('/auth/register', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const authResponse = createAuthResponse(result);
      // 保存 token
      if (authResponse.code === 200 && authResponse.data) {
        httpClient.setToken(authResponse.data.token);
      }
      return authResponse;
    }
    
    const errorResponse = new AuthResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取当前用户信息
   */
  static async getCurrentUser(): Promise<UserResponse> {
    const response = await httpClient.get('/auth/me');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const userResponse = new UserResponse();
      userResponse.code = (data['code'] as number) || 0;
      userResponse.message = (data['message'] as string) || '';
      if (data['data']) {
        userResponse.data = createUserInfo(data['data']);
      }
      return userResponse;
    }
    
    const errorResponse = new UserResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 登出
   */
  static logout(): void {
    httpClient.clearToken();
  }
  
  /**
   * 设置 Token（用于恢复会话）
   */
  static setToken(token: string): void {
    console.info('[AuthApi.setToken] Setting token: ' + (token.length > 0 ? token.substring(0, 20) + '...' : 'EMPTY'));
    httpClient.setToken(token);
  }
  
  /**
   * 根据用户名获取用户信息
   */
  static async getUserByUsername(username: string): Promise<UserResponse> {
    const response = await httpClient.get('/user/' + username);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const userResponse = new UserResponse();
      userResponse.code = (data['code'] as number) || 0;
      userResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const userData = data['data'] as Record<string, Object>;
        const userInfo = new UserInfo();
        userInfo.id = (userData['id'] as number) || 0;
        userInfo.username = (userData['username'] as string) || '';
        userInfo.nickname = (userData['nickname'] as string) || '';
        userInfo.avatar = (userData['avatar'] as string) || '';
        userInfo.bio = (userData['bio'] as string) || '';
        userInfo.gender = (userData['gender'] as string) || '';
        userInfo.birthday = (userData['birthday'] as string) || '';
        userResponse.data = userInfo;
      }
      return userResponse;
    }
    
    const errorResponse = new UserResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }

  /**
   * 更新用户资料
   */
  static async updateProfile(updates: Record<string, string>): Promise<UserResponse> {
    console.info('AuthApi.updateProfile: Sending updates: ' + JSON.stringify(updates));
    const response = await httpClient.put('/user/profile', JSON.stringify(updates));
    console.info('AuthApi.updateProfile: HTTP code=' + response.code + ', data=' + response.data);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const userResponse = new UserResponse();
      userResponse.code = (data['code'] as number) || 0;
      userResponse.message = (data['message'] as string) || '';
      if (data['data']) {
        userResponse.data = createUserInfo(data['data']);
      }
      return userResponse;
    }
    
    const errorResponse = new UserResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 购物车 API
 */
export class CartApi {
  /**
   * 获取购物车
   */
  static async getCart(): Promise<CartResponse> {
    const response = await httpClient.get('/cart');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const cartResponse = new CartResponse();
      cartResponse.code = (data['code'] as number) || 0;
      cartResponse.message = (data['message'] as string) || '';
      
      if (data['data'] && Array.isArray(data['data'])) {
        const items = data['data'] as Object[];
        for (let i = 0; i < items.length; i++) {
          cartResponse.data.push(createCartItemInfo(items[i]));
        }
      }
      return cartResponse;
    }
    
    const errorResponse = new CartResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 同步购物车
   */
  static async syncCart(items: CartItemInfo[]): Promise<ApiResponse> {
    const request = new CartSyncRequest(items);
    const response = await httpClient.post('/cart/sync', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 清空购物车
   */
  static async clearCart(): Promise<ApiResponse> {
    const response = await httpClient.delete('/cart');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 订单 API
 */
export class OrderApi {
  /**
   * 获取订单列表
   */
  static async getOrders(status: string = '', page: number = 1, limit: number = 10): Promise<OrderListResponse> {
    let path = '/orders?page=' + page + '&limit=' + limit;
    if (status.length > 0) {
      path = path + '&status=' + status;
    }
    const response = await httpClient.get(path);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const orderResponse = new OrderListResponse();
      orderResponse.code = (data['code'] as number) || 0;
      orderResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        orderResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['limit'] as number) || 10,
            totalPages: (listData['totalPages'] as number) || 0
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const orders = listData['list'] as Object[];
          for (let i = 0; i < orders.length; i++) {
            orderResponse.data.list.push(createOrderInfo(orders[i]));
          }
        }
      }
      return orderResponse;
    }
    
    const errorResponse = new OrderListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 创建订单
   */
  static async createOrder(request: CreateOrderRequest): Promise<OrderResponse> {
    console.info('ApiService.createOrder: sending request');
    const response = await httpClient.post('/orders', request.toJson());
    console.info('ApiService.createOrder: got response, http code=' + response.code);
    
    const result = parseJsonSafe(response.data);
    console.info('ApiService.createOrder: parsed result=' + (result ? 'success' : 'null'));
    if (result) {
      const data = result as Record<string, Object>;
      const orderResponse = new OrderResponse();
      orderResponse.code = getResponseCode(data, response.code);
      orderResponse.message = (data['message'] as string) || '';
      console.info('ApiService.createOrder: response code=' + orderResponse.code + ', message=' + orderResponse.message);
      if (data['data']) {
        console.info('ApiService.createOrder: has data field');
        orderResponse.data = createOrderInfo(data['data']);
      } else {
        console.info('ApiService.createOrder: NO data field in response');
      }
      return orderResponse;
    }
    
    console.error('ApiService.createOrder: failed to parse response');
    const errorResponse = new OrderResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 取消订单
   */
  static async cancelOrder(orderId: number): Promise<ApiResponse> {
    const response = await httpClient.post('/orders/' + orderId + '/cancel', '{}');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 收藏 API
 */
export class FavoriteApi {
  /**
   * 获取收藏列表
   */
  static async getFavorites(page: number = 1, limit: number = 20): Promise<FavoriteListResponse> {
    const response = await httpClient.get('/favorites?page=' + page + '&limit=' + limit);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const favResponse = new FavoriteListResponse();
      favResponse.code = (data['code'] as number) || 0;
      favResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        favResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['limit'] as number) || 20,
            totalPages: (listData['totalPages'] as number) || 0
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const favorites = listData['list'] as Object[];
          for (let i = 0; i < favorites.length; i++) {
            favResponse.data.list.push(createFavoriteInfo(favorites[i]));
          }
        }
      }
      return favResponse;
    }
    
    const errorResponse = new FavoriteListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 添加收藏
   */
  static async addFavorite(request: AddFavoriteRequest): Promise<ApiResponse> {
    const response = await httpClient.post('/favorites', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 取消收藏
   */
  static async removeFavorite(productId: number): Promise<ApiResponse> {
    const response = await httpClient.delete('/favorites/' + productId);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }

  /**
   * 检查是否已收藏
   */
  static async checkFavorite(productId: number): Promise<boolean> {
    try {
      const response = await httpClient.get('/favorites/check/' + productId);
      
      const result = parseJsonSafe(response.data);
      if (result) {
        const data = result as Record<string, Object>;
        if (data['code'] === 200 && data['data']) {
          const favData = data['data'] as Record<string, Object>;
          return favData['isFavorited'] as boolean || false;
        }
      }
      return false;
    } catch (err) {
      console.error('FavoriteApi.checkFavorite error:', err);
      return false;
    }
  }

  /**
   * 获取指定用户的收藏列表（公开接口，用于查看他人主页）
   */
  static async getUserFavorites(userId: number, page: number = 1, limit: number = 20): Promise<FavoriteListResponse> {
    const response = await httpClient.get('/favorites/user/' + userId + '?page=' + page + '&limit=' + limit);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const favResponse = new FavoriteListResponse();
      favResponse.code = (data['code'] as number) || 0;
      favResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        favResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['limit'] as number) || 20,
            totalPages: (listData['totalPages'] as number) || 0
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const favorites = listData['list'] as Object[];
          for (let i = 0; i < favorites.length; i++) {
            favResponse.data.list.push(createFavoriteInfo(favorites[i]));
          }
        }
      }
      return favResponse;
    }
    
    const errorResponse = new FavoriteListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 关注 API
 */
export class FollowApi {
  /**
   * 关注用户
   */
  static async follow(followingId: number): Promise<ApiResponse> {
    // 服务器路由是 POST /follows/:userId
    const response = await httpClient.post('/follows/' + followingId, '{}');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 取消关注
   */
  static async unfollow(followingId: number): Promise<ApiResponse> {
    const response = await httpClient.delete('/follows/' + followingId);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 检查是否已关注某用户
   */
  static async checkFollow(targetUserId: number): Promise<CheckFollowResponse> {
    const response = await httpClient.get('/follows/check/' + targetUserId);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const checkResponse = new CheckFollowResponse();
      checkResponse.code = (data['code'] as number) || 0;
      checkResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const checkData = data['data'] as Record<string, Object>;
        checkResponse.isFollowing = (checkData['isFollowing'] as boolean) || false;
      }
      return checkResponse;
    }
    
    const errorResponse = new CheckFollowResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取关注统计（支持查询任意用户）
   */
  static async getStats(userId?: number): Promise<FollowStatsResponse> {
    // 使用 /follows/count 端点，可选传入 userId 参数
    const url = userId ? '/follows/count?userId=' + userId : '/follows/count';
    console.info(`FollowApi.getStats: Calling ${url}`);
    const response = await httpClient.get(url);
    console.info(`FollowApi.getStats: HTTP code=${response.code}, data=${response.data}`);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const statsResponse = new FollowStatsResponse();
      statsResponse.code = (data['code'] as number) || 0;
      statsResponse.message = (data['message'] as string) || '';
      console.info(`FollowApi.getStats: Parsed code=${statsResponse.code}, hasData=${!!data['data']}`);
      
      if (data['data']) {
        const statsData = data['data'] as Record<string, Object>;
        statsResponse.data = {
          followerCount: (statsData['followerCount'] as number) || 0,
          followingCount: (statsData['followingCount'] as number) || 0
        };
        console.info(`FollowApi.getStats: followerCount=${statsResponse.data.followerCount}, followingCount=${statsResponse.data.followingCount}`);
      }
      return statsResponse;
    }
    
    console.error(`FollowApi.getStats: Failed to parse response`);
    const errorResponse = new FollowStatsResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取关注列表
   */
  static async getFollowing(userId?: number): Promise<FollowListResponse> {
    // 支持查询指定用户或当前用户
    const url = userId ? '/follows/following/' + userId : '/follows/following';
    const response = await httpClient.get(url);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const followResponse = new FollowListResponse();
      followResponse.code = (data['code'] as number) || 0;
      followResponse.message = (data['message'] as string) || '';
      
      // 服务端返回的是简单数组 data: [...]
      if (data['data'] && Array.isArray(data['data'])) {
        const userList = data['data'] as Object[];
        const list: FollowUserInfo[] = [];
        for (let i = 0; i < userList.length; i++) {
          list.push(createFollowUserInfo(userList[i]));
        }
        followResponse.data = {
          list: list,
          pagination: {
            total: userList.length,
            page: 1,
            limit: userList.length,
            totalPages: 1
          }
        };
      }
      return followResponse;
    }
    
    const errorResponse = new FollowListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取粉丝列表
   */
  static async getFollowers(userId?: number): Promise<FollowListResponse> {
    // 支持查询指定用户或当前用户
    const url = userId ? '/follows/followers/' + userId : '/follows/followers';
    const response = await httpClient.get(url);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const followResponse = new FollowListResponse();
      followResponse.code = (data['code'] as number) || 0;
      followResponse.message = (data['message'] as string) || '';
      
      // 服务端返回的是简单数组 data: [...]
      if (data['data'] && Array.isArray(data['data'])) {
        const userList = data['data'] as Object[];
        const list: FollowUserInfo[] = [];
        for (let i = 0; i < userList.length; i++) {
          list.push(createFollowUserInfo(userList[i]));
        }
        followResponse.data = {
          list: list,
          pagination: {
            total: userList.length,
            page: 1,
            limit: userList.length,
            totalPages: 1
          }
        };
      }
      return followResponse;
    }
    
    const errorResponse = new FollowListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 消息 API
 */
export class MessageApi {
  /**
   * 发送消息
   */
  static async sendMessage(receiverId: number, content: string): Promise<ApiResponse> {
    const request = new SendMessageRequest();
    request.receiverId = receiverId;
    request.content = content;
    // 服务器路由是 POST /messages/send
    const response = await httpClient.post('/messages/send', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取会话列表
   */
  static async getConversations(): Promise<ConversationListResponse> {
    const response = await httpClient.get('/messages/conversations');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const convResponse = new ConversationListResponse();
      convResponse.code = (data['code'] as number) || 0;
      convResponse.message = (data['message'] as string) || '';
      
      if (data['data'] && Array.isArray(data['data'])) {
        const conversations = data['data'] as Object[];
        for (let i = 0; i < conversations.length; i++) {
          convResponse.data.push(createConversationInfo(conversations[i]));
        }
      }
      return convResponse;
    }
    
    const errorResponse = new ConversationListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取未读消息数
   */
  static async getUnreadCount(): Promise<UnreadCountResponse> {
    // 服务器路由是 GET /messages/unread/count
    const response = await httpClient.get('/messages/unread/count');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const countResponse = new UnreadCountResponse();
      countResponse.code = (data['code'] as number) || 0;
      countResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const countData = data['data'] as Record<string, Object>;
        countResponse.data = {
          count: (countData['count'] as number) || 0
        };
      }
      return countResponse;
    }
    
    const errorResponse = new UnreadCountResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 获取与某用户的消息列表
   */
  static async getMessages(userId: number, page: number = 1): Promise<MessageListResponse> {
    const response = await httpClient.get('/messages/with/' + userId + '?page=' + page);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const msgResponse = new MessageListResponse();
      msgResponse.code = (data['code'] as number) || 0;
      msgResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        msgResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['pageSize'] as number) || 50,
            totalPages: Math.ceil((listData['total'] as number || 0) / (listData['pageSize'] as number || 50))
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const messages = listData['list'] as Object[];
          for (let i = 0; i < messages.length; i++) {
            msgResponse.data.list.push(createMessageInfo(messages[i]));
          }
        }
      }
      return msgResponse;
    }
    
    const errorResponse = new MessageListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }

  /**
   * 删除会话（按对方用户ID删除）
   */
  static async deleteConversation(otherUserId: number): Promise<ApiResponse> {
    const response = await httpClient.delete('/messages/conversations/' + otherUserId);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 评论 API
 */
export class CommentApi {
  /**
   * 获取商品评论
   */
  static async getProductComments(productId: number, page: number = 1): Promise<CommentListResponse> {
    const response = await httpClient.get('/comments/product/' + productId + '?page=' + page);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const commentResponse = new CommentListResponse();
      commentResponse.code = (data['code'] as number) || 0;
      commentResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        commentResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['limit'] as number) || 10,
            totalPages: (listData['totalPages'] as number) || 0
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const comments = listData['list'] as Object[];
          for (let i = 0; i < comments.length; i++) {
            commentResponse.data.list.push(createCommentInfo(comments[i]));
          }
        }
      }
      return commentResponse;
    }
    
    const errorResponse = new CommentListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 发布评论
   */
  static async postComment(request: PostCommentRequest): Promise<ApiResponse> {
    console.info(`[ApiService.postComment] Request: ${request.toJson()}`);
    const response = await httpClient.post('/comments', request.toJson());
    console.info(`[ApiService.postComment] HTTP Code: ${response.code}`);
    console.info(`[ApiService.postComment] Raw response: ${response.data.substring(0, 500)}`);
    
    const result = parseJsonSafe(response.data);
    console.info(`[ApiService.postComment] Parsed result: ${result ? 'SUCCESS' : 'NULL'}`);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      console.info(`[ApiService.postComment] Final code: ${apiResponse.code}, data: ${apiResponse.data !== null}`);
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    console.info(`[ApiService.postComment] Error response: code=${errorResponse.code}`);
    return errorResponse;
  }
  
  /**
   * 回复评论
   */
  static async replyComment(commentId: number, content: string): Promise<ApiResponse> {
    const body = JSON.stringify({ content: content });
    const response = await httpClient.post(`/comments/${commentId}/reply`, body);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 点赞评论
   */
  static async likeComment(commentId: number): Promise<ApiResponse> {
    const response = await httpClient.post(`/comments/${commentId}/like`, '{}');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 取消点赞评论
   */
  static async unlikeComment(commentId: number): Promise<ApiResponse> {
    const response = await httpClient.delete(`/comments/${commentId}/like`);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 踩评论
   */
  static async dislikeComment(commentId: number): Promise<ApiResponse> {
    const response = await httpClient.post(`/comments/${commentId}/dislike`, '{}');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 取消踩评论
   */
  static async undislikeComment(commentId: number): Promise<ApiResponse> {
    const response = await httpClient.delete(`/comments/${commentId}/dislike`);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }

  /**
   * 删除评论
   */
  static async deleteComment(commentId: number): Promise<ApiResponse> {
    const response = await httpClient.delete(`/comments/${commentId}`);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }

  /**
   * 获取用户的评论列表（根据用户名）
   */
  static async getUserComments(username: string, page: number = 1, pageSize: number = 50): Promise<CommentListResponse> {
    const response = await httpClient.get(`/comments/user/${encodeURIComponent(username)}?page=${page}&pageSize=${pageSize}`);
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const commentResponse = new CommentListResponse();
      commentResponse.code = (data['code'] as number) || 0;
      commentResponse.message = (data['message'] as string) || '';
      
      if (data['data']) {
        const listData = data['data'] as Record<string, Object>;
        commentResponse.data = {
          list: [],
          pagination: {
            total: (listData['total'] as number) || 0,
            page: (listData['page'] as number) || 1,
            limit: (listData['limit'] as number) || 10,
            totalPages: (listData['totalPages'] as number) || 0
          }
        };
        
        if (listData['list'] && Array.isArray(listData['list'])) {
          const comments = listData['list'] as Object[];
          for (let i = 0; i < comments.length; i++) {
            commentResponse.data.list.push(createCommentInfo(comments[i]));
          }
        }
      }
      return commentResponse;
    }
    
    const errorResponse = new CommentListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}

/**
 * 优惠券 API
 */
export class CouponApi {
  /**
   * 获取用户优惠券
   */
  static async getCoupons(): Promise<CouponListResponse> {
    const response = await httpClient.get('/coupons');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const couponResponse = new CouponListResponse();
      couponResponse.code = (data['code'] as number) || 0;
      couponResponse.message = (data['message'] as string) || '';
      
      if (data['data'] && Array.isArray(data['data'])) {
        const coupons = data['data'] as Object[];
        for (let i = 0; i < coupons.length; i++) {
          couponResponse.data.push(createCouponInfo(coupons[i]));
        }
      }
      return couponResponse;
    }
    
    const errorResponse = new CouponListResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 领取优惠券
   */
  static async claimCoupon(request: ClaimCouponRequest): Promise<ApiResponse> {
    const response = await httpClient.post('/coupons/claim', request.toJson());
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
  
  /**
   * 使用优惠券
   */
  static async useCoupon(couponId: number): Promise<ApiResponse> {
    console.info('CouponApi.useCoupon: Starting request for couponId=' + couponId);
    try {
      const response = await httpClient.post(`/coupons/${couponId}/use`, '{}');
      console.info('CouponApi.useCoupon: HTTP response code=' + response.code);
      console.info('CouponApi.useCoupon: HTTP response data=' + response.data);
      
      const result = parseJsonSafe(response.data);
      console.info('CouponApi.useCoupon: Parsed result=' + (result ? 'valid' : 'null'));
      
      if (result) {
        const data = result as Record<string, Object>;
        const apiResponse = new ApiResponse();
        apiResponse.code = getResponseCode(data, response.code);
        apiResponse.message = (data['message'] as string) || '';
        console.info('CouponApi.useCoupon: Final code=' + apiResponse.code + ', message=' + apiResponse.message);
        return apiResponse;
      }
      
      const errorResponse = new ApiResponse();
      errorResponse.code = response.code;
      errorResponse.message = 'Failed to parse response';
      console.error('CouponApi.useCoupon: JSON parse failed, returning HTTP code=' + response.code);
      return errorResponse;
    } catch (err) {
      console.error('CouponApi.useCoupon: Exception caught', err);
      const errorResponse = new ApiResponse();
      errorResponse.code = -1;
      errorResponse.message = 'Network error';
      return errorResponse;
    }
  }

  /**
   * 获取可用优惠券数量
   */
  static async getCount(): Promise<ApiResponse> {
    const response = await httpClient.get('/coupons/count');
    
    const result = parseJsonSafe(response.data);
    if (result) {
      const data = result as Record<string, Object>;
      const apiResponse = new ApiResponse();
      apiResponse.code = getResponseCode(data, response.code);
      apiResponse.message = (data['message'] as string) || '';
      apiResponse.data = data['data'] || null;
      return apiResponse;
    }
    
    const errorResponse = new ApiResponse();
    errorResponse.code = response.code;
    errorResponse.message = 'Failed to parse response';
    return errorResponse;
  }
}
