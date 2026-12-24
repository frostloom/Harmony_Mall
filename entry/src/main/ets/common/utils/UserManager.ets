/*
 * User manager backed by the shared my-market Keycloak identity.
 * Local credentials are replaced by OIDC; the Keycloak subject id is the username.
 */
import { preferences } from '@kit.ArkData';
import User, { IUser } from '../../viewmodel/User';
import Logger from './Logger';
import { SERVER_ENABLED, TOKEN_STORAGE_KEY, USER_ID_STORAGE_KEY } from '../constants/ServerConfig';
import { AuthApi } from '../network/ApiService';
import { OidcAuth, OidcClaims } from './OidcAuth';
import { httpClient } from '../network/HttpClient';

interface ProfileUpdatePayload {
  email: string;
  displayName: string;
  phone: string;
  avatarUrl: string;
  expectedVersion: number;
}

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

export class AuthResult {
  success: boolean = false;
  errorType: string = '';
  message: string = '';
}

export class UserManager {
  private static readonly PREFERENCE_NAME = 'userPreferences';
  private static readonly KEY_USERS = 'users';
  private static readonly KEY_CURRENT_USER = 'currentUser';
  private static readonly KEY_SERVER_USER_ID = USER_ID_STORAGE_KEY;
  private static readonly KEY_AUTH_TOKEN = TOKEN_STORAGE_KEY;
  private static dataPreferences: preferences.Preferences | null = null;

  static async init(context: Context): Promise<void> {
    try {
      UserManager.dataPreferences = await preferences.getPreferences(context, UserManager.PREFERENCE_NAME);
      await OidcAuth.init(context);
      Logger.info('UserManager', 'Preferences initialized successfully');
    } catch (err) {
      Logger.error('UserManager', `Failed to initialize preferences: ${JSON.stringify(err)}`);
    }
  }

  /** Stable positive integer key for list rendering; the real identity is subjectId. */
  static numericId(subjectId: string): number {
    let hash = 2166136261;
    for (let i = 0; i < subjectId.length; i++) {
      hash = (hash ^ subjectId.charCodeAt(i)) >>> 0;
      hash = Math.imul(hash, 16777619) >>> 0;
    }
    return (hash % 2147483647) + 1;
  }

  private static async saveCurrentUser(user: CurrentUser): Promise<void> {
    if (!UserManager.dataPreferences) return;
    await UserManager.dataPreferences.put(UserManager.KEY_CURRENT_USER, JSON.stringify(user));
    if (user.id > 0) {
      await UserManager.dataPreferences.put(UserManager.KEY_SERVER_USER_ID, String(user.id));
    }
    await UserManager.dataPreferences.flush();
  }

  private static async fetchProfile(): Promise<Record<string, Object> | null> {
    try {
      const response = await httpClient.get('/me/profile');
      if (response.code === 200) {
        const data = JSON.parse(response.data) as Record<string, Object>;
        return data;
      }
    } catch (err) {
      Logger.warn('UserManager', `Profile fetch failed: ${JSON.stringify(err)}`);
    }
    return null;
  }

  /** Fill blank my-market profile fields from Keycloak claims so reviews show the account name. */
  private static async syncProfileFromClaims(claims: OidcClaims,
    profile: Record<string, Object> | null): Promise<Record<string, Object> | null> {
    if (profile === null) return profile;
    const display = (profile['displayName'] as string) || '';
    const email = (profile['email'] as string) || '';
    const avatar = (profile['avatarUrl'] as string) || '';
    const nextDisplay = display.length > 0 ? display : (claims.name || claims.username);
    const nextEmail = email.length > 0 ? email : claims.email;
    const nextAvatar = avatar.length > 0 ? avatar : claims.avatar;
    if (nextDisplay === display && nextEmail === email && nextAvatar === avatar) return profile;
    const payload: ProfileUpdatePayload = {
      email: nextEmail,
      displayName: nextDisplay,
      phone: (profile['phone'] as string) || '',
      avatarUrl: nextAvatar,
      expectedVersion: (profile['version'] as number) || 0
    };
    try {
      const response = await httpClient.put('/me/profile', JSON.stringify(payload));
      if (response.code === 200) {
        return JSON.parse(response.data) as Record<string, Object>;
      }
    } catch (err) {
      Logger.warn('UserManager', `Profile claim sync failed: ${JSON.stringify(err)}`);
    }
    return profile;
  }

