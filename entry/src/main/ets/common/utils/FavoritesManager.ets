/*
 * Favorites Manager - Manage user favorites
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { FavoriteApi } from '../network/ApiService';
import { AddFavoriteRequest } from '../network/ApiModels';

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
   * Get all favorites
   */
  private static async getAllFavorites(): Promise<IFavorite[]> {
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
    try {
      console.log('FavoritesManager: Adding favorite:', productId);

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
          const request = new AddFavoriteRequest(
            productIdNum,
            productName,
            imageUrl,
            parseFloat(price.replace('¥', '').replace(',', ''))
          );
          const response = await FavoriteApi.addFavorite(request);
          if (response.code !== 200 && response.code !== 201) {
            console.error('FavoritesManager: Server rejected add favorite');
            return false;
          }
        } catch (err) {
          console.error('FavoritesManager: Failed to add favorite on server', err);
          return false;
        }
      }

      // 服务器成功后，保存到本地缓存
      const favorites = await FavoritesManager.getAllFavorites();

      // Check if already favorited by this user
      const existing = favorites.find(f => f.productId === productId && f.username === username);
      if (existing) {
        console.log('FavoritesManager: Already favorited locally');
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

      favorites.push(favorite);

      await FavoritesManager.preferencesInstance.put(FavoritesManager.FAVORITES_KEY, JSON.stringify(favorites));
      await FavoritesManager.preferencesInstance.flush();

      // Notify listeners
      AppStorage.SetOrCreate('favoriteUpdateTrigger', Date.now());

      console.log('FavoritesManager: Favorite added successfully');
      return true;
    } catch (err) {
      console.error('FavoritesManager: Failed to add favorite:', err);
      return false;
    }
  }

  /**
   * Remove a favorite
   */
  static async removeFavorite(productId: string, username: string): Promise<boolean> {
    try {
      console.log('FavoritesManager: Removing favorite:', productId);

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
          const response = await FavoriteApi.removeFavorite(productIdNum);
          if (response.code !== 200 && response.code !== 204) {
            console.error('FavoritesManager: Server rejected remove favorite');
            return false;
          }
        } catch (err) {
          console.error('FavoritesManager: Failed to remove favorite on server', err);
          return false;
        }
      }

      // 服务器成功后，删除本地缓存
      const favorites = await FavoritesManager.getAllFavorites();
      const filteredFavorites = favorites.filter(f => !(f.productId === productId && f.username === username));

      await FavoritesManager.preferencesInstance.put(FavoritesManager.FAVORITES_KEY, JSON.stringify(filteredFavorites));
      await FavoritesManager.preferencesInstance.flush();

      // Notify listeners
      AppStorage.SetOrCreate('favoriteUpdateTrigger', Date.now());

      console.log('FavoritesManager: Favorite removed successfully');
      return true;
    } catch (err) {
      console.error('FavoritesManager: Failed to remove favorite:', err);
      return false;
    }
  }

  /**
   * Check if a product is favorited by user
   */
  static async isFavorited(productId: string, username: string): Promise<boolean> {
    try {
      const favorites = await FavoritesManager.getAllFavorites();
      return favorites.some(f => f.productId === productId && f.username === username);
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
          if (response.code === 200 && response.data && response.data.list.length > 0) {
            const serverFavorites: IFavorite[] = [];
            for (let i = 0; i < response.data.list.length; i++) {
              const item = response.data.list[i];
              const fav: IFavorite = {
                productId: String(item.productId),
                productName: item.productName,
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

