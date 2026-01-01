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

import { preferences } from '@kit.ArkData';
import User, { IUser } from '../../viewmodel/User';
import Logger from './Logger';
import { SERVER_ENABLED, TOKEN_STORAGE_KEY, USER_ID_STORAGE_KEY } from '../constants/ServerConfig';
import { AuthApi } from '../network/ApiService';

/**
 * Current user interface (without password).
 */
export interface CurrentUser {
  id: number;
  username: string;
  email?: string;
  phone?: string;
  avatar?: string;
  nickname?: string;
  gender?: string;
  birthday?: string;
  location?: string;
  memberLevel?: number;
  points?: number;
}

/**
 * 认证结果
 */
export class AuthResult {
  success: boolean = false;
  errorType: string = ''; // 'server_offline' | 'invalid_credentials' | 'username_exists' | 'unknown'
  message: string = '';
}

/**
 * User manager for handling user authentication and storage.
 */
export class UserManager {
  private static readonly PREFERENCE_NAME = 'userPreferences';
  private static readonly KEY_USERS = 'users';
  private static readonly KEY_CURRENT_USER = 'currentUser';
  private static readonly KEY_SERVER_USER_ID = USER_ID_STORAGE_KEY;
  private static readonly KEY_AUTH_TOKEN = TOKEN_STORAGE_KEY;
  private static dataPreferences: preferences.Preferences | null = null;

  /**
   * Initialize preferences.
   */
  static async init(context: Context): Promise<void> {
    try {
      UserManager.dataPreferences = await preferences.getPreferences(context, UserManager.PREFERENCE_NAME);
      Logger.info('UserManager', 'Preferences initialized successfully');
    } catch (err) {
      Logger.error('UserManager', `Failed to initialize preferences: ${JSON.stringify(err)}`);
    }
  }

  /**
   * Get all registered usernames (for debugging).
   */
  static async getAllUsernames(): Promise<string[]> {
    if (!UserManager.dataPreferences) {
      return [];
    }

    try {
      const usersJson = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users: IUser[] = JSON.parse(usersJson);
      return users.map(user => user.username);
    } catch (err) {
      Logger.error('UserManager', `Failed to get usernames: ${JSON.stringify(err)}`);
      return [];
    }
  }

  /**
   * Clear all user data (for debugging/testing).
   */
  static async clearAllData(): Promise<void> {
    if (!UserManager.dataPreferences) {
      Logger.warn('UserManager', 'Preferences not initialized');
      return;
    }

    try {
      await UserManager.dataPreferences.clear();
      await UserManager.dataPreferences.flush();
      Logger.info('UserManager', 'All user data cleared');
    } catch (err) {
      Logger.error('UserManager', `Failed to clear data: ${JSON.stringify(err)}`);
    }
  }

  /**
   * Register a new user.
   */
  static async register(user: IUser): Promise<boolean> {
    const result = await UserManager.registerWithResult(user);
    return result.success;
  }

  /**
   * Register a new user with detailed result.
   */
  static async registerWithResult(user: IUser): Promise<AuthResult> {
    const result = new AuthResult();
    try {
      if (!UserManager.dataPreferences) {
        Logger.error('UserManager', 'Preferences not initialized');
        result.errorType = 'unknown';
        result.message = '系统初始化失败';
        return result;
      }

      // 强制服务器注册模式
      if (SERVER_ENABLED) {
        try {
          const response = await AuthApi.register(user.username, user.password, user.nickname || user.username);
          if (response.code === 200 && response.data) {
            // 设置 HttpClient 的 token（重要！）
            AuthApi.setToken(response.data.token);
            
            // 保存 token 和用户ID
            await UserManager.dataPreferences.put(UserManager.KEY_AUTH_TOKEN, response.data.token);
            await UserManager.dataPreferences.put(UserManager.KEY_SERVER_USER_ID, String(response.data.user.id));
            await UserManager.dataPreferences.flush();
            Logger.info('UserManager', 'User registered on server successfully');
            result.success = true;
            result.message = '注册成功';
            return result;
          } else {
            Logger.error('UserManager', 'Server register failed: ' + response.message);
            result.errorType = 'username_exists';
            result.message = response.message || '用户名已存在';
            return result;
          }
        } catch (err) {
          Logger.error('UserManager', 'Server connection failed, cannot register');
          result.errorType = 'server_offline';
          result.message = '无法连接到服务器，请检查网络';
          return result;
        }
      }

      // 离线模式：本地注册（仅当 SERVER_ENABLED = false 时）
      const usersJson = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users: IUser[] = JSON.parse(usersJson);

      const existingUser = users.find(u => u.username === user.username);
      if (existingUser) {
        Logger.warn('UserManager', 'Username already exists');
        result.errorType = 'username_exists';
        result.message = '用户名已存在';
        return result;
      }

      users.push(user);
      await UserManager.dataPreferences.put(UserManager.KEY_USERS, JSON.stringify(users));
      await UserManager.dataPreferences.flush();

      Logger.info('UserManager', 'User registered locally');
      result.success = true;
      result.message = '注册成功';
      return result;
    } catch (err) {
      Logger.error('UserManager', `Failed to register user: ${JSON.stringify(err)}`);
      result.errorType = 'unknown';
      result.message = '注册失败，请重试';
      return result;
    }
  }

