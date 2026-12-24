/*
 * Footprint Manager - Manage user browsing history
 */

import preferences from '@ohos.data.preferences';
import { Context } from '@ohos.abilityAccessCtrl';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { httpClient } from '../network/HttpClient';
import { getCatalogueProduct } from './ProductResources';
import { parseProductNumericId } from './CatalogManager';

export interface IFootprint {
  productId: string;
  productName: string;
  price: string;
  imageUrl: string;
  username: string;
  timestamp: number;
}

export class FootprintManager {
  private static preferencesInstance: preferences.Preferences | null = null;
  private static readonly FOOTPRINT_KEY = 'footprints';

  /**
   * Initialize preferences
   */
  static async init(context: Context): Promise<void> {
    try {
      FootprintManager.preferencesInstance = await preferences.getPreferences(context, 'footprint_db');
      console.log('FootprintManager: Preferences initialized');
    } catch (err) {
      console.error('FootprintManager: Failed to initialize preferences:', err);
    }
  }

  /**
   * Get all footprints
   */
  private static async getAllFootprints(): Promise<IFootprint[]> {
    try {
      if (!FootprintManager.preferencesInstance) {
        console.error('FootprintManager: Preferences not initialized');
        return [];
      }

      const footprintsJson = await FootprintManager.preferencesInstance.get(FootprintManager.FOOTPRINT_KEY, '[]') as string;
      return JSON.parse(footprintsJson);
    } catch (err) {
      console.error('FootprintManager: Failed to get all footprints:', err);
      return [];
    }
  }

  /**
   * Save all footprints
   */
  private static async saveAllFootprints(footprints: IFootprint[]): Promise<void> {
    try {
      if (!FootprintManager.preferencesInstance) {
        console.error('FootprintManager: Preferences not initialized');
        return;
      }

      await FootprintManager.preferencesInstance.put(FootprintManager.FOOTPRINT_KEY, JSON.stringify(footprints));
      await FootprintManager.preferencesInstance.flush();
    } catch (err) {
      console.error('FootprintManager: Failed to save footprints:', err);
    }
  }

  /**
   * Add or update a footprint
   */
  static async addFootprint(productId: string, productName: string, price: string, imageUrl: string, username: string): Promise<boolean> {
    try {
      console.log('FootprintManager: Adding footprint:', productId);
      if (SERVER_ENABLED) {
        const numeric = parseProductNumericId(productId);
        if (numeric > 0) {
          try {
            const response = await httpClient.post('/me/footprints/' + numeric.toString(), '{}');
            if (response.code < 200 || response.code >= 300) {
              console.warn('FootprintManager: Server rejected footprint, HTTP ' + response.code);
              return false;
            }
          } catch (err) {
            console.warn('FootprintManager: Failed to record footprint on server', err);
            return false;
          }
        }
      }

      if (!FootprintManager.preferencesInstance) {
        console.error('FootprintManager: Preferences not initialized');
        return false;
      }

      const footprints = await FootprintManager.getAllFootprints();
      const now = Date.now();

      // Check if already exists for this user
      const existingIndex = footprints.findIndex(f => f.productId === productId && f.username === username);

      if (existingIndex >= 0) {
        // Update timestamp
        footprints[existingIndex].timestamp = now;
        footprints[existingIndex].productName = productName;
        footprints[existingIndex].price = price;
        footprints[existingIndex].imageUrl = imageUrl;
        console.log('FootprintManager: Updated existing footprint');
      } else {
        // Add new footprint
        const footprint: IFootprint = {
          productId,
          productName,
          price,
          imageUrl,
          username,
          timestamp: now
        };
        footprints.push(footprint);
        console.log('FootprintManager: Added new footprint');
      }

      await FootprintManager.saveAllFootprints(footprints);

      // Notify listeners
      AppStorage.SetOrCreate('footprintUpdateTrigger', Date.now());

      return true;
    } catch (err) {
      console.error('FootprintManager: Failed to add footprint:', err);
      return false;
    }
  }

