/**
 * API 数据模型定义
 * 所有类型必须使用 class 或 interface 定义，符合 ArkTS 规范
 */

// ==================== 通用响应 ====================

/**
 * API 基础响应
 */
export class ApiResponse {
  code: number = 0;
  message: string = '';
  data: Object | null = null;
}

/**
 * 分页信息
 */
export class PaginationInfo {
  total: number = 0;
  page: number = 1;
  limit: number = 10;
  totalPages: number = 0;
}

// ==================== 用户相关 ====================

/**
 * 用户信息
 */
export class UserInfo {
  id: number = 0;
  username: string = '';
  nickname: string = '';
  email: string = '';
  phone: string = '';
  avatar: string = '';
  gender: string = '';
  birthday: string = '';
  location: string = '';
  bio: string = '';
  createdAt: string = '';
}

/**
 * 登录请求
 */
export class LoginRequest {
  username: string = '';
  password: string = '';
  
  constructor(username: string, password: string) {
    this.username = username;
    this.password = password;
  }
  
  toJson(): string {
    return JSON.stringify({
      username: this.username,
      password: this.password
    });
  }
}

/**
 * 注册请求
 */
export class RegisterRequest {
  username: string = '';
  password: string = '';
  nickname: string = '';
  email: string = '';
  phone: string = '';
  
  constructor(username: string, password: string, nickname: string, email?: string, phone?: string) {
    this.username = username;
    this.password = password;
    this.nickname = nickname;
    this.email = email || '';
    this.phone = phone || '';
  }
  
  toJson(): string {
    let jsonObj: Record<string, string> = {};
    jsonObj['username'] = this.username;
    jsonObj['password'] = this.password;
    jsonObj['nickname'] = this.nickname;
    if (this.email) jsonObj['email'] = this.email;
    if (this.phone) jsonObj['phone'] = this.phone;
    return JSON.stringify(jsonObj);
  }
}

/**
 * 认证响应数据
 */
export class AuthData {
  token: string = '';
  user: UserInfo = new UserInfo();
}

/**
 * 登录/注册响应
 */
export class AuthResponse extends ApiResponse {
  data: AuthData | null = null;
}

/**
 * 用户信息响应
 */
export class UserResponse extends ApiResponse {
  data: UserInfo | null = null;
}

// ==================== 购物车相关 ====================

/**
 * 购物车商品项
 */
export class CartItemInfo {
  id: number = 0;
  skuId: number = 0;
  productId: number = 0;
  productName: string = '';
  productImage: string = '';
  price: number = 0;
  originalPrice: number = 0;
  quantity: number = 1;
  isSelected: boolean = true;
  specs: string = '';
}

/**
 * 购物车同步请求
 */
export class CartSyncRequest {
  items: CartItemInfo[] = [];
  
  constructor(items: CartItemInfo[]) {
    this.items = items;
  }
  
  toJson(): string {
    const itemsData: string[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const item = this.items[i];
      const itemJson = `{"productId":${item.productId},"productName":"${item.productName}","productImage":"${item.productImage}","price":${item.price},"originalPrice":${item.originalPrice},"quantity":${item.quantity},"isSelected":${item.isSelected},"specs":"${item.specs}"}`;
      itemsData.push(itemJson);
    }
    return `{"items":[${itemsData.join(',')}]}`;
  }
}

/**
 * 购物车响应
 */
export class CartResponse extends ApiResponse {
  data: CartItemInfo[] = [];
}

// ==================== 订单相关 ====================

/**
 * 订单商品项
 */
export class OrderItemInfo {
  productId: number = 0;
  skuId: number = 0;
  lineId: number = 0;
  fulfilmentState: string = '';
  productName: string = '';
  productImage: string = '';
  price: number = 0;
  quantity: number = 1;
  specs: string = '';
}

/**
 * 订单信息
 */
export class OrderInfo {
  id: number = 0;
  orderNo: string = '';
  status: string = '';
  totalAmount: number = 0;
  paymentAmount: number = 0;
  discountAmount: number = 0;
  shippingFee: number = 0;
  recipientName: string = '';
  recipientPhone: string = '';
  shippingAddress: string = '';
  remark: string = '';
  createdAt: string = '';
  paidAt: string = '';
  items: OrderItemInfo[] = [];
}