  /**
   * Login user.
   */
  static async login(username: string, password: string): Promise<boolean> {
    const result = await UserManager.loginWithResult(username, password);
    return result.success;
  }

  /**
   * Login user with detailed result.
   */
  static async loginWithResult(username: string, password: string): Promise<AuthResult> {
    const result = new AuthResult();
    try {
      if (!UserManager.dataPreferences) {
        Logger.error('UserManager', 'Preferences not initialized');
        result.errorType = 'unknown';
        result.message = '系统初始化失败';
        return result;
      }

      // 强制服务器登录模式
      if (SERVER_ENABLED) {
        try {
          const response = await AuthApi.login(username, password);
          if (response.code === 200 && response.data) {
            // 设置 HttpClient 的 token（重要！）
            AuthApi.setToken(response.data.token);
            
            // 保存 token 和用户ID
            await UserManager.dataPreferences.put(UserManager.KEY_AUTH_TOKEN, response.data.token);
            await UserManager.dataPreferences.put(UserManager.KEY_SERVER_USER_ID, String(response.data.user.id));
            
            // 将服务器用户信息保存到本地
            const serverUser = response.data.user;
            const currentUser: CurrentUser = {
              id: serverUser.id,
              username: serverUser.username,
              email: serverUser.email,
              phone: serverUser.phone,
              avatar: serverUser.avatar,
              nickname: serverUser.nickname,
              gender: serverUser.gender,
              birthday: serverUser.birthday
            };
            await UserManager.dataPreferences.put(UserManager.KEY_CURRENT_USER, JSON.stringify(currentUser));
            await UserManager.dataPreferences.flush();
            
            Logger.info('UserManager', 'User logged in via server successfully');
            result.success = true;
            result.message = '登录成功';
            return result;
          } else {
            Logger.error('UserManager', 'Server login failed: ' + response.message);
            result.errorType = 'invalid_credentials';
            result.message = response.message || '用户名或密码错误';
            return result;
          }
        } catch (err) {
          Logger.error('UserManager', 'Server connection failed, cannot login');
          result.errorType = 'server_offline';
          result.message = '无法连接到服务器，请检查网络';
          return result;
        }
      }

      // 离线模式：本地登录（仅当 SERVER_ENABLED = false 时）
      const usersJson = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users: IUser[] = JSON.parse(usersJson);

      const user = users.find(u => u.username === username && u.password === password);
      if (!user) {
        Logger.warn('UserManager', 'Invalid username or password');
        result.errorType = 'invalid_credentials';
        result.message = '用户名或密码错误';
        return result;
      }

      const currentUser: CurrentUser = {
        id: 0, // 本地用户没有服务器ID
        username: user.username,
        email: user.email,
        phone: user.phone,
        avatar: user.avatar,
        nickname: user.nickname,
        gender: user.gender,
        birthday: user.birthday,
        location: user.location,
        memberLevel: user.memberLevel || 1,
        points: user.points || 0
      };
      await UserManager.dataPreferences.put(UserManager.KEY_CURRENT_USER, JSON.stringify(currentUser));
      await UserManager.dataPreferences.flush();

      Logger.info('UserManager', 'User logged in locally');
      result.success = true;
      result.message = '登录成功';
      return result;
    } catch (err) {
      Logger.error('UserManager', `Failed to login: ${JSON.stringify(err)}`);
      result.errorType = 'unknown';
      result.message = '登录失败，请重试';
      return result;
    }
  }

  /**
   * Logout current user.
   */
  static async logout(): Promise<void> {
    try {
      if (!UserManager.dataPreferences) {
        Logger.error('UserManager', 'Preferences not initialized');
        return;
      }

      // 清除服务器登录状态
      if (SERVER_ENABLED) {
        AuthApi.logout();
        await UserManager.dataPreferences.delete(UserManager.KEY_AUTH_TOKEN);
        await UserManager.dataPreferences.delete(UserManager.KEY_SERVER_USER_ID);
      }

      await UserManager.dataPreferences.delete(UserManager.KEY_CURRENT_USER);
      await UserManager.dataPreferences.flush();
      Logger.info('UserManager', 'User logged out successfully');
    } catch (err) {
      Logger.error('UserManager', `Failed to logout: ${JSON.stringify(err)}`);
    }
  }