  /**
   * Remove a footprint
   */
  static async removeFootprint(productId: string, username: string): Promise<boolean> {
    try {
      console.log('FootprintManager: Removing footprint:', productId);
      if (SERVER_ENABLED) {
        const numeric = parseProductNumericId(productId);
        if (numeric > 0) {
          try {
            const response = await httpClient.delete('/me/footprints/' + numeric.toString());
            if (response.code < 200 || response.code >= 300) return false;
          } catch (err) {
            return false;
          }
        }
      }

      if (!FootprintManager.preferencesInstance) {
        console.error('FootprintManager: Preferences not initialized');
        return false;
      }

      const footprints = await FootprintManager.getAllFootprints();
      const filteredFootprints = footprints.filter(f => !(f.productId === productId && f.username === username));

      await FootprintManager.preferencesInstance.put(FootprintManager.FOOTPRINT_KEY, JSON.stringify(filteredFootprints));
      await FootprintManager.preferencesInstance.flush();

      // Notify listeners
      AppStorage.SetOrCreate('footprintUpdateTrigger', Date.now());

      console.log('FootprintManager: Footprint removed successfully');
      return true;
    } catch (err) {
      console.error('FootprintManager: Failed to remove footprint:', err);
      return false;
    }
  }

  /**
   * Clear all footprints for a user
   */
  static async clearFootprints(username: string): Promise<boolean> {
    try {
      console.log('FootprintManager: Clearing all footprints for user:', username);
      if (SERVER_ENABLED) {
        try {
          const response = await httpClient.delete('/me/footprints');
          if (response.code < 200 || response.code >= 300) return false;
        } catch (err) {
          return false;
        }
      }

      if (!FootprintManager.preferencesInstance) {
        console.error('FootprintManager: Preferences not initialized');
        return false;
      }

      const footprints = await FootprintManager.getAllFootprints();
      const filteredFootprints = footprints.filter(f => f.username !== username);

      await FootprintManager.preferencesInstance.put(FootprintManager.FOOTPRINT_KEY, JSON.stringify(filteredFootprints));
      await FootprintManager.preferencesInstance.flush();

      // Notify listeners
      AppStorage.SetOrCreate('footprintUpdateTrigger', Date.now());

      console.log('FootprintManager: All footprints cleared successfully');
      return true;
    } catch (err) {
      console.error('FootprintManager: Failed to clear footprints:', err);
      return false;
    }
  }

  /**
   * Get footprints by username
   */
  static async getFootprintsByUsername(username: string): Promise<IFootprint[]> {
    try {
      if (SERVER_ENABLED) {
        try {
          const response = await httpClient.get('/me/footprints?limit=100');
          if (response.code === 200) {
            const rows = JSON.parse(response.data) as Object[];
            const serverFootprints: IFootprint[] = [];
            for (let i = 0; i < rows.length; i++) {
              const row = rows[i] as Record<string, Object>;
              const numeric = (row['productId'] as number) || 0;
              if (numeric <= 0) continue;
              const productId = 'product_' + numeric.toString();
              const product = getCatalogueProduct(productId);
              const viewedAt = (row['viewedAt'] as string) || '';
              serverFootprints.push({
                productId: productId,
                productName: product?.name || ('商品 ' + numeric.toString()),
                price: product?.price || '',
                imageUrl: productId,
                username: username,
                timestamp: viewedAt ? new Date(viewedAt).getTime() : Date.now() - i
              });
            }
            return serverFootprints;
          }
        } catch (err) {
          console.warn('FootprintManager: Failed to load footprints from server, fallback to local');
        }
      }
      const footprints = await FootprintManager.getAllFootprints();
      const userFootprints = footprints.filter(f => f.username === username);
      // Sort by timestamp descending (newest first)
      userFootprints.sort((a, b) => b.timestamp - a.timestamp);
      return userFootprints;
    } catch (err) {
      console.error('FootprintManager: Failed to get footprints by username:', err);
      return [];
    }
  }

  /**
   * Get footprint count by username
   */
  static async getFootprintCount(username: string): Promise<number> {
    try {
      if (SERVER_ENABLED) {
        const list = await FootprintManager.getFootprintsByUsername(username);
        return list.length;
      }
      const footprints = await FootprintManager.getAllFootprints();
      return footprints.filter(f => f.username === username).length;
    } catch (err) {
      console.error('FootprintManager: Failed to get footprint count:', err);
      return 0;
    }
  }
}
