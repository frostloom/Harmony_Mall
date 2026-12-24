/*
 * Favorites Manager - Manage user favorites
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { FavoriteApi } from '../network/ApiService';
import { AddFavoriteRequest } from '../network/ApiModels';
import { getCatalogueProduct } from './ProductResources';

export interface IFavorite {
  productId: string;
  productName: string;
  price: string;
  imageUrl: string;
  username: string;
  timestamp: number;
}

export class FavoritesManager {
  private static preferencesInstance: preferences.Preferences | null = null;
  private static readonly FAVORITES_KEY = 'favorites';
  
  // 内存缓存：存储当前用户的收藏商品ID集合
  private static favoriteProductIds: Set<string> = new Set();
  private static cacheLoaded: boolean = false;
  private static currentCacheUser: string = '';
  private static saving: boolean = false;
  private static cacheRevision: number = 0;
  private static pendingSnapshot: IFavorite[] | null = null;

  private static canonicalId(id: string): string { return getCatalogueProduct(id)?.id || id; }
  private static notify(): void {
    AppStorage.setOrCreate('favoriteUpdateTrigger', (AppStorage.get<number>('favoriteUpdateTrigger') || 0) + 1);
  }

  private static async save(next: IFavorite[], previous: IFavorite[]): Promise<boolean> {
    if (!FavoritesManager.preferencesInstance) return false;
    FavoritesManager.pendingSnapshot = previous;
    try {
      await FavoritesManager.preferencesInstance.put(FavoritesManager.FAVORITES_KEY, JSON.stringify(next));
      await FavoritesManager.preferencesInstance.flush();
      return true;
    } catch (_) {
      try { await FavoritesManager.preferencesInstance.put(FavoritesManager.FAVORITES_KEY, JSON.stringify(previous)); } catch (_) {}
      return false;
    } finally { FavoritesManager.pendingSnapshot = null; }
  }

  /**
   * Initialize preferences
   */
  static async init(context: Context): Promise<void> {
    try {
      FavoritesManager.preferencesInstance = await preferences.getPreferences(context, 'favorites_db');
      console.log('FavoritesManager: Preferences initialized');
    } catch (err) {
      console.error('FavoritesManager: Failed to initialize preferences:', err);
    }
  }

  /**
   * 加载用户收藏到内存缓存（登录后调用一次）
   */
  static async loadUserFavorites(username: string): Promise<void> {
    const revision = ++FavoritesManager.cacheRevision;
    try {
      console.log('FavoritesManager: Loading favorites for user:', username);
      FavoritesManager.favoriteProductIds.clear();
      FavoritesManager.currentCacheUser = username;
      
      // 服务器模式下从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FavoriteApi.getFavorites(1, 200);
          if (revision !== FavoritesManager.cacheRevision) return;
          if (response.code === 200 && response.data && response.data.list) {
            for (const item of response.data.list) {
              // 转换为标准 productId 格式
              const productId = `product_${String(item.productId).padStart(3, '0')}`;
              if (FavoritesManager.currentCacheUser === username) FavoritesManager.favoriteProductIds.add(productId);
            }
            FavoritesManager.cacheLoaded = true;
            FavoritesManager.notify();
            console.log('FavoritesManager: Loaded', FavoritesManager.favoriteProductIds.size, 'favorites from server');
            return;
          }
        } catch (err) {
          console.warn('FavoritesManager: Failed to load from server, fallback to local');
        }
      }
      
      // 如果服务器没有数据或失败，从本地加载
      if (FavoritesManager.favoriteProductIds.size === 0) {
        const favorites = await FavoritesManager.getAllFavorites();
        if (revision !== FavoritesManager.cacheRevision) return;
        for (const fav of favorites) {
          if (fav.username === username) {
            FavoritesManager.favoriteProductIds.add(FavoritesManager.canonicalId(fav.productId));
          }
        }
        console.log('FavoritesManager: Loaded', FavoritesManager.favoriteProductIds.size, 'favorites from local');
      }
      
      FavoritesManager.cacheLoaded = true;
      // 通知所有监听者更新
      FavoritesManager.notify();
    } catch (err) {
      console.error('FavoritesManager: Failed to load user favorites:', err);
    }
  }

  /**
   * 清除缓存（登出时调用）
   */
  static clearCache(): void {
    FavoritesManager.cacheRevision += 1;
    FavoritesManager.favoriteProductIds.clear();
    FavoritesManager.cacheLoaded = false;
    FavoritesManager.currentCacheUser = '';
    FavoritesManager.notify();
  }

  /**
   * Get all favorites
   */
  private static async getAllFavorites(): Promise<IFavorite[]> {
    if (FavoritesManager.pendingSnapshot) return FavoritesManager.pendingSnapshot.slice();
    try {
      if (!FavoritesManager.preferencesInstance) {
        console.error('FavoritesManager: Preferences not initialized');
        return [];
      }

      const favoritesJson = await FavoritesManager.preferencesInstance.get(FavoritesManager.FAVORITES_KEY, '[]') as string;
      return JSON.parse(favoritesJson);
    } catch (err) {
      console.error('FavoritesManager: Failed to get all favorites:', err);
      return [];
    }
  }

  /**
   * Add a favorite
   */
  static async addFavorite(productId: string, productName: string, price: string, imageUrl: string, username: string): Promise<boolean> {
    if (FavoritesManager.saving || !username || !productId) return false;
    FavoritesManager.saving = true;
    productId = FavoritesManager.canonicalId(productId);
    try {
      console.info('FavoritesManager: Adding favorite:', productId, 'SERVER_ENABLED:', SERVER_ENABLED);

      if (!FavoritesManager.preferencesInstance) {
        console.error('FavoritesManager: Preferences not initialized');
        return false;
      }

      // 强制服务器模式：必须服务器确认后才保存本地
      if (SERVER_ENABLED) {
        try {
          // 从 productId 中提取数字（如 "product_003" -> 3）
          let productIdNum = 0;
          const numMatch = productId.match(/\d+/);
          if (numMatch) {
            productIdNum = parseInt(numMatch[0]);
          }
          console.info('FavoritesManager: Sending to server, productIdNum:', productIdNum, 'productName:', productName, 'price:', price);
          const request = new AddFavoriteRequest(
            productIdNum,
            productName,
            imageUrl,
            parseFloat(price.replace('¥', '').replace(',', ''))
          );
          console.info('FavoritesManager: Request JSON:', request.toJson());
          const response = await FavoriteApi.addFavorite(request);
          console.info('FavoritesManager: Server response code:', response.code, 'message:', response.message);
          // 200/201 表示成功，400 可能是"商品已收藏"，也算成功
          if (response.code !== 200 && response.code !== 201 && response.code !== 400) {
            console.error('FavoritesManager: Server rejected add favorite, code:', response.code);
            return false;
          }
          // 400 "商品已收藏" 也视为成功
          if (response.code === 400) {
            console.info('FavoritesManager: Already favorited on server');
          }
        } catch (err) {
          console.error('FavoritesManager: Failed to add favorite on server', JSON.stringify(err));
          return false;
        }
      }

      // 服务器成功后，保存到本地缓存
      const favorites = await FavoritesManager.getAllFavorites();

      // Check if already favorited by this user
      const existing = favorites.find(f => FavoritesManager.canonicalId(f.productId) === productId && f.username === username);
      if (existing) {
        console.log('FavoritesManager: Already favorited locally');
        // 更新内存缓存
        if (FavoritesManager.currentCacheUser === username) FavoritesManager.favoriteProductIds.add(productId);
        return true; // 服务器已成功，本地已存在也算成功
      }

      const favorite: IFavorite = {
        productId,
        productName,
        price,
        imageUrl,
        username,
        timestamp: Date.now()
      };

      if (!await FavoritesManager.save([...favorites, favorite], favorites)) return false;

      // 更新内存缓存
      if (FavoritesManager.currentCacheUser === username) FavoritesManager.favoriteProductIds.add(productId);
      
      // Notify listeners
      FavoritesManager.notify();

      console.log('FavoritesManager: Favorite added successfully');
      return true;
    } catch (err) {
      console.error('FavoritesManager: Failed to add favorite:', err);
      return false;
    } finally { FavoritesManager.saving = false; }
  }

  /**
   * Remove a favorite
   */
  static async removeFavorite(productId: string, username: string): Promise<boolean> {
    if (FavoritesManager.saving || !username || !productId) return false;
    FavoritesManager.saving = true;
    productId = FavoritesManager.canonicalId(productId);
    try {
      console.info('FavoritesManager: Removing favorite:', productId, 'SERVER_ENABLED:', SERVER_ENABLED);

      if (!FavoritesManager.preferencesInstance) {
        console.error('FavoritesManager: Preferences not initialized');
        return false;
      }

      // 强制服务器模式：必须服务器确认后才删除本地
      if (SERVER_ENABLED) {
        try {
          // 从 productId 中提取数字（如 "product_003" -> 3）
          let productIdNum = 0;
          const numMatch = productId.match(/\d+/);
          if (numMatch) {
            productIdNum = parseInt(numMatch[0]);
          }
          console.info('FavoritesManager: Sending remove to server, productIdNum:', productIdNum);
          const response = await FavoriteApi.removeFavorite(productIdNum);
          console.info('FavoritesManager: Server remove response code:', response.code, 'message:', response.message);
          // 200 成功，204 无内容，404 不存在（可能已删除）也算成功
          if (response.code !== 200 && response.code !== 204 && response.code !== 404) {
            console.error('FavoritesManager: Server rejected remove favorite, code:', response.code);
            return false;
          }
        } catch (err) {
          console.error('FavoritesManager: Failed to remove favorite on server', JSON.stringify(err));
          return false;
        }
      }

      // 服务器成功后，删除本地缓存
      const favorites = await FavoritesManager.getAllFavorites();
      const filteredFavorites = favorites.filter(f => !(FavoritesManager.canonicalId(f.productId) === productId && f.username === username));

      if (!await FavoritesManager.save(filteredFavorites, favorites)) return false;

      // 更新内存缓存
      if (FavoritesManager.currentCacheUser === username) FavoritesManager.favoriteProductIds.delete(productId);
      
      // Notify listeners
      FavoritesManager.notify();

      console.log('FavoritesManager: Favorite removed successfully');
      return true;
    } catch (err) {
      console.error('FavoritesManager: Failed to remove favorite:', err);
      return false;
    } finally { FavoritesManager.saving = false; }
  }

  /**
   * Check if a product is favorited by user (使用内存缓存，同步方法)
   */
  static isFavoritedSync(productId: string): boolean {
    return FavoritesManager.favoriteProductIds.has(FavoritesManager.canonicalId(productId));
  }

  /**
   * Check if a product is favorited by user
   */
  static async isFavorited(productId: string, username: string): Promise<boolean> {
    try {
      // 优先使用内存缓存（如果已加载且是同一用户）
      if (FavoritesManager.cacheLoaded && FavoritesManager.currentCacheUser === username) {
        return FavoritesManager.favoriteProductIds.has(FavoritesManager.canonicalId(productId));
      }
      
      // 缓存未加载，先加载
      if (!FavoritesManager.cacheLoaded || FavoritesManager.currentCacheUser !== username) {
        await FavoritesManager.loadUserFavorites(username);
        return FavoritesManager.favoriteProductIds.has(FavoritesManager.canonicalId(productId));
      }
      
      // 本地模式或服务器失败时，检查本地缓存
      const favorites = await FavoritesManager.getAllFavorites();
      return favorites.some(f => FavoritesManager.canonicalId(f.productId) === productId && f.username === username);
    } catch (err) {
      console.error('FavoritesManager: Failed to check favorite status:', err);
      return false;
    }
  }

  /**
   * Get favorites by username
   */
  static async getFavoritesByUsername(username: string): Promise<IFavorite[]> {
    try {
      // 优先从服务器获取
      if (SERVER_ENABLED) {
        try {
          const response = await FavoriteApi.getFavorites(1, 100);
          if (response.code === 200 && response.data && response.data.list) {
            const serverFavorites: IFavorite[] = [];
            for (let i = 0; i < response.data.list.length; i++) {
              const item = response.data.list[i];
              // 转换为标准 productId 格式
              const productIdStr = `product_${String(item.productId).padStart(3, '0')}`;
              const fav: IFavorite = {
                productId: productIdStr,
                productName: item.productName,
                // productPrice 是从 price 字段映射过来的
                price: '¥' + item.productPrice,
                imageUrl: item.productImage,
                username: username,
                timestamp: new Date(item.createdAt).getTime()
              };
              serverFavorites.push(fav);
            }
            return serverFavorites;
          }
        } catch (err) {
          console.warn('FavoritesManager: Failed to get from server, fallback to local');
        }
      }
      
      const favorites = await FavoritesManager.getAllFavorites();
      const userFavorites = favorites.filter(f => f.username === username);
      // Sort by timestamp descending (newest first)
      userFavorites.sort((a, b) => b.timestamp - a.timestamp);
      return userFavorites;
    } catch (err) {
      console.error('FavoritesManager: Failed to get favorites by username:', err);
      return [];
    }
  }
}

