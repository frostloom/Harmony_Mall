/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import Comment, { IComment, IReply } from '../bean/Comment';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { CommentApi } from '../network/ApiService';
import { PostCommentRequest, ApiResponse } from '../network/ApiModels';

/**
 * Comment Manager - handles comment storage and retrieval
 */
export class CommentManager {
  private static preferencesInstance: preferences.Preferences | null = null;
  private static readonly PREFERENCES_NAME = 'CommentPreferences';
  private static readonly COMMENTS_KEY = 'comments';
  public static lastError: string = '';

  /**
   * Initialize preferences
   */
  static async init(context: Context): Promise<void> {
    try {
      CommentManager.preferencesInstance = await preferences.getPreferences(context, CommentManager.PREFERENCES_NAME);
      console.log('CommentManager initialized successfully');
    } catch (err) {
      console.error('Failed to initialize CommentManager:', err);
    }
  }

  /**
   * Add a comment
   */
  static async addComment(productId: string, username: string, content: string, avatar?: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      let serverCommentId: string = Date.now().toString();

      // 强制服务器模式：必须服务器确认后才保存本地
      if (SERVER_ENABLED) {
        try {
          // 从 productId 中提取数字（如 "product_003" -> 3）
          let productIdNum = 0;
          const numMatch = productId.match(/\d+/);
          if (numMatch) {
            productIdNum = parseInt(numMatch[0]);
          }
          const request = new PostCommentRequest(productIdNum, content, 5);
          const response = await CommentApi.postComment(request);
          console.info('CommentManager: Server response code=' + response.code + ', message=' + response.message);
          if (response.code !== 200 && response.code !== 201) {
            CommentManager.lastError = response.message || '评论失败，请确认已购买并收货';
            console.error('CommentManager: Server rejected comment, code=' + response.code);
            return false;
          }
          CommentManager.lastError = '';
          // 使用服务器返回的ID
          if (response.data) {
            const respData = response.data as Record<string, Object>;
            if (respData['id']) {
              serverCommentId = String(respData['id']);
            }
          }
        } catch (err) {
          console.error('CommentManager: Failed to post comment to server', err);
          return false;
        }
      }

      // 服务器成功后，保存到本地缓存
      const comments = await CommentManager.getAllComments();
      const newComment: IComment = {
        id: serverCommentId,
        productId: productId,
        username: username,
        avatar: avatar,
        content: content,
        timestamp: Date.now(),
        likes: 0,
        dislikes: 0,
        likedBy: [],
        dislikedBy: [],
        replies: []
      };

      comments.push(newComment);
      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      
      console.log('Comment added successfully');
      return true;
    } catch (err) {
      console.error('Failed to add comment:', err);
      return false;
    }
  }

  /**
   * Get all comments
   */
  static async getAllComments(): Promise<IComment[]> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return [];
      }

      const commentsStr = await CommentManager.preferencesInstance.get(CommentManager.COMMENTS_KEY, '[]') as string;
      const comments = JSON.parse(commentsStr) as IComment[];
      return comments;
    } catch (err) {
      console.error('Failed to get comments:', err);
      return [];
    }
  }

  /**
   * Get comments for a specific product
   */
  static async getCommentsByProductId(productId: string): Promise<IComment[]> {
    try {
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          // 从 productId 中提取数字（如 "product_003" -> 3）
          let productIdNum = 0;
          const numMatch = productId.match(/\d+/);
          if (numMatch) {
            productIdNum = parseInt(numMatch[0]);
          }
          const response = await CommentApi.getProductComments(productIdNum);
          if (response.code === 200 && response.data) {
            // 服务器模式下，即使列表为空也返回服务器数据，避免混用本地旧数据
            const serverComments: IComment[] = [];
            for (let i = 0; i < response.data.list.length; i++) {
              const item = response.data.list[i];
              const replies: IReply[] = [];
              for (let j = 0; j < item.replies.length; j++) {
                const r = item.replies[j];
                const reply: IReply = {
                  id: String(r.id),
                  commentId: String(item.id),
                  username: r.user.username,
                  nickname: r.user.nickname || r.user.username,
                  avatar: r.user.avatar,
                  content: r.content,
                  timestamp: new Date(r.createdAt).getTime(),
                  likes: r.likeCount || 0,
                  dislikes: r.dislikeCount || 0,
                  likedBy: [],
                  dislikedBy: [],
                  userVote: r.userVote || undefined,
                  replyToUsername: r.replyToUser?.username,
                  replyToNickname: r.replyToUser?.nickname || r.replyToUser?.username
                };
                replies.push(reply);
              }
              const comment: IComment = {
                id: String(item.id),
                productId: productId,
                username: item.user.username,
                nickname: item.user.nickname || item.user.username,
                avatar: item.user.avatar,
                content: item.content,
                timestamp: new Date(item.createdAt).getTime(),
                likes: item.likeCount || 0,
                dislikes: item.dislikeCount || 0,
                likedBy: [],
                dislikedBy: [],
                replies: replies,
                userVote: item.userVote || undefined
              };
              serverComments.push(comment);
            }
            
            // 重要：将服务器数据同步到本地存储，以便 addReply 能找到正确的评论
            if (CommentManager.preferencesInstance) {
              const allLocalComments = await CommentManager.getAllComments();
              // 移除该商品的旧评论，替换为服务器评论
              const otherComments = allLocalComments.filter(c => c.productId !== productId);
              const updatedComments = [...otherComments, ...serverComments];
              await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(updatedComments));
              await CommentManager.preferencesInstance.flush();
            }
            
            return serverComments;
          }
        } catch (err) {
          console.warn('CommentManager: Failed to get from server, fallback to local');
        }
      }
      
      const allComments = await CommentManager.getAllComments();
      const productComments = allComments.filter(comment => comment.productId === productId);
      // Sort by timestamp descending (newest first)
      productComments.sort((a, b) => b.timestamp - a.timestamp);
      return productComments;
    } catch (err) {
      console.error('Failed to get comments by product ID:', err);
      return [];
    }
  }

  /**
   * Delete a comment
   */
  static async deleteComment(commentId: string): Promise<boolean> {
    try {
      console.log('CommentManager: Deleting comment with ID:', commentId);

      if (!CommentManager.preferencesInstance) {
        console.error('CommentManager: Preferences not initialized');
        return false;
      }

      // 服务器模式：先调用服务器删除
      let existing = await CommentManager.getAllComments();
      let parentCommentId = '';
      const targetComment = existing.find(c => c.id === commentId);
      if (!targetComment) {
        for (const c of existing) {
          if (c.replies && c.replies.some(r => r.id === commentId)) {
            parentCommentId = c.id;
            break;
          }
        }
      }
      if (SERVER_ENABLED) {
        try {
          const commentIdNum = parseInt(commentId);
          if (!isNaN(commentIdNum)) {
            const response = parentCommentId.length > 0
              ? await CommentApi.deleteReply(commentIdNum)
              : await CommentApi.deleteComment(commentIdNum);
            if (response.code !== 200 && response.code !== 204) {
              CommentManager.lastError = response.message || '删除失败';
              console.error('CommentManager: Server rejected delete, code=' + response.code);
              return false;
            }
          }
        } catch (err) {
          console.error('CommentManager: Failed to delete comment on server', err);
          return false;
        }
      }

      // 服务器成功后，删除本地缓存
      const comments = await CommentManager.getAllComments();
      if (parentCommentId.length > 0) {
        const parent = comments.find(c => c.id === parentCommentId);
        if (parent && parent.replies) {
          parent.replies = parent.replies.filter(r => r.id !== commentId);
          await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
          await CommentManager.preferencesInstance.flush();
          return true;
        }
      }
      console.log('CommentManager: Total comments before delete:', comments.length);

      const filteredComments = comments.filter(comment => comment.id !== commentId);
      console.log('CommentManager: Total comments after filter:', filteredComments.length);

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(filteredComments));
      await CommentManager.preferencesInstance.flush();
      console.log('CommentManager: Comment deleted successfully');
      return true;
    } catch (err) {
      console.error('CommentManager: Failed to delete comment:', err);
      return false;
    }
  }

  /**
   * Toggle like on a comment
   */
  static async toggleLike(commentId: string, username: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      const comments = await CommentManager.getAllComments();
      
      // 先在顶级评论中查找
      let comment: IComment | undefined = comments.find(c => c.id === commentId);
      let reply: IReply | undefined;
      
      // 如果找不到，在回复中查找
      if (!comment) {
        for (const c of comments) {
          if (c.replies) {
            reply = c.replies.find(r => r.id === commentId);
            if (reply) {
              comment = c; // 保留父评论引用
              break;
            }
          }
        }
      }

      // 获取当前投票状态
      const isLiked = reply ? reply.userVote === 'like' : (comment ? comment.userVote === 'like' : false);

      // 服务器模式：先同步到服务器
      if (SERVER_ENABLED) {
        try {
          const commentIdNum = parseInt(reply ? reply.id : commentId);
          if (!isNaN(commentIdNum)) {
            let response: ApiResponse;
            if (reply) {
              response = isLiked ? await CommentApi.unlikeReply(commentIdNum) : await CommentApi.likeReply(commentIdNum);
            } else if (isLiked) {
              // 已经点赞，取消点赞
              response = await CommentApi.unlikeComment(commentIdNum);
            } else {
              // 未点赞，点赞
              response = await CommentApi.likeComment(commentIdNum);
            }
            if (response.code !== 200) {
              console.error('CommentManager: Server rejected like/unlike');
              return false;
            }
            // 使用服务器返回的数据更新本地
            const data = response.data as Record<string, Object>;
            if (reply) {
              reply.likes = (data['likeCount'] as number) || 0;
              reply.dislikes = (data['dislikeCount'] as number) || 0;
              reply.userVote = data['userVote'] as string || undefined;
            } else if (comment) {
              comment.likes = (data['likeCount'] as number) || 0;
              comment.dislikes = (data['dislikeCount'] as number) || 0;
              comment.userVote = data['userVote'] as string || undefined;
            }
            
            // 服务器模式下直接返回成功，让调用者重新加载
            return true;
          }
        } catch (err) {
          console.error('CommentManager: Failed to sync like to server', err);
          return false;
        }
      } else {
        // 本地模式：手动切换
        if (!comment && !reply) {
          console.error('Comment not found');
          return false;
        }
        
        const target = reply || comment!;
        if (isLiked) {
          target.likes = Math.max(0, target.likes - 1);
          target.userVote = undefined;
        } else {
          // 如果之前是踩，先移除踩
          if (target.userVote === 'dislike') {
            target.dislikes = Math.max(0, target.dislikes - 1);
          }
          target.likes = (target.likes || 0) + 1;
          target.userVote = 'like';
        }
      }

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      return true;
    } catch (err) {
      console.error('Failed to toggle like:', err);
      return false;
    }
  }

  /**
   * Toggle dislike on a comment
   */
  static async toggleDislike(commentId: string, username: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      const comments = await CommentManager.getAllComments();
      
      // 先在顶级评论中查找
      let comment: IComment | undefined = comments.find(c => c.id === commentId);
      let reply: IReply | undefined;
      
      // 如果找不到，在回复中查找
      if (!comment) {
        for (const c of comments) {
          if (c.replies) {
            reply = c.replies.find(r => r.id === commentId);
            if (reply) {
              comment = c; // 保留父评论引用
              break;
            }
          }
        }
      }

      // 获取当前投票状态
      const isDisliked = reply ? reply.userVote === 'dislike' : (comment ? comment.userVote === 'dislike' : false);

      // 服务器模式：先同步到服务器
      if (SERVER_ENABLED) {
        try {
          const commentIdNum = parseInt(reply ? reply.id : commentId);
          if (!isNaN(commentIdNum)) {
            let response: ApiResponse;
            if (reply) {
              response = isDisliked ? await CommentApi.undislikeReply(commentIdNum) : await CommentApi.dislikeReply(commentIdNum);
            } else if (isDisliked) {
              // 已经踩，取消踩
              response = await CommentApi.undislikeComment(commentIdNum);
            } else {
              // 未踩，踩
              response = await CommentApi.dislikeComment(commentIdNum);
            }
            if (response.code !== 200) {
              console.error('CommentManager: Server rejected dislike/undislike');
              return false;
            }
            // 使用服务器返回的数据更新本地
            const data = response.data as Record<string, Object>;
            if (reply) {
              reply.likes = (data['likeCount'] as number) || 0;
              reply.dislikes = (data['dislikeCount'] as number) || 0;
              reply.userVote = data['userVote'] as string || undefined;
            } else if (comment) {
              comment.likes = (data['likeCount'] as number) || 0;
              comment.dislikes = (data['dislikeCount'] as number) || 0;
              comment.userVote = data['userVote'] as string || undefined;
            }
            
            // 服务器模式下直接返回成功，让调用者重新加载
            return true;
          }
        } catch (err) {
          console.error('CommentManager: Failed to sync dislike to server', err);
          return false;
        }
      } else {
        // 本地模式：手动切换
        if (!comment && !reply) {
          console.error('Comment not found');
          return false;
        }
        
        const target = reply || comment!;
        if (isDisliked) {
          target.dislikes = Math.max(0, target.dislikes - 1);
          target.userVote = undefined;
        } else {
          // 如果之前是赞，先移除赞
          if (target.userVote === 'like') {
            target.likes = Math.max(0, target.likes - 1);
          }
          target.dislikes = (target.dislikes || 0) + 1;
          target.userVote = 'dislike';
        }
      }

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      return true;
    } catch (err) {
      console.error('Failed to toggle dislike:', err);
      return false;
    }
  }

  /**
   * Add a reply to a comment (楼中楼)
   */
  static async addReply(commentId: string, username: string, content: string, avatar?: string, replyToUsername?: string, parentReplyId?: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      let serverReplyId: string = Date.now().toString();
      
      // 强制服务器模式：必须服务器确认后才保存本地
      if (SERVER_ENABLED) {
        try {
          const parentId = parentReplyId && parentReplyId.length > 0 ? parseInt(parentReplyId) : undefined;
          const response = await CommentApi.replyComment(parseInt(commentId), content, parentId);
          if (response.code !== 200 && response.code !== 201) {
            CommentManager.lastError = response.message || '回复失败，请重试';
            console.error('CommentManager: Server rejected reply');
            return false;
          }
          CommentManager.lastError = '';
          if (response.data && (response.data as Record<string, Object>)['id']) {
            serverReplyId = String((response.data as Record<string, Object>)['id']);
          }
        } catch (err) {
          console.error('CommentManager: Failed to post reply to server', err);
          return false;
        }
      }

      // 服务器成功后，保存到本地缓存
      const comments = await CommentManager.getAllComments();
      const comment = comments.find(c => c.id === commentId);

      if (!comment) {
        console.error('Comment not found');
        return false;
      }

      if (!comment.replies) {
        comment.replies = [];
      }

      const newReply: IReply = {
        id: serverReplyId,
        commentId: commentId,
        username: username,
        avatar: avatar,
        content: content,
        timestamp: Date.now(),
        replyToUsername: replyToUsername,
        likes: 0,
        dislikes: 0,
        likedBy: [],
        dislikedBy: []
      };

      comment.replies.push(newReply);

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      console.log('Reply added successfully');
      return true;
    } catch (err) {
      console.error('Failed to add reply:', err);
      return false;
    }
  }

  /**
   * Delete a reply
   */
  static async deleteReply(commentId: string, replyId: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      if (SERVER_ENABLED) {
        const numericReplyId = parseInt(replyId.replace(/\D/g, ''));
        if (numericReplyId > 0) {
          const response = await CommentApi.deleteReply(numericReplyId);
          if (response.code !== 200 && response.code !== 204) {
            CommentManager.lastError = response.message || '删除回复失败';
            console.error('CommentManager: Server rejected reply delete, code=' + response.code);
            return false;
          }
        }
      }

      const comments = await CommentManager.getAllComments();
      const comment = comments.find(c => c.id === commentId);

      if (!comment || !comment.replies) {
        console.error('Comment or replies not found');
        return false;
      }

      comment.replies = comment.replies.filter(r => r.id !== replyId);

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      console.log('Reply deleted successfully');
      return true;
    } catch (err) {
      console.error('Failed to delete reply:', err);
      return false;
    }
  }

  /**
   * Toggle like on a reply
   */
  static async toggleReplyLike(commentId: string, replyId: string, username: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      const comments = await CommentManager.getAllComments();
      const comment = comments.find(c => c.id === commentId);

      if (!comment || !comment.replies) {
        console.error('Comment or replies not found');
        return false;
      }

      const reply = comment.replies.find(r => r.id === replyId);
      if (!reply) {
        console.error('Reply not found');
        return false;
      }
      if (SERVER_ENABLED) {
        const idNum = parseInt(replyId);
        if (!isNaN(idNum)) {
          const isLiked = reply.userVote === 'like';
          const response = isLiked ? await CommentApi.unlikeReply(idNum) : await CommentApi.likeReply(idNum);
          if (response.code !== 200) return false;
          const data = response.data as Record<string, Object>;
          reply.likes = (data['likeCount'] as number) || 0;
          reply.dislikes = (data['dislikeCount'] as number) || 0;
          reply.userVote = (data['userVote'] as string) || undefined;
          return true;
        }
      }

      // Initialize arrays if undefined
      if (!reply.likedBy) reply.likedBy = [];
      if (!reply.dislikedBy) reply.dislikedBy = [];

      // Remove from dislike if exists
      const dislikeIndex = reply.dislikedBy.indexOf(username);
      if (dislikeIndex > -1) {
        reply.dislikedBy.splice(dislikeIndex, 1);
        reply.dislikes = Math.max(0, reply.dislikes - 1);
      }

      // Toggle like
      const likeIndex = reply.likedBy.indexOf(username);
      if (likeIndex > -1) {
        // Remove like
        reply.likedBy.splice(likeIndex, 1);
        reply.likes = Math.max(0, reply.likes - 1);
      } else {
        // Add like
        reply.likedBy.push(username);
        reply.likes = (reply.likes || 0) + 1;
      }

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      return true;
    } catch (err) {
      console.error('Failed to toggle reply like:', err);
      return false;
    }
  }

  /**
   * Toggle dislike on a reply
   */
  static async toggleReplyDislike(commentId: string, replyId: string, username: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      const comments = await CommentManager.getAllComments();
      const comment = comments.find(c => c.id === commentId);

      if (!comment || !comment.replies) {
        console.error('Comment or replies not found');
        return false;
      }

      const reply = comment.replies.find(r => r.id === replyId);
      if (!reply) {
        console.error('Reply not found');
        return false;
      }
      if (SERVER_ENABLED) {
        const idNum = parseInt(replyId);
        if (!isNaN(idNum)) {
          const isDisliked = reply.userVote === 'dislike';
          const response = isDisliked ? await CommentApi.undislikeReply(idNum) : await CommentApi.dislikeReply(idNum);
          if (response.code !== 200) return false;
          const data = response.data as Record<string, Object>;
          reply.likes = (data['likeCount'] as number) || 0;
          reply.dislikes = (data['dislikeCount'] as number) || 0;
          reply.userVote = (data['userVote'] as string) || undefined;
          return true;
        }
      }

      // Initialize arrays if undefined
      if (!reply.likedBy) reply.likedBy = [];
      if (!reply.dislikedBy) reply.dislikedBy = [];

      // Remove from like if exists
      const likeIndex = reply.likedBy.indexOf(username);
      if (likeIndex > -1) {
        reply.likedBy.splice(likeIndex, 1);
        reply.likes = Math.max(0, reply.likes - 1);
      }

      // Toggle dislike
      const dislikeIndex = reply.dislikedBy.indexOf(username);
      if (dislikeIndex > -1) {
        // Remove dislike
        reply.dislikedBy.splice(dislikeIndex, 1);
        reply.dislikes = Math.max(0, reply.dislikes - 1);
      } else {
        // Add dislike
        reply.dislikedBy.push(username);
        reply.dislikes = (reply.dislikes || 0) + 1;
      }

      await CommentManager.preferencesInstance.put(CommentManager.COMMENTS_KEY, JSON.stringify(comments));
      await CommentManager.preferencesInstance.flush();
      return true;
    } catch (err) {
      console.error('Failed to toggle reply dislike:', err);
      return false;
    }
  }
}