/**
 * 创建订单请求
 */
export class CreateOrderRequest {
  items: OrderItemInfo[] = [];
  totalAmount: number = 0;
  paymentAmount: number = 0;
  discountAmount: number = 0;
  addressId: number = 0;
  couponId: number = 0;
  remark: string = '';
  recipientName: string = '';
  recipientPhone: string = '';
  shippingAddress: string = '';
  
  toJson(): string {
    const itemsData: string[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const item = this.items[i];
      const itemJson = `{"productId":${item.productId},"productName":"${item.productName}","productImage":"${item.productImage}","price":${item.price},"quantity":${item.quantity},"specs":"${item.specs}"}`;
      itemsData.push(itemJson);
    }
    return `{"items":[${itemsData.join(',')}],"totalAmount":${this.totalAmount},"paymentAmount":${this.paymentAmount},"discountAmount":${this.discountAmount},"addressId":${this.addressId},"couponId":${this.couponId},"remark":"${this.remark}","recipientName":"${this.recipientName}","recipientPhone":"${this.recipientPhone}","shippingAddress":"${this.shippingAddress}"}`;
  }
}

/**
 * 订单列表响应
 */
export class OrderListResponse extends ApiResponse {
  data: OrderListData | null = null;
}

export class OrderListData {
  list: OrderInfo[] = [];
  pagination: PaginationInfo = new PaginationInfo();
}

/**
 * 订单详情响应
 */
export class OrderResponse extends ApiResponse {
  data: OrderInfo | null = null;
}

// ==================== 收藏相关 ====================

/**
 * 收藏商品信息
 */
export class FavoriteInfo {
  id: number = 0;
  productId: number = 0;
  productName: string = '';
  productImage: string = '';
  productPrice: number = 0;
  createdAt: string = '';
}

/**
 * 添加收藏请求
 */
export class AddFavoriteRequest {
  productId: number = 0;
  productName: string = '';
  productImage: string = '';
  price: number = 0;
  
  constructor(productId: number, productName: string, productImage: string, price: number) {
    this.productId = productId;
    this.productName = productName;
    this.productImage = productImage;
    this.price = price;
  }
  
  toJson(): string {
    return JSON.stringify({
      productId: this.productId,
      productName: this.productName,
      productImage: this.productImage,
      price: this.price
    });
  }
}

/**
 * 收藏列表响应
 */
export class FavoriteListResponse extends ApiResponse {
  data: FavoriteListData | null = null;
}

export class FavoriteListData {
  list: FavoriteInfo[] = [];
  pagination: PaginationInfo = new PaginationInfo();
}

// ==================== 关注相关 ====================

/**
 * 关注用户信息
 */
export class FollowUserInfo {
  id: number = 0;
  username: string = '';
  nickname: string = '';
  avatar: string = '';
  createdAt: string = '';
}

/**
 * 关注请求
 */
export class FollowRequest {
  followingId: number = 0;
  
  constructor(followingId: number) {
    this.followingId = followingId;
  }
  
  toJson(): string {
    return JSON.stringify({
      followingId: this.followingId
    });
  }
}

/**
 * 关注列表响应
 */
export class FollowListResponse extends ApiResponse {
  data: FollowListData | null = null;
}

export class FollowListData {
  list: FollowUserInfo[] = [];
  pagination: PaginationInfo = new PaginationInfo();
}

/**
 * 关注统计响应
 */
export class FollowStatsResponse extends ApiResponse {
  data: FollowStatsData | null = null;
}

export class FollowStatsData {
  followerCount: number = 0;
  followingCount: number = 0;
}

/**
 * 检查关注状态响应
 */
export class CheckFollowResponse extends ApiResponse {
  isFollowing: boolean = false;
}

// ==================== 消息相关 ====================

/**
 * 消息信息
 */
export class MessageInfo {
  id: number = 0;
  senderId: number = 0;
  receiverId: number = 0;
  content: string = '';
  type: string = 'text';
  isRead: boolean = false;
  createdAt: string = '';
  sender: UserInfo | null = null;
}

/**
 * 会话信息
 */
export class ConversationInfo {
  id: number = 0;
  otherUser: UserInfo = new UserInfo();
  lastMessage: string = '';  // 服务端返回的是字符串
  lastMessageTime: string = '';  // 最后消息时间
  unreadCount: number = 0;
}

