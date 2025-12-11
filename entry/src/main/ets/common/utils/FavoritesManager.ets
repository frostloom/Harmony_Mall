/*
 * Favorites Manager - Manage user favorites
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';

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

      const favorites = await FavoritesManager.getAllFavorites();

      // Check if already favorited by this user
      const existing = favorites.find(f => f.productId === productId && f.username === username);
      if (existing) {
        console.log('FavoritesManager: Already favorited');
        return false;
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

