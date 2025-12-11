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
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * Profile page - User center.
 */
@Component
export struct ProfileView {
  @State currentUsername: string = '';
  @State userAvatar: string = '';
  @State email: string = '';
  @State phone: string = '';
  @State showUsernameDialog: boolean = false;
  @State newUsername: string = '';
  @State showEmailDialog: boolean = false;
  @State newEmail: string = '';
  @State showPhoneDialog: boolean = false;
  @State newPhone: string = '';
  @State showAvatarDialog: boolean = false;

  async aboutToAppear(): Promise<void> {
    await this.loadUserData();
  }

  async loadUserData(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      this.email = user.email || '未设置';
      this.phone = user.phone || '未设置';
      this.userAvatar = user.avatar || '';
      console.log('ProfilePage: User data loaded:', user.username, user.email, user.phone);
    }
  }

  build() {
    Column() {
      // Navigation Bar
      Row() {
        Text('个人中心')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .margin({ left: 8 })
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .backgroundColor($r('app.color.focus_color'))
      .alignItems(VerticalAlign.Center)
      .padding({ left: 16 })

      Scroll() {
        Column() {
          // User Avatar Section
          Column() {
            if (this.userAvatar) {
              Image(this.userAvatar)
                .width(80)
                .height(80)
                .borderRadius(40)
                .objectFit(ImageFit.Cover)
            } else {
              Image($r('app.media.icon'))
                .width(80)
                .height(80)
                .borderRadius(40)
            }

            Text(this.currentUsername)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 12 })

            Button('更换头像')
              .fontSize(14)
              .height(32)
              .backgroundColor($r('app.color.focus_color'))
              .margin({ top: 12 })
              .onClick(() => {
                this.handleChangeAvatar();
              })
          }
          .width(Const.FULL_WIDTH)
          .padding(24)
          .backgroundColor(Color.White)
          .margin({ bottom: 12 })

          // Profile Info Section
          Column() {
            this.ProfileItem('用户名', this.currentUsername, () => {
              this.handleChangeUsername();
            })

            this.ProfileItem('邮箱', this.email, () => {
              this.handleChangeEmail();
            })

            this.ProfileItem('手机号', this.phone, () => {
              this.handleChangePhone();
            })
          }
          .width(Const.FULL_WIDTH)
          .backgroundColor(Color.White)
          .margin({ bottom: 12 })

          // Records Section
          Column() {
            this.RecordItem('浏览记录', () => {
              this.handleViewHistory();
            })

            this.RecordItem('收藏记录', () => {
              this.handleViewFavorites();
            })
          }
          .width(Const.FULL_WIDTH)
          .backgroundColor(Color.White)
          .margin({ bottom: 12 })

          // Logout Button
          Button('退出登录')
            .width('90%')
            .height(44)
            .margin({ top: 32, bottom: 24 })
            .alignSelf(ItemAlign.Center)
            .backgroundColor('#FF3B30')
            .fontColor(Color.White)
            .fontSize(16)
            .onClick(() => {
              this.handleLogout();
            })
        }
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)

      // Custom Dialogs
      if (this.showUsernameDialog) {
        this.UsernameDialog()
      }
      if (this.showEmailDialog) {
        this.EmailDialog()
      }
      if (this.showPhoneDialog) {
        this.PhoneDialog()
      }
      if (this.showAvatarDialog) {
        this.AvatarDialog()
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F1F3F5')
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
      if (data.index === 1) {
        this.performLogout();
      }
    });
  }

  /**
   * Perform logout operation.
   */
  performLogout(): void {
    UserManager.logout().then(() => {
      router.replaceUrl({
        url: 'pages/LoginPage'
      });
    }).catch((err: BusinessError) => {
      console.error('Logout failed:', err.code, err.message);
    });
  }

  @Builder
  UsernameDialog() {
    Column() {
      Column() {
        Text('修改用户名')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入新用户名', text: this.newUsername })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newUsername = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showUsernameDialog = false;
              this.newUsername = '';
            })

          Button('确定')
            .fontSize(16)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              this.confirmChangeUsername();
            })
        }
        .width('100%')
      }
      .width('80%')
      .padding(24)
      .backgroundColor(Color.White)
      .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showUsernameDialog = false;
      this.newUsername = '';
    })
  }

  @Builder
  ProfileItem(label: string, value: string, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor('#333333')
      Blank()
      Text(value)
        .fontSize(16)
        .fontColor('#666666')
      Image($r('app.media.ic_more'))
        .width(16)
        .height(16)
        .margin({ left: 8 })
        .rotate({ angle: 180 })
    }
    .width(Const.FULL_WIDTH)
    .padding(16)
    .onClick(onClick)
    .border({ width: { bottom: 1 }, color: '#F0F0F0' })
  }

  @Builder
  RecordItem(label: string, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontColor('#333333')
      Blank()
      Image($r('app.media.ic_more'))
        .width(16)
        .height(16)
        .rotate({ angle: 180 })
    }
    .width(Const.FULL_WIDTH)
    .padding(16)
    .onClick(onClick)
    .border({ width: { bottom: 1 }, color: '#F0F0F0' })
  }

  handleChangeAvatar(): void {
    this.showAvatarDialog = true;
  }

  handleChangeUsername(): void {
    this.newUsername = this.currentUsername;
    this.showUsernameDialog = true;
  }

  async confirmChangeUsername(): Promise<void> {
    if (!this.newUsername.trim()) {
      console.log('Username cannot be empty');
      this.showUsernameDialog = false;
      return;
    }

    if (this.newUsername === this.currentUsername) {
      console.log('New username is same as current');
      this.showUsernameDialog = false;
      return;
    }

    const success = await UserManager.updateUserProfile({ username: this.newUsername });

    if (success) {
      this.showUsernameDialog = false;
      await this.loadUserData();
      console.log('Username updated successfully');
    } else {
      console.log('Failed to update username');
    }
  }

  handleChangeEmail(): void {
    this.newEmail = this.email === '未设置' ? '' : this.email;
    this.showEmailDialog = true;
  }

  async confirmChangeEmail(): Promise<void> {
    const emailValue = this.newEmail.trim() === '' ? undefined : this.newEmail.trim();
    const success = await UserManager.updateUserProfile({ email: emailValue });

    if (success) {
      this.showEmailDialog = false;
      await this.loadUserData();
      console.log('Email updated successfully');
    }
  }

  handleChangePhone(): void {
    this.newPhone = this.phone === '未设置' ? '' : this.phone;
    this.showPhoneDialog = true;
  }

  async confirmChangePhone(): Promise<void> {
    const phoneValue = this.newPhone.trim() === '' ? undefined : this.newPhone.trim();
    const success = await UserManager.updateUserProfile({ phone: phoneValue });

    if (success) {
      this.showPhoneDialog = false;
      await this.loadUserData();
      console.log('Phone updated successfully');
    }
  }

  handleViewHistory(): void {
    console.log('View history - feature under development');
  }

  handleViewFavorites(): void {
    router.pushUrl({
      url: 'pages/FavoritesPage'
    });
  }

  @Builder
  EmailDialog() {
    Column() {
      Column() {
        Text('修改邮箱')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入邮箱', text: this.newEmail })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newEmail = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showEmailDialog = false;
              this.newEmail = '';
            })

          Button('确定')
            .fontSize(16)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              this.confirmChangeEmail();
            })
        }
        .width('100%')
      }
      .width('80%')
      .padding(24)
      .backgroundColor(Color.White)
      .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showEmailDialog = false;
      this.newEmail = '';
    })
  }

  @Builder
  PhoneDialog() {
    Column() {
      Column() {
        Text('修改手机号')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入手机号', text: this.newPhone })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .type(InputType.PhoneNumber)
          .onChange((value: string) => {
            this.newPhone = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showPhoneDialog = false;
              this.newPhone = '';
            })

          Button('确定')
            .fontSize(16)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              this.confirmChangePhone();
            })
        }
        .width('100%')
      }
      .width('80%')
      .padding(24)
      .backgroundColor(Color.White)
      .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showPhoneDialog = false;
      this.newPhone = '';
    })
  }

  @Builder
  AvatarDialog() {
    Column() {
      Column() {
        Text('选择头像')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        Text('请输入头像图片URL')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 12 })

        TextInput({ placeholder: '例如：https://example.com/avatar.jpg', text: this.userAvatar })
          .width('100%')
          .height(48)
          .fontSize(14)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.userAvatar = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showAvatarDialog = false;
            })

          Button('确定')
            .fontSize(16)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(async () => {
              const success = await UserManager.updateUserProfile({ avatar: this.userAvatar });
              if (success) {
                this.showAvatarDialog = false;
                await this.loadUserData();
                console.log('Avatar updated successfully');
              }
            })
        }
        .width('100%')
      }
      .width('80%')
      .padding(24)
      .backgroundColor(Color.White)
      .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showAvatarDialog = false;
    })
  }
}

@Entry
@Component
struct ProfilePage {
  build() {
    Column() {
      ProfileView()
    }
    .height('100%')
  }
}

