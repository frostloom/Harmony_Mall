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
import Comment, { IComment } from '../bean/Comment';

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
  static async addComment(productId: string, username: string, content: string): Promise<boolean> {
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
        content: content,
        timestamp: Date.now()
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
}