  /**
   * Check if user is logged in.
   */
  static async isLoggedIn(): Promise<boolean> {
    try {
      if (!UserManager.dataPreferences) {
        return false;
      }

      const currentUser = await UserManager.dataPreferences.get(UserManager.KEY_CURRENT_USER, '') as string;
      return currentUser !== '';
    } catch (err) {
      Logger.error('UserManager', `Failed to check login status: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Get current logged in user.
   */
  static async getCurrentUser(): Promise<CurrentUser | null> {
    try {
      if (!UserManager.dataPreferences) {
        return null;
      }

      const currentUserJson = await UserManager.dataPreferences.get(UserManager.KEY_CURRENT_USER, '') as string;
      if (currentUserJson === '') {
        return null;
      }

      return JSON.parse(currentUserJson) as CurrentUser;
    } catch (err) {
      Logger.error('UserManager', `Failed to get current user: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /**
   * Update user profile information.
   */
  static async updateUserProfile(updates: Partial<CurrentUser>): Promise<boolean> {
    try {
      if (!UserManager.dataPreferences) {
        Logger.error('UserManager', 'Preferences not initialized');
        return false;
      }

      // Get current user
      const currentUser = await UserManager.getCurrentUser();
      if (!currentUser) {
        Logger.error('UserManager', 'No user is currently logged in');
        return false;
      }

      // Get all users
      const usersJson = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users: IUser[] = JSON.parse(usersJson);

      // Find and update the user
      const userIndex = users.findIndex(u => u.username === currentUser.username);
      if (userIndex === -1) {
        Logger.error('UserManager', 'User not found in database');
        return false;
      }

      // Update user data
      if (updates.username !== undefined) {
        users[userIndex].username = updates.username;
      }
      if (updates.email !== undefined) {
        users[userIndex].email = updates.email;
      }
      if (updates.phone !== undefined) {
        users[userIndex].phone = updates.phone;
      }
      if (updates.avatar !== undefined) {
        users[userIndex].avatar = updates.avatar;
      }
      if (updates.nickname !== undefined) {
        users[userIndex].nickname = updates.nickname;
      }
      if (updates.gender !== undefined) {
        users[userIndex].gender = updates.gender;
      }
      if (updates.birthday !== undefined) {
        users[userIndex].birthday = updates.birthday;
      }
      if (updates.location !== undefined) {
        users[userIndex].location = updates.location;
      }
      if (updates.memberLevel !== undefined) {
        users[userIndex].memberLevel = updates.memberLevel;
      }
      if (updates.points !== undefined) {
        users[userIndex].points = updates.points;
      }

      // Save updated users
      await UserManager.dataPreferences.put(UserManager.KEY_USERS, JSON.stringify(users));
      await UserManager.dataPreferences.flush();

      // Update current user
      const updatedCurrentUser: CurrentUser = {
        id: currentUser.id,
        username: users[userIndex].username,
        email: users[userIndex].email,
        phone: users[userIndex].phone,
        avatar: users[userIndex].avatar,
        nickname: users[userIndex].nickname,
        gender: users[userIndex].gender,
        birthday: users[userIndex].birthday,
        location: users[userIndex].location,
        memberLevel: users[userIndex].memberLevel,
        points: users[userIndex].points
      };
      await UserManager.dataPreferences.put(UserManager.KEY_CURRENT_USER, JSON.stringify(updatedCurrentUser));
      await UserManager.dataPreferences.flush();

      Logger.info('UserManager', 'User profile updated successfully');
      return true;
    } catch (err) {
      Logger.error('UserManager', `Failed to update user profile: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /**
   * Get user info by username.
   */
  static async getUserInfo(username: string): Promise<IUser | null> {
    try {
      if (!UserManager.dataPreferences) {
        Logger.error('UserManager', 'Preferences not initialized');
        return null;
      }

      const usersStr = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users = JSON.parse(usersStr) as IUser[];

      const user = users.find(u => u.username === username);
      if (!user) {
        Logger.warn('UserManager', `User ${username} not found`);
        return null;
      }

      return user;
    } catch (err) {
      Logger.error('UserManager', `Failed to get user info: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /**
   * 恢复服务器会话（从保存的 token）
   */
  static async restoreServerSession(): Promise<boolean> {
    if (!SERVER_ENABLED || !UserManager.dataPreferences) {
      return false;
    }

    try {
      const token = await UserManager.dataPreferences.get(UserManager.KEY_AUTH_TOKEN, '') as string;
      if (token && token.length > 0) {
        AuthApi.setToken(token);
        // 验证 token 是否有效
        const response = await AuthApi.getCurrentUser();
        if (response.code === 200 && response.data) {
          Logger.info('UserManager', 'Server session restored successfully');
          return true;
        } else {
          // Token 无效，清除
          await UserManager.dataPreferences.delete(UserManager.KEY_AUTH_TOKEN);
          await UserManager.dataPreferences.delete(UserManager.KEY_SERVER_USER_ID);
          await UserManager.dataPreferences.flush();
        }
      }
    } catch (err) {
      Logger.error('UserManager', 'Failed to restore server session');
    }
    return false;
  }

  /**
   * 获取服务器用户ID
   */
  static async getServerUserId(): Promise<number | null> {
    if (!UserManager.dataPreferences) {
      return null;
    }

    try {
      const userId = await UserManager.dataPreferences.get(UserManager.KEY_SERVER_USER_ID, '') as string;
      if (userId && userId.length > 0) {
        return parseInt(userId);
      }
    } catch (err) {
      Logger.error('UserManager', 'Failed to get server user id');
    }
    return null;
  }
}

