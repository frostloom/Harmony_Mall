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
import { UserManager } from '../common/utils/UserManager';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';
import router from '@ohos.router';

/**
 * The home page consists of four components: search component,
 * classify component, swiper component, and waterfall flow component.
 * How to use: These four components are invoked where the control is used.
 */
@Entry
@Component
struct HomePage {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State searchKeyword: string = '';
  @State titleIndex: number = 0;
  @State currentUsername: string = '';

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Image($r('app.media.ic_app_background'))
        .width(Const.FULL_WIDTH)
        .height($r('app.float.image_background_height'))
        .objectFit(ImageFit.Cover)
      Column() {
        // User info bar
        Row() {
          Text($r('app.string.welcome_text'))
            .fontSize(14)
            .fontColor(Color.White)
          Text(this.currentUsername)
            .fontSize(14)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
          Blank()
          Button('个人中心')
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#FF9500')
            .height(32)
            .padding({ left: 12, right: 12 })
            .margin({ right: 8 })
            .onClick(() => {
              router.pushUrl({
                url: 'pages/ProfilePage'
              });
            })
          Button($r('app.string.logout_button'))
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .height(32)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.handleLogout();
            })
        }
        .width(Const.FULL_WIDTH)
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })

        SearchComponent({ searchKeyword: $searchKeyword })
        ClassifyComponent({ titleIndex: $titleIndex })
        SwiperComponent()
        WaterFlowComponent({ searchKeyword: $searchKeyword, titleIndex: $titleIndex })
      }
      .padding({
        left: $r('app.float.home_margin_left'),
        right: $r('app.float.home_margin_right'),
        top: this.getUIContext().px2vp(this.topRectHeight)
      })
    }
    .backgroundColor($r('app.color.home_background_color'))
  }

  /**
   * Handle logout action.
   */
  handleLogout(): void {
    promptAction.showDialog({
      title: '提示',
      message: '确定要退出登录吗？',
      buttons: [
        {
          text: '取消',
          color: '#999999'
        },
        {
          text: '确定',
          color: $r('app.color.focus_color')
        }
      ]
    }).then((data) => {
      console.log('Dialog result index:', data.index);
      if (data.index === 1) {
        // User confirmed logout (clicked second button)
        console.log('User confirmed logout');
        this.performLogout();
      } else {
        // User cancelled
        console.log('User cancelled logout');
      }
    }).catch((err: BusinessError) => {
      // User dismissed dialog (clicked outside or pressed back)
      console.log('Dialog dismissed:', err.message);
    });
  }

  /**
   * Perform logout operation.
   */
  performLogout(): void {
    UserManager.logout().then(() => {
      // 简单的页面跳转
      router.replaceUrl({
        url: 'pages/LoginPage'
      });
    }).catch((err: BusinessError) => {
      console.error('Logout failed:', err.code, err.message);
    });
  }
}