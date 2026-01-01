/*
 * Follow Manager - Manage user follow relationships
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { FollowApi } from '../network/ApiService';

export interface IFollowRecord {
  follower: string;  // 关注者
  followee: string;  // 被关注者
  timestamp: number;
}

export class FollowManager {
  private static preferencesInstance: preferences.Preferences | null = null;
  private static readonly PREFERENCES_NAME = 'FollowPreferences';
  private static readonly FOLLOWS_KEY = 'follows';

  /**
   * Initialize preferences
   */
  static async init(context: Context): Promise<void> {
    try {
      FollowManager.preferencesInstance = await preferences.getPreferences(context, FollowManager.PREFERENCES_NAME);
      console.log('FollowManager initialized successfully');
    } catch (err) {
      console.error('Failed to initialize FollowManager:', err);
    }
  }

  /**
   * Get all follow records
   */
  private static async getAllFollows(): Promise<IFollowRecord[]> {
    try {
      if (!FollowManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return [];
      }

      const followsStr = await FollowManager.preferencesInstance.get(FollowManager.FOLLOWS_KEY, '[]') as string;
      return JSON.parse(followsStr) as IFollowRecord[];
    } catch (err) {
      console.error('Failed to get all follows:', err);
      return [];
    }
  }

  /**
   * Follow a user
   */
  static async followUser(follower: string, followee: string, followeeId?: number): Promise<boolean> {
    try {
      if (!FollowManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      // 强制服务器模式：必须服务器确认后才保存本地
      if (SERVER_ENABLED && followeeId) {
        try {
          const response = await FollowApi.follow(followeeId);
          if (response.code !== 200 && response.code !== 201) {
            console.error('FollowManager: Server rejected follow request');
            return false;
          }
        } catch (err) {
          console.error('FollowManager: Failed to follow on server', err);
          return false;
        }
      } else if (SERVER_ENABLED && !followeeId) {
        console.error('FollowManager: followeeId required for server mode');
        return false;
      }

      // 服务器成功后，保存到本地缓存
      const follows = await FollowManager.getAllFollows();
      if (follows.some(f => f.follower === follower && f.followee === followee)) {
        console.log('Already following this user locally');
        return true;
      }

      const newFollow: IFollowRecord = {
        follower: follower,
        followee: followee,
        timestamp: Date.now()
      };

      follows.push(newFollow);
      await FollowManager.preferencesInstance.put(FollowManager.FOLLOWS_KEY, JSON.stringify(follows));
      await FollowManager.preferencesInstance.flush();
      
      console.log('Follow successful:', follower, '-> ', followee);
      return true;
    } catch (err) {
      console.error('Failed to follow user:', err);
      return false;
    }
  }

  /**
   * Unfollow a user
   */
  static async unfollowUser(follower: string, followee: string, followeeId?: number): Promise<boolean> {
    try {
      if (!FollowManager.preferencesInstance) {
        console.error('Preferences not initialized');
        return false;
      }

      // 强制服务器模式：必须服务器确认后才删除本地
      if (SERVER_ENABLED && followeeId) {
        try {
          const response = await FollowApi.unfollow(followeeId);
          if (response.code !== 200 && response.code !== 204) {
            console.error('FollowManager: Server rejected unfollow request');
            return false;
          }
        } catch (err) {
          console.error('FollowManager: Failed to unfollow on server', err);
          return false;
        }
      } else if (SERVER_ENABLED && !followeeId) {
        console.error('FollowManager: followeeId required for server mode');
        return false;
      }

      // 服务器成功后，删除本地缓存
      const follows = await FollowManager.getAllFollows();
      const filteredFollows = follows.filter(f => !(f.follower === follower && f.followee === followee));

      await FollowManager.preferencesInstance.put(FollowManager.FOLLOWS_KEY, JSON.stringify(filteredFollows));
      await FollowManager.preferencesInstance.flush();
      
      console.log('Unfollow successful:', follower, '-> ', followee);
      return true;
    } catch (err) {
      console.error('Failed to unfollow user:', err);
      return false;
    }
  }

  /**
   * Check if a user is following another user
   */
  static async isFollowing(follower: string, followee: string): Promise<boolean> {
    try {
      const follows = await FollowManager.getAllFollows();
      return follows.some(f => f.follower === follower && f.followee === followee);
    } catch (err) {
      console.error('Failed to check follow status:', err);
      return false;
    }
  }

  /**
   * Get follower count (number of people following this user)
   */
  static async getFollowerCount(username: string): Promise<number> {
    try {
      const follows = await FollowManager.getAllFollows();
      return follows.filter(f => f.followee === username).length;
    } catch (err) {
      console.error('Failed to get follower count:', err);
      return 0;
    }
  }

  /**
   * Get following count (number of people this user is following)
   */
  static async getFollowingCount(username: string): Promise<number> {
    try {
      const follows = await FollowManager.getAllFollows();
      return follows.filter(f => f.follower === username).length;
    } catch (err) {
      console.error('Failed to get following count:', err);
      return 0;
    }
  }

  /**
   * Get list of users this user is following
   */
  static async getFollowingList(username: string): Promise<string[]> {
    try {
      const follows = await FollowManager.getAllFollows();
      return follows
        .filter(f => f.follower === username)
        .map(f => f.followee);
    } catch (err) {
      console.error('Failed to get following list:', err);
      return [];
    }
  }

  /**
   * Get list of followers (users following this user)
   */
  static async getFollowerList(username: string): Promise<string[]> {
    try {
      const follows = await FollowManager.getAllFollows();
      return follows
        .filter(f => f.followee === username)
        .map(f => f.follower);
    } catch (err) {
      console.error('Failed to get follower list:', err);
      return [];
    }
  }
}
