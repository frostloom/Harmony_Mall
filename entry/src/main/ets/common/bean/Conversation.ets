/**
 * Conversation data model for chat list.
 */

/**
 * Conversation interface.
 */
export interface IConversation {
  conversationId: string;    // 会话ID
  otherUsername: string;     // 对方用户名
  otherNickname?: string;    // 对方昵称（显示用）
  otherUserId?: number;      // 对方用户ID (服务端)
  lastMessage: string;       // 最后一条消息
  lastMessageTime: number;   // 最后消息时间
  unreadCount: number;       // 未读消息数
}

/**
 * Conversation class.
 */
export default class Conversation {
  conversationId: string;
  otherUsername: string;
  lastMessage: string;
  lastMessageTime: number;
  unreadCount: number;

  constructor(
    conversationId: string,
    otherUsername: string,
    lastMessage: string,
    lastMessageTime: number,
    unreadCount: number = 0
  ) {
    this.conversationId = conversationId;
    this.otherUsername = otherUsername;
    this.lastMessage = lastMessage;
    this.lastMessageTime = lastMessageTime;
    this.unreadCount = unreadCount;
  }

  /**
   * Convert to plain object.
   */
  toObject(): IConversation {
    return {
      conversationId: this.conversationId,
      otherUsername: this.otherUsername,
      lastMessage: this.lastMessage,
      lastMessageTime: this.lastMessageTime,
      unreadCount: this.unreadCount
    };
  }

  /**
   * Create from plain object.
   */
  static fromObject(obj: IConversation): Conversation {
    return new Conversation(
      obj.conversationId,
      obj.otherUsername,
      obj.lastMessage,
      obj.lastMessageTime,
      obj.unreadCount
    );
  }
}
