/**
 * Message manager for handling chat messages storage and retrieval.
 */

import { preferences } from '@kit.ArkData';
import Message, { IMessage } from '../bean/Message';
import Conversation, { IConversation } from '../bean/Conversation';
import Logger from './Logger';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { MessageApi } from '../network/ApiService';
import { SendMessageRequest } from '../network/ApiModels';

export class MessageManager {
  private static readonly PREFERENCE_NAME = 'messagePreferences';
  private static readonly KEY_MESSAGES = 'messages';
  private static dataPreferences: preferences.Preferences | null = null;

  /**
   * Initialize preferences.
   */
  static async init(context: Context): Promise<void> {
    try {
      MessageManager.dataPreferences = await preferences.getPreferences(context, MessageManager.PREFERENCE_NAME);
      Logger.info('MessageManager', 'Preferences initialized successfully');
    } catch (err) {
      Logger.error('MessageManager', `Failed to initialize preferences: ${JSON.stringify(err)}`);
    }
  }

  /**
   * Generate unique message ID.
   */
  private static generateMessageId(): string {
    return `msg_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
  }

  /**
   * Get all messages.
   */
  private static async getAllMessages(): Promise<IMessage[]> {
    if (!MessageManager.dataPreferences) {
      Logger.warn('MessageManager', 'Preferences not initialized');
      return [];
    }

    try {
      const messagesJson = await MessageManager.dataPreferences.get(MessageManager.KEY_MESSAGES, '[]') as string;
      const messages: IMessage[] = JSON.parse(messagesJson);
      return messages;
    } catch (err) {
      Logger.error('MessageManager', `Failed to get messages: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /**
   * Save all messages.
   */
  private static async saveAllMessages(messages: IMessage[]): Promise<boolean> {
    if (!MessageManager.dataPreferences) {
      Logger.warn('MessageManager', 'Preferences not initialized');
      return false;
    }

    try {
      await MessageManager.dataPreferences.put(MessageManager.KEY_MESSAGES, JSON.stringify(messages));
      await MessageManager.dataPreferences.flush();
      return true;
    } catch (err) {
      Logger.error('MessageManager', `Failed to save messages: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Send a message.
   */
  static async sendMessage(
    senderUsername: string,
    receiverUsername: string,
    content: string,
    receiverId?: number
  ): Promise<boolean> {
    try {
      // 强制服务器消息发送模式
      if (SERVER_ENABLED && receiverId !== undefined) {
        try {
          const response = await MessageApi.sendMessage(receiverId, content);
          if (response.code === 200) {
            Logger.info('MessageManager', 'Message sent via server successfully');
            
            // 同时保存到本地缓存
            const conversationId = Message.generateConversationId(senderUsername, receiverUsername);
            const messageId = MessageManager.generateMessageId();
            const timestamp = Date.now();
            const newMessage: IMessage = {
              id: messageId,
              conversationId: conversationId,
              senderUsername: senderUsername,
              receiverUsername: receiverUsername,
              content: content,
              timestamp: timestamp,
              isRead: false
            };
            const messages = await MessageManager.getAllMessages();
            messages.push(newMessage);
            await MessageManager.saveAllMessages(messages);
            
            return true;
          } else {
            Logger.error('MessageManager', 'Server send message failed: ' + response.message);
            return false;
          }
        } catch (err) {
          Logger.error('MessageManager', 'Server connection failed, cannot send message');
          return false;
        }
      }
      
      // 离线模式：本地消息（仅当 SERVER_ENABLED = false 时）
      const conversationId = Message.generateConversationId(senderUsername, receiverUsername);
      const messageId = MessageManager.generateMessageId();
      const timestamp = Date.now();

      const newMessage: IMessage = {
        id: messageId,
        conversationId: conversationId,
        senderUsername: senderUsername,
        receiverUsername: receiverUsername,
        content: content,
        timestamp: timestamp,
        isRead: false
      };

      const messages = await MessageManager.getAllMessages();
      messages.push(newMessage);
      
      const success = await MessageManager.saveAllMessages(messages);
      
      if (success) {
        Logger.info('MessageManager', `Message sent locally: ${messageId}`);
      }
      
      return success;
    } catch (err) {
      Logger.error('MessageManager', `Failed to send message: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Get messages for a conversation (local only, for compatibility).
   */
  static async getConversationMessages(conversationId: string): Promise<IMessage[]> {
    try {
      const allMessages = await MessageManager.getAllMessages();
      const conversationMessages = allMessages.filter(msg => msg.conversationId === conversationId);
      
      // Sort by timestamp (oldest first)
      conversationMessages.sort((a, b) => a.timestamp - b.timestamp);
      
      return conversationMessages;
    } catch (err) {
      Logger.error('MessageManager', `Failed to get conversation messages: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /**
   * Get messages with a specific user (server-first).
   * 优先从服务器获取消息
   */
  static async getMessagesWithUser(otherUserId: number, currentUsername: string, otherUsername: string): Promise<IMessage[]> {
    try {
      // 服务器模式下优先从服务器获取
      if (SERVER_ENABLED && otherUserId > 0) {
        try {
          const response = await MessageApi.getMessages(otherUserId);
          Logger.info('MessageManager', `getMessagesWithUser response code=${response.code}`);
          if (response.code === 200 && response.data && response.data.list) {
            const messages: IMessage[] = [];
            const conversationId = Message.generateConversationId(currentUsername, otherUsername);
            
            for (let i = 0; i < response.data.list.length; i++) {
              const msg = response.data.list[i];
              // 使用 sender.username 来判断是否为当前用户发送的消息
              const senderUser = msg.sender ? msg.sender.username : '';
              const isSentByMe = senderUser === currentUsername;
              const iMessage: IMessage = {
                id: msg.id.toString(),
                conversationId: conversationId,
                senderUsername: isSentByMe ? currentUsername : otherUsername,
                receiverUsername: isSentByMe ? otherUsername : currentUsername,
                content: msg.content,
                timestamp: new Date(msg.createdAt).getTime(),
                isRead: msg.isRead
              };
              messages.push(iMessage);
            }
            
            Logger.info('MessageManager', `Server returned ${messages.length} messages`);
            return messages;
          }
        } catch (err) {
          Logger.error('MessageManager', 'Failed to get messages from server, fallback to local');
        }
      }
      
      // 回退到本地
      const conversationId = Message.generateConversationId(currentUsername, otherUsername);
      return await MessageManager.getConversationMessages(conversationId);
    } catch (err) {
      Logger.error('MessageManager', `Failed to get messages with user: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /**
   * Get all conversations for a user.
   */
  static async getConversations(currentUsername: string): Promise<IConversation[]> {
    try {
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await MessageApi.getConversations();
          // 服务端返回成功时，即使数据为空也使用服务端结果（因为可能是用户删除了会话）
          if (response.code === 200 && response.data !== null) {
            const serverConversations: IConversation[] = [];
            for (let i = 0; i < response.data.length; i++) {
              const item = response.data[i];
              // 服务端返回: lastMessage 是字符串, lastMessageTime 是时间字符串
              const lastMsgContent = item.lastMessage || '';
              const lastMsgTime = item.lastMessageTime ? new Date(item.lastMessageTime).getTime() : Date.now();
              const conv: IConversation = {
                conversationId: item.id.toString(),
                otherUsername: item.otherUser.username,
                otherNickname: item.otherUser.nickname || item.otherUser.username,
                otherUserId: item.otherUser.id,  // 保存对方用户ID
                lastMessage: lastMsgContent,
                lastMessageTime: lastMsgTime,
                unreadCount: item.unreadCount
              };
              serverConversations.push(conv);
            }
            return serverConversations;
          }
        } catch (err) {
          Logger.warn('MessageManager', 'Failed to get conversations from server, fallback to local');
        }
      }
      
      const allMessages = await MessageManager.getAllMessages();
      const conversationMap = new Map<string, IConversation>();

      for (const message of allMessages) {
        // Only process messages involving the current user
        if (message.senderUsername !== currentUsername && message.receiverUsername !== currentUsername) {
          continue;
        }

        const otherUsername = message.senderUsername === currentUsername 
          ? message.receiverUsername 
          : message.senderUsername;

        const conversationId = message.conversationId;

        if (!conversationMap.has(conversationId)) {
          conversationMap.set(conversationId, {
            conversationId: conversationId,
            otherUsername: otherUsername,
            lastMessage: message.content,
            lastMessageTime: message.timestamp,
            unreadCount: 0
          });
        } else {
          const conversation = conversationMap.get(conversationId)!;
          // Update to latest message
          if (message.timestamp > conversation.lastMessageTime) {
            conversation.lastMessage = message.content;
            conversation.lastMessageTime = message.timestamp;
          }
        }

        // Count unread messages (messages sent TO current user that are unread)
        if (message.receiverUsername === currentUsername && !message.isRead) {
          const conversation = conversationMap.get(conversationId)!;
          conversation.unreadCount++;
        }
      }

      // Convert map to array and sort by last message time (newest first)
      const conversations = Array.from(conversationMap.values());
      conversations.sort((a, b) => b.lastMessageTime - a.lastMessageTime);

      return conversations;
    } catch (err) {
      Logger.error('MessageManager', `Failed to get conversations: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /**
   * Mark messages as read in a conversation.
   */
  static async markConversationAsRead(conversationId: string, currentUsername: string): Promise<boolean> {
    try {
      const allMessages = await MessageManager.getAllMessages();
      let updated = false;

      for (const message of allMessages) {
        // Mark as read if: it's in this conversation AND sent TO current user AND not yet read
        if (message.conversationId === conversationId && 
            message.receiverUsername === currentUsername && 
            !message.isRead) {
          message.isRead = true;
          updated = true;
        }
      }

      if (updated) {
        return await MessageManager.saveAllMessages(allMessages);
      }

      return true;
    } catch (err) {
      Logger.error('MessageManager', `Failed to mark messages as read: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Get total unread message count for a user.
   */
  static async getUnreadCount(currentUsername: string): Promise<number> {
    try {
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await MessageApi.getUnreadCount();
          if (response.code === 200 && response.data !== null) {
            return response.data.count;
          }
        } catch (err) {
          Logger.warn('MessageManager', 'Failed to get unread count from server, fallback to local');
        }
      }
      
      const allMessages = await MessageManager.getAllMessages();
      let count = 0;

      for (const message of allMessages) {
        if (message.receiverUsername === currentUsername && !message.isRead) {
          count++;
        }
      }

      return count;
    } catch (err) {
      Logger.error('MessageManager', `Failed to get unread count: ${JSON.stringify(err)}`);
      return 0;
    }
  }

  /**
   * Delete a conversation (all messages in it).
   * @param conversationId 本地会话ID（用于删除本地缓存）
   * @param otherUserId 对方用户ID（用于服务器删除）
   */
  static async deleteConversation(conversationId: string, otherUserId?: number): Promise<boolean> {
    try {
      // 尝试调用服务器API删除会话
      if (SERVER_ENABLED && otherUserId !== undefined && otherUserId > 0) {
        const response = await MessageApi.deleteConversation(otherUserId);
        if (response.code === 200) {
          Logger.info('MessageManager', `Conversation with user ${otherUserId} deleted from server`);
          // 同时删除本地缓存
          const allMessages = await MessageManager.getAllMessages();
          const filteredMessages = allMessages.filter(msg => msg.conversationId !== conversationId);
          await MessageManager.saveAllMessages(filteredMessages);
          return true;
        } else {
          Logger.error('MessageManager', `Server failed to delete conversation: ${response.message}`);
          return false;
        }
      }
      
      // 如果服务器不可用，只删除本地
      const allMessages = await MessageManager.getAllMessages();
      const filteredMessages = allMessages.filter(msg => msg.conversationId !== conversationId);
      
      return await MessageManager.saveAllMessages(filteredMessages);
    } catch (err) {
      Logger.error('MessageManager', `Failed to delete conversation: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Clear all messages (for testing/debugging).
   */
  static async clearAllMessages(): Promise<boolean> {
    if (!MessageManager.dataPreferences) {
      Logger.warn('MessageManager', 'Preferences not initialized');
      return false;
    }

    try {
      await MessageManager.dataPreferences.clear();
      await MessageManager.dataPreferences.flush();
      Logger.info('MessageManager', 'All messages cleared');
      return true;
    } catch (err) {
      Logger.error('MessageManager', `Failed to clear messages: ${JSON.stringify(err)}`);
      return false;
    }
  }
}