/**
 * 发送消息请求
 */
export class SendMessageRequest {
  receiverId: number = 0;
  content: string = '';
  type: string = 'text';
  
  toJson(): string {
    return `{"receiverId":${this.receiverId},"content":"${this.content}","type":"${this.type}"}`;
  }
}

/**
 * 消息列表响应
 */
export class MessageListResponse extends ApiResponse {
  data: MessageListData | null = null;
}

export class MessageListData {
  list: MessageInfo[] = [];
  pagination: PaginationInfo = new PaginationInfo();
}

/**
 * 会话列表响应
 */
export class ConversationListResponse extends ApiResponse {
  data: ConversationInfo[] = [];
}

/**
 * 未读消息数响应
 */
export class UnreadCountResponse extends ApiResponse {
  data: UnreadCountData | null = null;
}

export class UnreadCountData {
  count: number = 0;
}

// ==================== 评论相关 ====================

/**
 * 评论回复信息
 */
export class CommentReplyInfo {
  id: number = 0;
  content: string = '';
  user: UserInfo = new UserInfo();
  replyToUser: UserInfo | null = null; // 被回复的用户
  likeCount: number = 0;
  dislikeCount: number = 0;
  userVote: string | null = null; // 'like', 'dislike', 或 null
  createdAt: string = '';
}

/**
 * 评论信息
 */
export class CommentInfo {
  id: number = 0;
  productId: number = 0;
  content: string = '';
  rating: number = 5;
  images: string[] = [];
  likeCount: number = 0;
  dislikeCount: number = 0;
  userVote: string | null = null; // 'like', 'dislike', 或 null
  user: UserInfo = new UserInfo();
  replies: CommentReplyInfo[] = [];
  createdAt: string = '';
}

/**
 * 发布评论请求
 */
export class PostCommentRequest {
  productId: number = 0;
  content: string = '';
  rating: number = 5;
  images: string[] = [];
  
  constructor(productId: number, content: string, rating: number) {
    this.productId = productId;
    this.content = content;
    this.rating = rating;
  }
  
  toJson(): string {
    return JSON.stringify({
      productId: this.productId,
      content: this.content,
      rating: this.rating,
      images: this.images
    });
  }
}

/**
 * 评论列表响应
 */
export class CommentListResponse extends ApiResponse {
  data: CommentListData | null = null;
}

export class CommentListData {
  list: CommentInfo[] = [];
  pagination: PaginationInfo = new PaginationInfo();
}

// ==================== 优惠券相关 ====================

/**
 * 优惠券信息
 */
export class CouponInfo {
  id: number = 0;
  type: string = 'discount';
  title: string = '';
  value: number = 0;
  minAmount: number = 0;
  productCategory: string = '';
  expireTime: string = '';
  isUsed: boolean = false;
  usedAt: string = '';
  createdAt: string = '';
}

/**
 * 领取优惠券请求
 */
export class ClaimCouponRequest {
  type: string = 'discount';
  value: number = 0;
  title: string = '';
  minAmount: number = 0;
  expireDays: number = 30;
  
  toJson(): string {
    return JSON.stringify({
      type: this.type,
      value: this.value,
      title: this.title,
      minAmount: this.minAmount,
      expireDays: this.expireDays
    });
  }
}

/**
 * 优惠券列表响应
 */
export class CouponListResponse extends ApiResponse {
  data: CouponInfo[] = [];
}

// ==================== 工具函数 ====================

/**
 * 解析 JSON 字符串为对象
 * 处理可能的解析错误
 */
export function parseJsonSafe(jsonStr: string): Object | null {
  try {
    return JSON.parse(jsonStr) as Object;
  } catch (e) {
    console.error('JSON parse error:', e);
    return null;
  }
}

/**
 * 从 Object 创建 UserInfo
 */
export function createUserInfo(obj: Object): UserInfo {
  const user = new UserInfo();
  const data = obj as Record<string, Object>;
  user.id = (data['id'] as number) || 0;
  user.username = (data['username'] as string) || '';
  user.nickname = (data['nickname'] as string) || '';
  user.email = (data['email'] as string) || '';
  user.phone = (data['phone'] as string) || '';
  user.avatar = (data['avatar'] as string) || '';
  user.gender = (data['gender'] as string) || '';
  user.birthday = (data['birthday'] as string) || '';
  user.location = (data['location'] as string) || '';
  user.bio = (data['bio'] as string) || '';
  user.createdAt = (data['createdAt'] as string) || '';
  return user;
}

