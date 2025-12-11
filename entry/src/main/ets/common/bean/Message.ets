/**
 * Message data model for chat system.
 */

/**
 * Message interface.
 */
export interface IMessage {
  id: string;                // 消息ID
  conversationId: string;    // 会话ID (两个用户名按字母排序后用_连接)
  senderUsername: string;    // 发送者用户名
  receiverUsername: string;  // 接收者用户名
  content: string;           // 消息内容
  timestamp: number;         // 时间戳
  isRead: boolean;           // 是否已读
}

/**
 * Message class.
 */
export default class Message {
  id: string;
  conversationId: string;
  senderUsername: string;
  receiverUsername: string;
  content: string;
  timestamp: number;
  isRead: boolean;

  constructor(
    id: string,
    conversationId: string,
    senderUsername: string,
    receiverUsername: string,
    content: string,
    timestamp: number,
    isRead: boolean = false
  ) {
    this.id = id;
    this.conversationId = conversationId;
    this.senderUsername = senderUsername;
    this.receiverUsername = receiverUsername;
    this.content = content;
    this.timestamp = timestamp;
    this.isRead = isRead;
  }

  /**
   * Convert to plain object.
   */
  toObject(): IMessage {
    return {
      id: this.id,
      conversationId: this.conversationId,
      senderUsername: this.senderUsername,
      receiverUsername: this.receiverUsername,
      content: this.content,
      timestamp: this.timestamp,
      isRead: this.isRead
    };
  }

  /**
   * Create from plain object.
   */
  static fromObject(obj: IMessage): Message {
    return new Message(
      obj.id,
      obj.conversationId,
      obj.senderUsername,
      obj.receiverUsername,
      obj.content,
      obj.timestamp,
      obj.isRead
    );
  }

  /**
   * Generate conversation ID from two usernames.
   */
  static generateConversationId(username1: string, username2: string): string {
    const sorted = [username1, username2].sort();
    return `${sorted[0]}_${sorted[1]}`;
  }
}
