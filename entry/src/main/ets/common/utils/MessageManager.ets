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
   * Get messages for a conversation.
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
   * Get all conversations for a user.
   */
  static async getConversations(currentUsername: string): Promise<IConversation[]> {
    try {
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await MessageApi.getConversations();
          if (response.code === 200 && response.data !== null && response.data.length > 0) {
            const serverConversations: IConversation[] = [];
            for (let i = 0; i < response.data.length; i++) {
              const item = response.data[i];
              const lastMsgContent = item.lastMessage !== null ? item.lastMessage.content : '';
              const lastMsgTime = item.lastMessage !== null ? new Date(item.lastMessage.createdAt).getTime() : Date.now();
              const conv: IConversation = {
                conversationId: item.id.toString(),
                otherUsername: item.otherUser.nickname || item.otherUser.username,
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
   */
  static async deleteConversation(conversationId: string): Promise<boolean> {
    try {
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