/**
 * 从 Object 创建 AuthResponse
 */
export function createAuthResponse(obj: Object): AuthResponse {
  const response = new AuthResponse();
  const data = obj as Record<string, Object>;
  response.code = (data['code'] as number) || 0;
  response.message = (data['message'] as string) || '';
  
  if (data['data']) {
    const authData = new AuthData();
    const dataObj = data['data'] as Record<string, Object>;
    authData.token = (dataObj['token'] as string) || '';
    if (dataObj['user']) {
      authData.user = createUserInfo(dataObj['user']);
    }
    response.data = authData;
  }
  
  return response;
}

/**
 * 从 Object 创建 CartItemInfo
 */
export function createCartItemInfo(obj: Object): CartItemInfo {
  const item = new CartItemInfo();
  const data = obj as Record<string, Object>;
  item.id = (data['id'] as number) || 0;
  item.skuId = (data['skuId'] as number) || item.id;
  item.productId = (data['productId'] as number) || 0;
  item.productName = (data['productName'] as string) || '';
  item.productImage = (data['productImage'] as string) || '';
  item.price = (data['price'] as number) || 0;
  item.originalPrice = (data['originalPrice'] as number) || 0;
  item.quantity = (data['quantity'] as number) || 1;
  item.isSelected = (data['isSelected'] as boolean) !== false;
  item.specs = (data['specs'] as string) || '';
  return item;
}

/**
 * 从 Object 创建 OrderInfo
 */
export function createOrderInfo(obj: Object): OrderInfo {
  const order = new OrderInfo();
  const data = obj as Record<string, Object>;
  order.id = (data['id'] as number) || 0;
  order.orderNo = (data['orderNo'] as string) || '';
  order.status = (data['status'] as string) || '';
  order.totalAmount = (data['totalAmount'] as number) || 0;
  order.paymentAmount = (data['paymentAmount'] as number) || 0;
  order.discountAmount = (data['discountAmount'] as number) || 0;
  order.shippingFee = (data['shippingFee'] as number) || 0;
  order.recipientName = (data['recipientName'] as string) || '';
  order.recipientPhone = (data['recipientPhone'] as string) || '';
  order.shippingAddress = (data['shippingAddress'] as string) || '';
  order.remark = (data['remark'] as string) || '';
  order.createdAt = (data['createdAt'] as string) || '';
  order.paidAt = (data['paidAt'] as string) || '';
  
  // 解析订单项
  if (data['items'] && Array.isArray(data['items'])) {
    const itemsArray = data['items'] as Object[];
    for (let i = 0; i < itemsArray.length; i++) {
      const itemData = itemsArray[i] as Record<string, Object>;
      const item = new OrderItemInfo();
      item.productId = (itemData['productId'] as number) || 0;
      item.productName = (itemData['productName'] as string) || '';
      item.productImage = (itemData['productImage'] as string) || '';
      item.price = (itemData['price'] as number) || 0;
      item.quantity = (itemData['quantity'] as number) || 1;
      item.specs = (itemData['specs'] as string) || '';
      order.items.push(item);
    }
  }
  
  return order;
}

/**
 * 从 Object 创建 FavoriteInfo
 */
export function createFavoriteInfo(obj: Object): FavoriteInfo {
  const favorite = new FavoriteInfo();
  const data = obj as Record<string, Object>;
  favorite.id = (data['id'] as number) || 0;
  favorite.productId = (data['productId'] as number) || 0;
  favorite.productName = (data['productName'] as string) || '';
  favorite.productImage = (data['productImage'] as string) || '';
  // 服务器返回的字段是 price，不是 productPrice
  favorite.productPrice = (data['price'] as number) || (data['productPrice'] as number) || 0;
  favorite.createdAt = (data['createdAt'] as string) || '';
  return favorite;
}

/**
 * 从 Object 创建 CouponInfo
 */
