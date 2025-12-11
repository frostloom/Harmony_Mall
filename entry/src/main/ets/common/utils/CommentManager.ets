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

/**
 * Comment Manager - handles comment storage and retrieval
 */
export class CommentManager {
  private static preferencesInstance: preferences.Preferences | null = null;
  private static readonly PREFERENCES_NAME = 'CommentPreferences';
  private static readonly COMMENTS_KEY = 'comments';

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

      const comments = await CommentManager.getAllComments();
      const newComment: IComment = {
        id: Date.now().toString(),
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

      const comments = await CommentManager.getAllComments();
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
      const comment = comments.find(c => c.id === commentId);

      if (!comment) {
        console.error('Comment not found');
        return false;
      }

      // Initialize arrays if undefined
      if (!comment.likedBy) comment.likedBy = [];
      if (!comment.dislikedBy) comment.dislikedBy = [];

      // Remove from dislike if exists
      const dislikeIndex = comment.dislikedBy.indexOf(username);
      if (dislikeIndex > -1) {
        comment.dislikedBy.splice(dislikeIndex, 1);
        comment.dislikes = Math.max(0, comment.dislikes - 1);
      }

      // Toggle like
      const likeIndex = comment.likedBy.indexOf(username);
      if (likeIndex > -1) {
        // Unlike
        comment.likedBy.splice(likeIndex, 1);
        comment.likes = Math.max(0, comment.likes - 1);
      } else {
        // Like
        comment.likedBy.push(username);
        comment.likes = (comment.likes || 0) + 1;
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
      const comment = comments.find(c => c.id === commentId);

      if (!comment) {
        console.error('Comment not found');
        return false;
      }

      // Initialize arrays if undefined
      if (!comment.likedBy) comment.likedBy = [];
      if (!comment.dislikedBy) comment.dislikedBy = [];

      // Remove from like if exists
      const likeIndex = comment.likedBy.indexOf(username);
      if (likeIndex > -1) {
        comment.likedBy.splice(likeIndex, 1);
        comment.likes = Math.max(0, comment.likes - 1);
      }

      // Toggle dislike
      const dislikeIndex = comment.dislikedBy.indexOf(username);
      if (dislikeIndex > -1) {
        // Remove dislike
        comment.dislikedBy.splice(dislikeIndex, 1);
        comment.dislikes = Math.max(0, comment.dislikes - 1);
      } else {
        // Dislike
        comment.dislikedBy.push(username);
        comment.dislikes = (comment.dislikes || 0) + 1;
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
  static async addReply(commentId: string, username: string, content: string, avatar?: string, replyToUsername?: string): Promise<boolean> {
    try {
      if (!CommentManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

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
        id: Date.now().toString(),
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