  private static buildCurrentUser(claims: OidcClaims, profile: Record<string, Object> | null): CurrentUser {
    const displayName = profile !== null ? ((profile['displayName'] as string) || '') : '';
    const email = profile !== null ? ((profile['email'] as string) || '') : '';
    const phone = profile !== null ? ((profile['phone'] as string) || '') : '';
    const avatar = profile !== null ? ((profile['avatarUrl'] as string) || '') : '';
    return {
      id: UserManager.numericId(claims.sub),
      username: claims.sub,
      email: email || claims.email,
      phone: phone,
      avatar: avatar || claims.avatar,
      nickname: displayName || claims.name || claims.username,
      gender: '未设置',
      birthday: '未设置',
      location: '未设置',
      memberLevel: 1,
      points: 0
    };
  }

  /** Called after OIDC callback exchanges tokens for the Keycloak session. */
  static async completeOidcLogin(): Promise<CurrentUser | null> {
    const claims = OidcAuth.getClaims();
    if (!claims.sub) return null;
    const profile = await UserManager.syncProfileFromClaims(claims, await UserManager.fetchProfile());
    let user = UserManager.buildCurrentUser(claims, profile);
    // Preserve locally edited optional fields across logins.
    const previous = await UserManager.getCurrentUser();
    if (previous && previous.username === user.username) {
      user.gender = previous.gender || user.gender;
      user.birthday = previous.birthday || user.birthday;
      user.location = previous.location || user.location;
    }
    await UserManager.saveCurrentUser(user);
    await UserManager.cacheUserInfo(user.username, UserManager.toIUser(user));
    return user;
  }

  private static toIUser(user: CurrentUser): IUser {
    return {
      username: user.username,
      password: '',
      email: user.email,
      phone: user.phone,
      avatar: user.avatar,
      nickname: user.nickname,
      gender: user.gender,
      birthday: user.birthday,
      location: user.location,
      bio: '',
      memberLevel: user.memberLevel,
      points: user.points
    };
  }

  static async register(user: IUser): Promise<boolean> {
    await UserManager.registerWithResult(user);
    return false;
  }

  static async registerWithResult(user: IUser): Promise<AuthResult> {
    const result = new AuthResult();
    result.errorType = 'oidc_required';
    result.message = '请使用统一账号注册';
    return result;
  }

  static async login(username: string, password: string): Promise<boolean> {
    return false;
  }

  static async loginWithResult(username: string, password: string): Promise<AuthResult> {
    const result = new AuthResult();
    result.errorType = 'oidc_required';
    result.message = '请使用统一账号登录';
    return result;
  }

  static async logout(): Promise<void> {
    try {
      if (SERVER_ENABLED) {
        await OidcAuth.clear();
        AuthApi.logout();
      }
      if (UserManager.dataPreferences) {
        await UserManager.dataPreferences.delete(UserManager.KEY_CURRENT_USER);
        await UserManager.dataPreferences.delete(UserManager.KEY_AUTH_TOKEN);
        await UserManager.dataPreferences.delete(UserManager.KEY_SERVER_USER_ID);
        await UserManager.dataPreferences.flush();
      }
      Logger.info('UserManager', 'User logged out successfully');
    } catch (err) {
      Logger.error('UserManager', `Failed to logout: ${JSON.stringify(err)}`);
    }
  }

  static async isLoggedIn(): Promise<boolean> {
    if (SERVER_ENABLED) {
      return OidcAuth.isAuthenticated();
    }
    return false;
  }

  static async getCurrentUser(): Promise<CurrentUser | null> {
    try {
      if (!UserManager.dataPreferences) return null;
      if (SERVER_ENABLED && !OidcAuth.isAuthenticated()) return null;
      const currentUserJson = await UserManager.dataPreferences.get(UserManager.KEY_CURRENT_USER, '') as string;
      if (currentUserJson === '') return null;
      return JSON.parse(currentUserJson) as CurrentUser;
    } catch (err) {
      Logger.error('UserManager', `Failed to get current user: ${JSON.stringify(err)}`);
      return null;
    }
  }

