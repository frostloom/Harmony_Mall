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
import User from '../viewmodel/User';
import promptAction from '@ohos.promptAction';

/**
 * Register page.
 */
@Entry
@Component
struct RegisterPage {
  @State username: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State email: string = '';
  @State phone: string = '';
  @State isLoading: boolean = false;
  @State existingUsers: string[] = [];
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  // 获取安全区域顶部高度
  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    // Load existing usernames for debugging
    this.existingUsers = await UserManager.getAllUsernames();
    console.log('Existing users:', this.existingUsers);
  }

  build() {
    Column() {
      // Navigation Bar with pastel macaron style
      Column() {
        Blank().height(this.getSafeTop() + 4) // safe padding for notch devices
        Row() {
          Text('←')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              router.back();
            })
            .margin({ left: 8 })

          Text($r('app.string.register_title'))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .margin({ left: 8 })

          Blank()
        }
        .width(Const.FULL_WIDTH)
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ bottom: 12 })
      }
      .width(Const.FULL_WIDTH)
      .linearGradient({
        angle: 135,
        colors: [
          ['#FFE5F1', 0],
          ['#FFF6E6', 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // Register Form - Scrollable Area
      Scroll() {
        Column() {
          // Username Input
          Column() {
            Text($r('app.string.username_label'))
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            TextInput({ placeholder: $r('app.string.username_placeholder') })
              .width(Const.FULL_WIDTH)
              .height(48)
              .fontSize(16)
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
            Text($r('app.string.password_label'))
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            TextInput({ placeholder: $r('app.string.password_placeholder') })
              .width(Const.FULL_WIDTH)
              .height(48)
              .fontSize(16)
              .type(InputType.Password)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.password = value;
              })

            Text('密码长度至少6位')
              .fontSize(12)
              .fontColor('#999999')
              .alignSelf(ItemAlign.Start)
              .margin({ top: 4 })
          }
          .margin({ bottom: 16 })
          .alignItems(HorizontalAlign.Start)

          // Confirm Password Input
          Column() {
            Text($r('app.string.confirm_password_label'))
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            TextInput({ placeholder: $r('app.string.confirm_password_placeholder') })
              .width(Const.FULL_WIDTH)
              .height(48)
              .fontSize(16)
              .type(InputType.Password)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.confirmPassword = value;
              })
          }
          .margin({ bottom: 16 })
          .alignItems(HorizontalAlign.Start)

          // Email Input (Optional)
          Column() {
            Text($r('app.string.email_label'))
              .fontSize(14)
              .fontColor('#666666')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            TextInput({ placeholder: $r('app.string.email_placeholder') })
              .width(Const.FULL_WIDTH)
              .height(48)
              .fontSize(16)
              .type(InputType.Email)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.email = value;
              })
          }
          .margin({ bottom: 16 })
          .alignItems(HorizontalAlign.Start)

          // Phone Input (Optional)
          Column() {
            Text($r('app.string.phone_label'))
              .fontSize(14)
              .fontColor('#666666')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            TextInput({ placeholder: $r('app.string.phone_placeholder') })
              .width(Const.FULL_WIDTH)
              .height(48)
              .fontSize(16)
              .type(InputType.PhoneNumber)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.phone = value;
              })
          }
          .margin({ bottom: 20 })
          .alignItems(HorizontalAlign.Start)
        }
        .width(Const.FULL_WIDTH)
        .padding({ left: 24, right: 24, top: 20, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring)

      // Register Button - Fixed at bottom
      Column() {
        // Debug info - show existing users
        if (this.existingUsers.length > 0) {
          Row() {
            Text(`已注册用户：${this.existingUsers.join(', ')}`)
              .fontSize(12)
              .fontColor('#FF6B6B')
              .layoutWeight(1)

            Text('清除')
              .fontSize(12)
              .fontColor('#FF6B6B')
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .border({ width: 1, color: '#FF6B6B', radius: 4 })
              .onClick(async () => {
                await this.clearAllUsers();
              })
          }
          .width('100%')
          .margin({ bottom: 8 })
        }

        Button(this.isLoading ? '注册中...' : $r('app.string.register_button'))
          .width('100%')
          .height(50)
          .fontSize(18)
          .fontColor(Color.White)
          .backgroundColor($r('app.color.focus_color'))
          .borderRadius(25)
          .enabled(!this.isLoading)
          .opacity(this.isLoading ? 0.6 : 1)
          .onClick(() => {
            this.handleRegister();
          })
      }
      .width(Const.FULL_WIDTH)
      .padding({ left: 24, right: 24, top: 16, bottom: 16 })
      .backgroundColor(Color.White)
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor($r('app.color.home_background_color'))
  }

  /**
   * Handle register action.
   */
  async handleRegister(): Promise<void> {
    console.log('Register button clicked');

    // Validate input
    if (this.username.trim() === '' || this.password.trim() === '') {
      console.log('Username or password is empty');
      promptAction.showToast({
        message: '用户名和密码不能为空',
        duration: 2000
      });
      return;
    }

    if (this.password !== this.confirmPassword) {
      console.log('Password mismatch');
      promptAction.showToast({
        message: '两次输入的密码不一致',
        duration: 2000
      });
      return;
    }

    if (this.password.length < 6) {
      console.log('Password too short');
      promptAction.showToast({
        message: '密码长度不能少于6位',
        duration: 2000
      });
      return;
    }

    // 验证邮箱格式（如果填写了）
    if (this.email.trim() !== '') {
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailRegex.test(this.email.trim())) {
        promptAction.showToast({
          message: '邮箱格式不正确，请输入有效的邮箱地址',
          duration: 2000
        });
        return;
      }
    }

    this.isLoading = true;
    console.log('Starting registration...');

    try {
      const user = new User({
        username: this.username,
        password: this.password,
        email: this.email.trim() || undefined,
        phone: this.phone.trim() || undefined
      });

      console.log('User object created:', this.username);
      const result = await UserManager.registerWithResult(user);
      console.log('Registration result:', result.success);

      if (result.success) {
        // Show success dialog
        promptAction.showDialog({
          title: '🎉 注册成功',
          message: `用户"${this.username}"注册成功！\n\n即将返回登录页面...`,
          buttons: [
            {
              text: '确定',
              color: $r('app.color.focus_color')
            }
          ]
        }).then(() => {
          // Navigate back to login page
          router.back();
        });
      } else {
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
    } catch (err) {
      console.error('Registration error:', JSON.stringify(err));
      promptAction.showToast({
        message: '❌ 注册失败，请重试',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * Clear all users (for debugging).
   */
  async clearAllUsers(): Promise<void> {
    promptAction.showDialog({
      title: '⚠️ 警告',
      message: '确定要清除所有用户数据吗？此操作不可恢复！',
      buttons: [
        {
          text: '取消',
          color: '#999999'
        },
        {
          text: '确定清除',
          color: '#FF6B6B'
        }
      ]
    }).then(async (data) => {
      if (data.index === 1) {
        await UserManager.clearAllData();
        this.existingUsers = [];
        promptAction.showToast({
          message: '✅ 已清除所有用户数据',
          duration: 2000
        });
      }
    });
  }
}

