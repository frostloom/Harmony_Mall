/*
 * Follow Manager - Manage user follow relationships
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { FollowApi } from '../network/ApiService';
import { FollowUserInfo } from '../network/ApiModels';

export interface IFollowRecord {
  follower: string;  // 关注者
  followee: string;  // 被关注者
  timestamp: number;
}

// 关注统计数据接口
export interface IFollowStats {
  followingCount: number;
  followerCount: number;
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
        console.error('FollowManager: Preferences not initialized');
        return false;
      }

      console.info(`FollowManager: followUser called - follower=${follower}, followee=${followee}, followeeId=${followeeId}`);

      // 强制服务器模式：必须服务器确认后才保存本地
      if (SERVER_ENABLED && followeeId !== undefined && followeeId > 0) {
        try {
          console.info(`FollowManager: Calling FollowApi.follow(${followeeId})`);
          const response = await FollowApi.follow(followeeId);
          console.info(`FollowManager: FollowApi.follow response code=${response.code}, message=${response.message}`);
          if (response.code !== 200 && response.code !== 201) {
            console.error(`FollowManager: Server rejected follow request, code=${response.code}`);
            return false;
          }
        } catch (err) {
          console.error('FollowManager: Failed to follow on server', err);
          return false;
        }
      } else if (SERVER_ENABLED && (followeeId === undefined || followeeId <= 0)) {
        console.error(`FollowManager: followeeId required for server mode, got: ${followeeId}`);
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
        console.error('FollowManager: Preferences not initialized');
        return false;
      }

      console.info(`FollowManager: unfollowUser called - follower=${follower}, followee=${followee}, followeeId=${followeeId}`);

      // 强制服务器模式：必须服务器确认后才删除本地
      if (SERVER_ENABLED && followeeId !== undefined && followeeId > 0) {
        try {
          const response = await FollowApi.unfollow(followeeId);
          console.info(`FollowManager: FollowApi.unfollow response code=${response.code}`);
          if (response.code !== 200 && response.code !== 204) {
            console.error(`FollowManager: Server rejected unfollow request, code=${response.code}`);
            return false;
          }
        } catch (err) {
          console.error('FollowManager: Failed to unfollow on server', err);
          return false;
        }
      } else if (SERVER_ENABLED && (followeeId === undefined || followeeId <= 0)) {
        console.error(`FollowManager: followeeId required for server mode, got: ${followeeId}`);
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
  static async isFollowing(follower: string, followee: string, followeeId?: number): Promise<boolean> {
    try {
      // 服务器模式下优先查询服务器
      if (SERVER_ENABLED && followeeId !== undefined && followeeId > 0) {
        try {
          const response = await FollowApi.checkFollow(followeeId);
          console.info(`FollowManager: checkFollow response code=${response.code}, isFollowing=${response.isFollowing}`);
          if (response.code === 200) {
            return response.isFollowing;
          }
        } catch (err) {
          console.error('FollowManager: Failed to check follow status from server, fallback to local', err);
        }
      }
      
      // 回退到本地检查
      const follows = await FollowManager.getAllFollows();
      return follows.some(f => f.follower === follower && f.followee === followee);
    } catch (err) {
      console.error('Failed to check follow status:', err);
      return false;
    }
  }

  /**
   * Get follower count (number of people following this user)
   * 优先从服务器获取
   */
  static async getFollowerCount(username: string, userId?: number): Promise<number> {
    try {
      // 服务器模式下优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getStats(userId);
          console.info(`FollowManager: getStats response code=${response.code}`);
          if (response.code === 200 && response.data) {
            console.info(`FollowManager: Server returned followerCount=${response.data.followerCount}`);
            return response.data.followerCount;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get follower count from server, fallback to local', err);
        }
      }
      
      // 回退到本地
      const follows = await FollowManager.getAllFollows();
      return follows.filter(f => f.followee === username).length;
    } catch (err) {
      console.error('Failed to get follower count:', err);
      return 0;
    }
  }

  /**
   * Get following count (number of people this user is following)
   * 优先从服务器获取
   */
  static async getFollowingCount(username: string, userId?: number): Promise<number> {
    try {
      // 服务器模式下优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getStats(userId);
          console.info(`FollowManager: getStats response code=${response.code}`);
          if (response.code === 200 && response.data) {
            console.info(`FollowManager: Server returned followingCount=${response.data.followingCount}`);
            return response.data.followingCount;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get following count from server, fallback to local', err);
        }
      }
      
      // 回退到本地
      const follows = await FollowManager.getAllFollows();
      return follows.filter(f => f.follower === username).length;
    } catch (err) {
      console.error('Failed to get following count:', err);
      return 0;
    }
  }

  /**
   * Get list of users this user is following
   * 优先从服务器获取
   */
  static async getFollowingList(username: string, userId?: number): Promise<string[]> {
    try {
      // 服务器模式下优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getFollowing(userId);
          console.info(`FollowManager: getFollowingList response code=${response.code}`);
          if (response.code === 200 && response.data && response.data.list) {
            const usernames = response.data.list.map(user => user.username);
            console.info(`FollowManager: Server returned ${usernames.length} following users`);
            return usernames;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get following list from server, fallback to local', err);
        }
      }
      
      // 回退到本地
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
   * 优先从服务器获取
   */
  static async getFollowerList(username: string, userId?: number): Promise<string[]> {
    try {
      // 服务器模式下优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getFollowers(userId);
          console.info(`FollowManager: getFollowerList response code=${response.code}`);
          if (response.code === 200 && response.data && response.data.list) {
            const usernames = response.data.list.map(user => user.username);
            console.info(`FollowManager: Server returned ${usernames.length} followers`);
            return usernames;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get follower list from server, fallback to local', err);
        }
      }
      
      // 回退到本地
      const follows = await FollowManager.getAllFollows();
      return follows
        .filter(f => f.followee === username)
        .map(f => f.follower);
    } catch (err) {
      console.error('Failed to get follower list:', err);
      return [];
    }
  }

  /**
   * Get both following and follower counts in one API call
   * 优化：一次请求获取两个统计值
   */
  static async getFollowStats(userId?: number): Promise<IFollowStats> {
    try {
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getStats(userId);
          console.info(`FollowManager: getFollowStats response code=${response.code}`);
          if (response.code === 200 && response.data) {
            console.info(`FollowManager: Server returned followingCount=${response.data.followingCount}, followerCount=${response.data.followerCount}`);
            const stats: IFollowStats = {
              followingCount: response.data.followingCount,
              followerCount: response.data.followerCount
            };
            return stats;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get follow stats from server, fallback to local', err);
        }
      }

      // 回退到本地
      const follows = await FollowManager.getAllFollows();
      const localStats: IFollowStats = {
        followingCount: follows.length,
        followerCount: 0
      };
      return localStats;
    } catch (err) {
      console.error('Failed to get follow stats:', err);
      const emptyStats: IFollowStats = { followingCount: 0, followerCount: 0 };
      return emptyStats;
    }
  }

  /**
   * Get full user info list of users this user is following
   * 返回完整的用户信息列表（包含 ID）
   */
  static async getFollowingUsers(userId?: number): Promise<FollowUserInfo[]> {
    try {
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getFollowing(userId);
          console.info(`FollowManager: getFollowingUsers response code=${response.code}`);
          if (response.code === 200 && response.data && response.data.list) {
            console.info(`FollowManager: Server returned ${response.data.list.length} following users`);
            return response.data.list;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get following users from server', err);
        }
      }
      return [];
    } catch (err) {
      console.error('Failed to get following users:', err);
      return [];
    }
  }

  /**
   * Get full user info list of followers
   * 返回完整的粉丝信息列表（包含 ID）
   */
  static async getFollowerUsers(userId?: number): Promise<FollowUserInfo[]> {
    try {
      if (SERVER_ENABLED) {
        try {
          const response = await FollowApi.getFollowers(userId);
          console.info(`FollowManager: getFollowerUsers response code=${response.code}`);
          if (response.code === 200 && response.data && response.data.list) {
            console.info(`FollowManager: Server returned ${response.data.list.length} followers`);
            return response.data.list;
          }
        } catch (err) {
          console.error('FollowManager: Failed to get follower users from server', err);
        }
      }
      return [];
    } catch (err) {
      console.error('Failed to get follower users:', err);
      return [];
    }
  }
}