  static async updateUserProfile(updates: Partial<CurrentUser>): Promise<boolean> {
    try {
      const currentUser = await UserManager.getCurrentUser();
      if (!currentUser || !UserManager.dataPreferences) {
        Logger.error('UserManager', 'No user is currently logged in');
        return false;
      }
      const merged: CurrentUser = {
        id: currentUser.id,
        username: currentUser.username,
        email: updates.email !== undefined ? updates.email : currentUser.email,
        phone: updates.phone !== undefined ? updates.phone : currentUser.phone,
        avatar: updates.avatar !== undefined ? updates.avatar : currentUser.avatar,
        nickname: updates.nickname !== undefined ? updates.nickname : currentUser.nickname,
        gender: updates.gender !== undefined ? updates.gender : currentUser.gender,
        birthday: updates.birthday !== undefined ? updates.birthday : currentUser.birthday,
        location: updates.location !== undefined ? updates.location : currentUser.location,
        memberLevel: currentUser.memberLevel,
        points: currentUser.points
      };
      if (SERVER_ENABLED) {
        const existing = await UserManager.fetchProfile();
        const version = existing !== null ? ((existing['version'] as number) || 0) : 0;
        const payload: ProfileUpdatePayload = {
          email: merged.email || '',
          displayName: merged.nickname || '',
          phone: merged.phone || '',
          avatarUrl: merged.avatar || '',
          expectedVersion: version
        };
        const response = await httpClient.put('/me/profile', JSON.stringify(payload));
        if (response.code !== 200) {
          Logger.warn('UserManager', `Profile update failed with HTTP ${response.code}`);
          return false;
        }
        const saved = JSON.parse(response.data) as Record<string, Object>;
        merged.nickname = (saved['displayName'] as string) || merged.nickname;
        merged.email = (saved['email'] as string) || merged.email;
        merged.phone = (saved['phone'] as string) || merged.phone;
        merged.avatar = (saved['avatarUrl'] as string) || merged.avatar;
      }
      await UserManager.saveCurrentUser(merged);
      await UserManager.cacheUserInfo(merged.username, UserManager.toIUser(merged));
      return true;
    } catch (err) {
      Logger.error('UserManager', `Failed to update user profile: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /** Resolve profile data for the signed-in user or a known follow target. */
  static async getUserInfo(username: string): Promise<IUser | null> {
    try {
      const current = await UserManager.getCurrentUser();
      if (current && current.username === username) {
        return UserManager.toIUser(current);
      }
      if (SERVER_ENABLED) {
        try {
          const response = await AuthApi.getUserByUsername(username);
          if (response.code === 200 && response.data) {
            const serverUser = response.data;
            const userInfo: IUser = {
              username: username,
              password: '',
              nickname: serverUser.nickname || serverUser.username || username,
              avatar: serverUser.avatar || '',
              gender: '',
              birthday: '',
              email: serverUser.email || '',
              phone: serverUser.phone || '',
              location: '',
              bio: ''
            };
            await UserManager.cacheUserInfo(username, userInfo);
            return userInfo;
          }
        } catch (err) {
          Logger.warn('UserManager', `Failed to get user info from server for ${username}`);
        }
      }
      if (!UserManager.dataPreferences) return null;
      const usersStr = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users = JSON.parse(usersStr) as IUser[];
      return users.find(u => u.username === username) || null;
    } catch (err) {
      Logger.error('UserManager', `Failed to get user info: ${JSON.stringify(err)}`);
      return null;
    }
  }

  static async cacheUserInfo(username: string, userInfo: IUser): Promise<void> {
    try {
      if (!UserManager.dataPreferences) return;
      const usersStr = await UserManager.dataPreferences.get(UserManager.KEY_USERS, '[]') as string;
      const users = JSON.parse(usersStr) as IUser[];
      const existingIndex = users.findIndex(u => u.username === username);
      if (existingIndex >= 0) {
        users[existingIndex].nickname = userInfo.nickname;
        users[existingIndex].avatar = userInfo.avatar;
        users[existingIndex].gender = userInfo.gender;
        users[existingIndex].birthday = userInfo.birthday;
        users[existingIndex].email = userInfo.email;
        users[existingIndex].phone = userInfo.phone;
        users[existingIndex].location = userInfo.location;
        users[existingIndex].bio = userInfo.bio;
      } else {
        users.push(userInfo);
      }
      await UserManager.dataPreferences.put(UserManager.KEY_USERS, JSON.stringify(users));
      await UserManager.dataPreferences.flush();
    } catch (err) {
      Logger.error('UserManager', `Failed to cache user info: ${JSON.stringify(err)}`);
    }
  }

  /** Restore a saved Keycloak session on app start. */
  static async restoreServerSession(): Promise<boolean> {
    if (!SERVER_ENABLED || !UserManager.dataPreferences) return false;
    try {
      const fresh = await OidcAuth.ensureFresh();
      if (!fresh || !OidcAuth.isAuthenticated()) return false;
      const claims = OidcAuth.getClaims();
      if (!claims.sub) return false;
      httpClient.setToken(OidcAuth.getAccessToken());
      const profile = await UserManager.syncProfileFromClaims(claims, await UserManager.fetchProfile());
      const user = UserManager.buildCurrentUser(claims, profile);
      const previous = await UserManager.getCurrentUser();
      if (previous && previous.username === user.username) {
        user.gender = previous.gender || user.gender;
        user.birthday = previous.birthday || user.birthday;
        user.location = previous.location || user.location;
      }
      await UserManager.saveCurrentUser(user);
      Logger.info('UserManager', 'Server session restored successfully');
      return true;
    } catch (err) {
      Logger.error('UserManager', 'Failed to restore server session');
      return false;
    }
  }

  static async getServerUserId(): Promise<number | null> {
    if (!UserManager.dataPreferences) return null;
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
