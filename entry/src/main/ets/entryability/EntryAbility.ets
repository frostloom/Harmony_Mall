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
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import Logger from '../common/utils/Logger';
import { UserManager } from '../common/utils/UserManager';
import { CommentManager } from '../common/utils/CommentManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { FootprintManager } from '../common/utils/FootprintManager';
import { initializeCouponManager } from '../common/utils/CouponManager';
import { MessageManager } from '../common/utils/MessageManager';
import { FollowManager } from '../common/utils/FollowManager';

/**
 * Lift cycle management of Ability.
 */
export default class EntryAbility extends UIAbility {
  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    // Store context globally for pages to use
    globalThis.abilityContext = this.context;

    // Initialize UserManager, CommentManager, FavoritesManager, CouponManager, MessageManager, FootprintManager, and FollowManager
    await UserManager.init(this.context);
    await CommentManager.init(this.context);
    await FavoritesManager.init(this.context);
    await FootprintManager.init(this.context);
    await initializeCouponManager(this.context);
    await MessageManager.init(this.context);
    await FollowManager.init(this.context);

    // Check if user is logged in
    const isLoggedIn = await UserManager.isLoggedIn();
    const initialPage = isLoggedIn ? 'pages/MainPage' : 'pages/LoginPage';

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
      } catch (error) {
        // Cast error to BusinessError to access code and message
        const err = error as BusinessError;
        Logger.error('EntryAbility',
          `Failed to set the window layout to full-screen mode. Code is ${err.code}, message is ${err.message}`);
      }
    });
  }
}