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

import { UIAbility } from '@kit.AbilityKit';
import { window, ComponentContent } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import Logger from '../common/utils/Logger';
import { UserManager } from '../common/utils/UserManager';
import { CommentManager } from '../common/utils/CommentManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { FootprintManager } from '../common/utils/FootprintManager';
import { initializeCouponManager, setCurrentCouponUser } from '../common/utils/CouponManager';
import { MessageManager } from '../common/utils/MessageManager';
import { FollowManager } from '../common/utils/FollowManager';
import { CartManager } from '../common/utils/CartManager';
import { OrderManager } from '../common/utils/OrderManager';
import { CatalogManager } from '../common/utils/CatalogManager';
import { OidcAuth } from '../common/utils/OidcAuth';
import { httpClient } from '../common/network/HttpClient';
import router from '@ohos.router';
import { SERVER_ENABLED } from '../common/constants/ServerConfig';
import { ExperienceManager } from '../common/utils/ExperienceManager';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import { initialLaunchPage } from '../viewmodel/ExperienceSettings';
import { globalAiAssistantOverlay } from '../view/GlobalAiAssistant';

/**
 * 加载用户相关数据（登录成功后调用）
 */
export async function loadUserData(username: string): Promise<void> {
  Logger.info('EntryAbility', `Loading user data for: ${username}`);
  
  // 设置当前用户名到 AppStorage 供其他组件使用
  AppStorage.setOrCreate('currentUsername', username);
  
  // 设置优惠券当前用户
  setCurrentCouponUser(username);
  
  // 加载购物车数据
  await CartManager.loadUserCart(username);
  
  // 加载订单数据
  await OrderManager.loadUserOrders(username);
  
  // 加载用户收藏列表到内存缓存
  await FavoritesManager.loadUserFavorites(username);
  
  // 如果启用服务器，尝试从服务器同步数据
  if (SERVER_ENABLED) {
    Logger.info('EntryAbility', 'Syncing data from server...');
    try {
      // 同步 my-market 商品目录，再加载服务端购物车
      await CatalogManager.syncCatalog();
      await CartManager.loadFromServer();
      
      // 订单、收藏、关注、消息等会在各自页面打开时自动从服务器获取
      // 因为 Manager 中已经实现了 "服务器优先" 模式
      
      Logger.info('EntryAbility', 'Server data sync completed');
    } catch (err) {
      Logger.warn('EntryAbility', 'Failed to sync from server, using local data');
    }
  }
  
  Logger.info('EntryAbility', 'User data loaded successfully');
}

/**
 * 清除用户数据（登出时调用）
 */
export function clearUserData(): void {
  AppStorage.setOrCreate('currentUsername', '');
  CartManager.clearSession();
  OrderManager.clearSession();
  setCurrentCouponUser('');
  FavoritesManager.clearCache();
}

/**
 * Lift cycle management of Ability.
 */
export default class EntryAbility extends UIAbility {
  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    // Store context globally for pages to use
    globalThis.abilityContext = this.context;
    await ExperienceManager.init(this.context);
    await AccountModeManager.init(this.context);

    // Initialize UserManager, CommentManager, FavoritesManager, CouponManager, MessageManager, FootprintManager, and FollowManager
    await UserManager.init(this.context);
    let sessionExpiredHandling = false;
    httpClient.setUnauthorizedHandler(async (): Promise<void> => {
      if (sessionExpiredHandling) return;
      if (!OidcAuth.isAuthenticated()) return;
      sessionExpiredHandling = true;
      try {
        await OidcAuth.clear();
        await UserManager.logout();
        clearUserData();
        AppStorage.setOrCreate('sessionExpiredNotice', true);
        router.clear();
        router.replaceUrl({ url: 'pages/LoginPage' });
      } catch (err) {
        Logger.warn('EntryAbility', `Session expiry handling failed: ${JSON.stringify(err)}`);
      } finally {
        setTimeout(() => { sessionExpiredHandling = false; }, 2000);
      }
    });
    // 恢复服务器会话（从保存的 token）
    await UserManager.restoreServerSession();
    
    await CommentManager.init(this.context);
    await FavoritesManager.init(this.context);
    await FootprintManager.init(this.context);
    await initializeCouponManager(this.context);
    await MessageManager.init(this.context);
    await FollowManager.init(this.context);
    
    // 初始化购物车和订单 Manager
    await CartManager.init(this.context);
    await OrderManager.init(this.context);

    // Check if user is logged in
    const isLoggedIn = await UserManager.isLoggedIn();
    const initialPage = initialLaunchPage(ExperienceManager.snapshot(), isLoggedIn);
    
    // 如果已登录，加载用户数据
    if (isLoggedIn) {
      const currentUser = await UserManager.getCurrentUser();
      if (currentUser && currentUser.username) {
        await loadUserData(currentUser.username);
      }
    }

    // Main window is created, set main page for this ability
    windowStage.loadContent(initialPage, (err, data) => {
      if (err.code) {
        Logger.error('Failed to load the content. Cause: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      Logger.info('Succeeded in loading the content. Data: %{public}s', JSON.stringify(data) ?? '');

      try {
        let windowClass: window.Window = windowStage.getMainWindowSync();
        let isLayoutFullScreen = true;
        windowClass.setWindowLayoutFullScreen(isLayoutFullScreen).then(() => {
          Logger.info('EntryAbility', 'Succeeded in setting the window layout to full-screen mode.');
        }).catch((err: BusinessError) => {
          Logger.error('EntryAbility',
            `Failed to set the window layout to full-screen mode. Code is ${err.code}, message is ${err.message}`);
        });

        let type = window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR;
        let avoidArea = windowClass.getWindowAvoidArea(type);
        let bottomRectHeight = avoidArea.bottomRect.height;
        AppStorage.setOrCreate('bottomRectHeight', bottomRectHeight);

        type = window.AvoidAreaType.TYPE_SYSTEM;
        avoidArea = windowClass.getWindowAvoidArea(type);
        let topRectHeight = avoidArea.topRect.height;
        AppStorage.setOrCreate('topRectHeight', topRectHeight);

        // Initialize refresh flags
        AppStorage.setOrCreate('followCountRefresh', 0);
        AppStorage.setOrCreate('keyboardHeight', 0);

        windowClass.on('keyboardHeightChange', (height: number) => {
          AppStorage.setOrCreate('keyboardHeight', height);
        });

        // Mount the global AI customer service floating entry on the window overlay.
        try {
          const uiContext = windowClass.getUIContext();
          const aiOverlay = new ComponentContent(uiContext, globalAiAssistantOverlay);
          uiContext.getOverlayManager().addComponentContent(aiOverlay);
        } catch (overlayErr) {
          Logger.warn('EntryAbility', `AI overlay init failed: ${JSON.stringify(overlayErr)}`);
        }
      } catch (error) {
        // Cast error to BusinessError to access code and message
        const err = error as BusinessError;
        Logger.error('EntryAbility',
          `Failed to set the window layout to full-screen mode. Code is ${err.code}, message is ${err.message}`);
      }
    });
  }
}
