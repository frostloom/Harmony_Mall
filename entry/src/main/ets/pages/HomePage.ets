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

import { CommonConstants as Const } from '../common/constants/CommonConstants';
import ClassifyComponent from '../view/ClassifyComponent';
import SearchComponent from '../view/SearchComponent';
import SwiperComponent from '../view/SwiperComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';
import { UserManager } from '../common/utils/UserManager';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';
import router from '@ohos.router';

/**
 * The home page consists of four components: search component,
 * classify component, swiper component, and waterfall flow component.
 * How to use: These four components are invoked where the control is used.
 */
@Component
export struct HomeView {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State searchKeyword: string = '';
  @State private emptyKeyword: string = '';
  @State titleIndex: number = 0;
  @State currentUsername: string = '';
  
  // Scroller for WaterFlow - allows scroll-to-top functionality
  private waterFlowScroller: Scroller = new Scroller();

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
    }
  }

  // Restore AI Dialog Controller
  dialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(),
    alignment: DialogAlignment.Center,
    customStyle: true,
    autoCancel: true
  });

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Image($r('app.media.ic_app_background'))
        .width(Const.FULL_WIDTH)
        .height($r('app.float.image_background_height'))
        .objectFit(ImageFit.Cover)
      Column() {
        // User info bar


        SearchComponent({ searchKeyword: $searchKeyword })
        ClassifyComponent({ titleIndex: $titleIndex })
        SwiperComponent()
        WaterFlowComponent({ 
          searchKeyword: $emptyKeyword, 
          titleIndex: $titleIndex,
          scroller: this.waterFlowScroller
        })
      }
      .padding({
        left: $r('app.float.home_margin_left'),
        right: $r('app.float.home_margin_right'),
        top: this.getUIContext().px2vp(this.topRectHeight)
      })

      // AI Floating Button
      AIFloatingButton({
        showSummarize: false,
        onChatAction: () => {
          this.dialogController.open();
        },
        onBackToTopAction: () => {
          this.waterFlowScroller.scrollTo({
            xOffset: 0,
            yOffset: 0,
            animation: { duration: 500, curve: Curve.FastOutSlowIn }
          });
        }
      })

    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.home_background_color'))
  }

  /**
   * Handle logout action.
   */

}

@Entry
@Component
struct HomePage {
  build() {
    Column() {
      HomeView()
    }
    .height('100%')
  }
}