export function createCouponInfo(obj: Object): CouponInfo {
  const coupon = new CouponInfo();
  const data = obj as Record<string, Object>;
  coupon.id = (data['id'] as number) || 0;
  coupon.type = (data['type'] as string) || 'discount';
  coupon.title = (data['title'] as string) || '';
  coupon.value = (data['value'] as number) || 0;
  coupon.minAmount = (data['minAmount'] as number) || 0;
  coupon.expireTime = (data['expireTime'] as string) || '';
  coupon.isUsed = (data['isUsed'] as boolean) || false;
  coupon.usedAt = (data['usedAt'] as string) || '';
  coupon.createdAt = (data['createdAt'] as string) || '';
  return coupon;
}

/**
 * 从 Object 创建 CommentInfo
 */
export function createCommentInfo(obj: Object): CommentInfo {
  const comment = new CommentInfo();
  const data = obj as Record<string, Object>;
  comment.id = (data['id'] as number) || 0;
  comment.productId = (data['productId'] as number) || 0;
  comment.content = (data['content'] as string) || '';
  comment.rating = (data['rating'] as number) || 5;
  comment.likeCount = (data['likeCount'] as number) || 0;
  comment.dislikeCount = (data['dislikeCount'] as number) || 0;
  comment.userVote = (data['userVote'] as string) || null;
  comment.createdAt = (data['createdAt'] as string) || '';
  
  if (data['user']) {
    comment.user = createUserInfo(data['user']);
  }
  
  if (data['images'] && Array.isArray(data['images'])) {
    comment.images = data['images'] as string[];
  }
  
  if (data['replies'] && Array.isArray(data['replies'])) {
    const repliesArray = data['replies'] as Object[];
    for (let i = 0; i < repliesArray.length; i++) {
      const replyData = repliesArray[i] as Record<string, Object>;
      const reply = new CommentReplyInfo();
      reply.id = (replyData['id'] as number) || 0;
      reply.content = (replyData['content'] as string) || '';
      reply.likeCount = (replyData['likeCount'] as number) || 0;
      reply.dislikeCount = (replyData['dislikeCount'] as number) || 0;
      reply.userVote = (replyData['userVote'] as string) || null;
      reply.createdAt = (replyData['createdAt'] as string) || '';
      if (replyData['user']) {
        reply.user = createUserInfo(replyData['user']);
      }
      comment.replies.push(reply);
    }
  }
  
  return comment;
}

/**
 * 从 Object 创建 MessageInfo
 */
export function createMessageInfo(obj: Object): MessageInfo {
  const message = new MessageInfo();
  const data = obj as Record<string, Object>;
  message.id = (data['id'] as number) || 0;
  message.senderId = (data['senderId'] as number) || 0;
  message.receiverId = (data['receiverId'] as number) || 0;
  message.content = (data['content'] as string) || '';
  message.type = (data['type'] as string) || 'text';
  message.isRead = (data['isRead'] as boolean) || false;
  message.createdAt = (data['createdAt'] as string) || '';
  
  if (data['sender']) {
    message.sender = createUserInfo(data['sender']);
  }
  
  return message;
}

/**
 * 从 Object 创建 ConversationInfo
 */
export function createConversationInfo(obj: Object): ConversationInfo {
  const conversation = new ConversationInfo();
  const data = obj as Record<string, Object>;
  conversation.id = (data['id'] as number) || 0;
  conversation.unreadCount = (data['unreadCount'] as number) || 0;
  // 服务端返回 lastMessage 是字符串，lastMessageTime 是时间字符串
  conversation.lastMessage = (data['lastMessage'] as string) || '';
  conversation.lastMessageTime = (data['lastMessageTime'] as string) || '';
  
  if (data['otherUser']) {
    conversation.otherUser = createUserInfo(data['otherUser']);
  }
  
  return conversation;
}

/**
 * 从 Object 创建 FollowUserInfo
 */
export function createFollowUserInfo(obj: Object): FollowUserInfo {
  const followUser = new FollowUserInfo();
  const data = obj as Record<string, Object>;
  followUser.id = (data['id'] as number) || 0;
  followUser.username = (data['username'] as string) || '';
  followUser.nickname = (data['nickname'] as string) || '';
  followUser.avatar = (data['avatar'] as string) || '';
  followUser.createdAt = (data['createdAt'] as string) || '';
  return followUser;
}
