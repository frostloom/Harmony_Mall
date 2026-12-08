import { Theme as T } from '../common/constants/Theme';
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

import router from '@ohos.router';
import { UserManager, AuthResult } from '../common/utils/UserManager';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import promptAction from '@ohos.promptAction';
import { common } from '@kit.AbilityKit';
import { loadUserData } from '../entryability/EntryAbility';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * Login page.
 */
@Entry
@Component
struct LoginPage {
  @StorageProp('careMode') careMode: boolean = false;
  @State username: string = '';
  @State password: string = '';
  @State isLoading: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  // 获取安全区域顶部高度
  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  build() {
    Scroll() {
    Column() {
      // Top gradient header
      Column() {
        Blank().height(this.getSafeTop())
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          [T.header, 0],
          [T.header, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // Logo and Title
      Column() {
        Image($r('app.media.orange_brand_mark'))
          .width(100)
          .height(100)
          .margin({ top: 40, bottom: 20 })
          .borderRadius(20)

        Text('鸿蒙商城')
          .fontSize(T.font(28, this.careMode))
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
          .margin({ bottom: 10 })

        Text('欢迎使用')
          .fontSize(T.font(16, this.careMode))
          .fontColor(T.muted)
      }

      // Login Form
      Column() {
        // Username Input
        Column() {
          TextInput({ placeholder: $r('app.string.username_placeholder') })
            .width(Const.FULL_WIDTH)
            .height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(Color.White)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => {
              this.username = value;
            })
        }
        .margin({ bottom: 16 })
        .alignItems(HorizontalAlign.Start)

        // Password Input
        Column() {
          TextInput({ placeholder: $r('app.string.password_placeholder') })
            .width(Const.FULL_WIDTH)
            .height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode))
            .type(InputType.Password)
            .backgroundColor(Color.White)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => {
              this.password = value;
            })
        }
        .margin({ bottom: 32 })
        .alignItems(HorizontalAlign.Start)

        // Login Button
        Button(this.isLoading ? '登录中...' : $r('app.string.login_button'))
          .width(Const.FULL_WIDTH)
          .height(this.careMode ? 58 : 50)
          .fontSize(T.font(18, this.careMode))
          .fontColor(Color.White)
          .backgroundColor($r('app.color.focus_color'))
          .borderRadius(25)
          .enabled(!this.isLoading)
          .opacity(this.isLoading ? 0.6 : 1)
          .onClick(() => {
            this.handleLogin();
          })

        // Register Link
        Row() {
          Text($r('app.string.no_account'))
            .fontSize(T.font(14, this.careMode))
            .fontColor(Color.Gray)
          Text($r('app.string.register_now'))
            .fontSize(T.font(14, this.careMode))
            .fontColor($r('app.color.focus_color'))
            .fontWeight(FontWeight.Medium)
            .margin({ left: 4 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/RegisterPage' });
            })
        }
        .margin({ top: 24 })
        .justifyContent(FlexAlign.Center)

        // Tips
        Column() {
          Text('提示：首次使用请先注册账号')
            .fontSize(T.font(12, this.careMode))
            .fontColor(T.muted)
            .margin({ top: 40 })
        }
      }
      .width(Const.FULL_WIDTH)
      .padding({ left: 32, right: 32 })
      .margin({ top: 40 })
    }
    .width(Const.FULL_WIDTH)
    .padding({ bottom: 32 })
    .backgroundColor(T.background)
    }.width('100%').height('100%').scrollBar(BarState.Off).backgroundColor(T.background)
  }

  /**
   * Handle login action.
   */
  handleLogin(): void {
    // Validate input
    if (this.username.trim() === '' || this.password.trim() === '') {
      promptAction.showToast({
        message: '用户名和密码不能为空',
        duration: 2000
      });
      return;
    }

    this.isLoading = true;

    UserManager.loginWithResult(this.username, this.password).then(async (result: AuthResult) => {
      if (result.success) {
        // 登录成功后加载用户数据
        await loadUserData(this.username);
        
        this.isLoading = false;
        
        // 简单的页面跳转
        router.replaceUrl({
          url: 'pages/MainPage'
        });
      } else {
        this.isLoading = false;
        // 根据错误类型显示不同提示
        let icon = '❌';
        if (result.errorType === 'server_offline') {
          icon = '📡';
        }
        promptAction.showToast({
          message: `${icon} ${result.message}`,
          duration: 3000
        });
      }
    }).catch((err: BusinessError) => {
      this.isLoading = false;
      promptAction.showToast({
        message: '❌ 登录失败，请重试',
        duration: 2000
      });
    });
  }
}

