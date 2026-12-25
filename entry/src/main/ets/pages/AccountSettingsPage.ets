import { clearUserData } from '../entryability/EntryAbility';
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
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * Editable account details, opened from the shopping profile dashboard.
 */
@Component
export struct AccountSettingsView {
  @StorageProp('careMode') careMode: boolean = false;
  @State currentUsername: string = '';
  @State userAvatar: string = '';
  @State email: string = '';
  @State phone: string = '';
  @State nickname: string = '';
  @State gender: string = '';
  @State birthday: string = '';
  @State location: string = '';
  @State memberLevel: number = 1;
  @State points: number = 0;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State showEmailDialog: boolean = false;
  @State newEmail: string = '';
  @State showPhoneDialog: boolean = false;
  @State newPhone: string = '';
  @State showAvatarDialog: boolean = false;
  @State showNicknameDialog: boolean = false;
  @State newNickname: string = '';
  @State showGenderDialog: boolean = false;
  @State showBirthdayDialog: boolean = false;
  @State newBirthday: string = '';
  @State showLocationDialog: boolean = false;
  @State newLocation: string = '';

  // Watch for tab switch refresh trigger from MainPage
  @StorageLink('profilePageRefresh') @Watch('onRefreshTriggered') refreshFlag: number = 0;

  onRefreshTriggered(): void { this.loadUserData(); }
  async aboutToAppear(): Promise<void> { await this.loadUserData(); }
  async loadUserData(): Promise<void> {
    try {
      const user = await UserManager.getCurrentUser();
      if (!user) return;
      this.currentUsername = user.username;
      this.email = user.email || '未设置';
      this.phone = user.phone || '未设置';
      this.userAvatar = user.avatar || '';
      this.nickname = user.nickname || '未设置';
      this.gender = user.gender || '未设置';
      this.birthday = user.birthday || '未设置';
      this.location = user.location || '未设置';
      this.memberLevel = user.memberLevel || 1;
      this.points = user.points || 0;
    } catch (_) {
      promptAction.showToast({ message: '资料加载失败，请稍后再试' });
    }
  }

  build() {
    Stack() {
      Column() {
        this.HeaderArea()
        Scroll() {
          Column({ space: 12 }) {
            Button({ type: ButtonType.Normal }) {
              Row({ space: 14 }) {
                Image(this.userAvatar || $r('app.media.haowu_brand_mark')).width(60).height(60).objectFit(ImageFit.Cover).borderRadius(30)
                Column({ space: 5 }) {
                  Text(this.nickname !== '未设置' ? this.nickname : this.currentUsername)
                    .fontSize(T.font(19, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                  Text('点此修改头像').fontSize(T.font(13, this.careMode)).fontColor(T.muted)
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                Text('›').fontSize(24).fontColor(T.muted)
              }.width('100%').height('100%').padding(16).alignItems(VerticalAlign.Center)
            }.width('100%').height(this.careMode ? 112 : 96).padding(0)
              .backgroundColor(T.white).borderRadius(18).onClick(() => this.handleChangeAvatar())
            this.PersonalCard()
            this.ContactCard()
            Column() {
              this.RecordItem('浏览偏好与大字模式', () => router.pushUrl({ url: 'pages/ExperienceSettingsPage' }))
              this.RecordItem('查看个人主页', () => router.pushUrl({ url: 'pages/UserProfilePage', params: { username: this.currentUsername } }))
            }.width('100%').backgroundColor(T.white).borderRadius(18).clip(true)
            Button('退出登录').width('100%').height(this.careMode ? 56 : 48).fontSize(T.font(16, this.careMode))
              .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(14).margin({ top: 12, bottom: 20 })
              .onClick(() => this.handleLogout())
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }.width('100%').height('100%')
      if (this.showEmailDialog) { this.EmailDialog() }
      if (this.showPhoneDialog) { this.PhoneDialog() }
      if (this.showAvatarDialog) { this.AvatarDialog() }
      if (this.showNicknameDialog) { this.NicknameDialog() }
      if (this.showGenderDialog) { this.GenderDialog() }
      if (this.showBirthdayDialog) { this.BirthdayDialog() }
      if (this.showLocationDialog) { this.LocationDialog() }
    }.width('100%').height('100%').backgroundColor(T.background)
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
          color: T.muted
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
      clearUserData();
      AccountModeManager.setMode(AccountModeManager.CUSTOMER);
      AppStorage.setOrCreate('sessionExpiredNotice', false);
      router.clear();
      router.replaceUrl({
        url: 'pages/LoginPage'
      });
    }).catch((err: BusinessError) => {
      console.error('Logout failed:', err.code, err.message);
    });
  }

  @Builder
  HeaderArea() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32).fontColor(T.text)
        .backgroundColor(Color.Transparent).accessibilityText('返回个人中心').onClick(() => router.back())
      Text('账户资料').fontSize(T.font(21, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
        .layoutWeight(1).maxLines(1)
      Image($r('app.media.haowu_brand_mark')).width(28).height(28).margin({ right: 16 })
    }.width('100%').padding({ top: this.getSafeTop() + 4 }).backgroundColor(T.header)
  }

  @Builder
  PersonalCard() {
    Column() {
      Row() {
        Text('个人资料')
          .fontSize(T.font(16, this.careMode))
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
      }
      .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 10 })

      this.ProfileItem('昵称', this.nickname, () => this.handleChangeNickname())
      this.ProfileItemReadOnly('用户名', this.currentUsername)
      this.ProfileItem('性别', this.gender, () => this.handleChangeGender())
      this.ProfileItem('生日', this.birthday, () => this.handleChangeBirthday())
      this.ProfileItem('所在地', this.location, () => this.handleChangeLocation())
    }
    .width(Const.FULL_WIDTH)
    .backgroundColor(Color.White)
    .borderRadius(18).clip(true)
    .shadow({ color: T.shadow, radius: 14, offsetY: 8 })
    .margin({ top: 12 })
  }

  @Builder
  ContactCard() {
    Column() {
      Row() {
        Text('联系方式')
          .fontSize(T.font(16, this.careMode))
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
      }
      .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 10 })

      this.ProfileItem('邮箱', this.email, () => this.handleChangeEmail())
      this.ProfileItem('手机号', this.phone, () => this.handleChangePhone())
    }
    .width(Const.FULL_WIDTH)
    .backgroundColor(Color.White)
    .borderRadius(18).clip(true)
    .shadow({ color: T.shadow, radius: 14, offsetY: 8 })
    .margin({ top: 12 })
  }

  @Builder
  ProfileItem(label: string, value: string, onClick: () => void) {
    Column({ space: this.careMode ? 6 : 0 }) {
      if (this.careMode) {
        Text(label).fontSize(T.font(15, true)).fontColor(T.text).fontWeight(FontWeight.Medium).width('100%')
      }
      Row({ space: 12 }) {
        if (!this.careMode) {
          Text(label).fontSize(15).fontColor(T.text).fontWeight(FontWeight.Medium)
        }
        Text(value)
          .fontSize(T.font(15, this.careMode))
          .fontColor(value === '未设置' ? T.subtle : T.text)
          .maxLines(this.careMode ? 2 : 1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(this.careMode ? TextAlign.Start : TextAlign.End)
        Image($r('app.media.ic_more'))
          .width(16)
          .height(16)
          .rotate({ angle: 180 })
          .fillColor('#CCCCCC')
      }.width('100%').alignItems(VerticalAlign.Center)
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(onClick)
    .border({ width: { bottom: 0.5 }, color: T.border })
    .stateStyles({
      pressed: {
        .backgroundColor(T.background)
      },
      normal: {
        .backgroundColor(Color.White)
      }
    })
  }

  @Builder
  ProfileItemReadOnly(label: string, value: string) {
    Column({ space: this.careMode ? 6 : 0 }) {
      if (this.careMode) {
        Text(label).fontSize(T.font(15, true)).fontColor(T.text).fontWeight(FontWeight.Medium).width('100%')
      }
      Row({ space: 12 }) {
        if (!this.careMode) {
          Text(label).fontSize(15).fontColor(T.text).fontWeight(FontWeight.Medium)
        }
        Text(value).fontSize(T.font(15, this.careMode)).fontColor(T.muted)
          .layoutWeight(1).maxLines(this.careMode ? 2 : 1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(this.careMode ? TextAlign.Start : TextAlign.End)
      }.width('100%')
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 0.5 }, color: T.border })
    .onClick(() => {
      promptAction.showToast({ message: '用户名是您的唯一标识，注册后不可修改' });
    })
  }

  @Builder
  RecordItem(label: string, onClick: () => void) {
    Row({ space: 12 }) {
      Text(label)
        .fontSize(T.font(15, this.careMode))
        .fontColor(T.text)
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
      Image($r('app.media.ic_more'))
        .width(16)
        .height(16)
        .rotate({ angle: 180 })
        .fillColor('#CCCCCC')
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(onClick)
    .border({ width: { bottom: 0.5 }, color: T.border })
    .stateStyles({
      pressed: {
        .backgroundColor(T.background)
      },
      normal: {
        .backgroundColor(Color.White)
      }
    })
  }

  handleChangeAvatar(): void {
    this.showAvatarDialog = true;
  }

  handleChangeEmail(): void {
    this.newEmail = this.email === '未设置' ? '' : this.email;
    this.showEmailDialog = true;
  }

  async confirmChangeEmail(): Promise<void> {
    const emailValue = this.newEmail.trim();

    // 验证邮箱格式（允许空值表示清空）
    if (emailValue !== '') {
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailRegex.test(emailValue)) {
        promptAction.showToast({ message: '邮箱格式不正确，请输入有效的邮箱地址' });
        return;
      }
    }

    const success = await UserManager.updateUserProfile({ email: emailValue === '' ? undefined : emailValue });

    if (success) {
      this.showEmailDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '邮箱修改成功' });
    } else {
      promptAction.showToast({ message: '邮箱修改失败' });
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
      promptAction.showToast({ message: '手机号修改成功' });
    } else {
      promptAction.showToast({ message: '手机号修改失败' });
    }
  }

  handleChangeNickname(): void {
    this.newNickname = this.nickname === '未设置' ? '' : this.nickname;
    this.showNicknameDialog = true;
  }

  async confirmChangeNickname(): Promise<void> {
    const nicknameValue = this.newNickname.trim() === '' ? undefined : this.newNickname.trim();
    const success = await UserManager.updateUserProfile({ nickname: nicknameValue });

    if (success) {
      this.showNicknameDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '昵称修改成功' });
    } else {
      promptAction.showToast({ message: '昵称修改失败' });
    }
  }

  handleChangeGender(): void {
    this.showGenderDialog = true;
  }

  async confirmChangeGender(gender: string): Promise<void> {
    const success = await UserManager.updateUserProfile({ gender: gender });

    if (success) {
      this.showGenderDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '性别修改成功' });
    } else {
      promptAction.showToast({ message: '性别修改失败' });
    }
  }

  handleChangeBirthday(): void {
    this.newBirthday = this.birthday === '未设置' ? '' : this.birthday;
    this.showBirthdayDialog = true;
  }

  async confirmChangeBirthday(): Promise<void> {
    const birthdayValue = this.newBirthday.trim() === '' ? undefined : this.newBirthday.trim();
    const success = await UserManager.updateUserProfile({ birthday: birthdayValue });

    if (success) {
      this.showBirthdayDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '生日修改成功' });
    } else {
      promptAction.showToast({ message: '生日修改失败' });
    }
  }

  handleChangeLocation(): void {
    this.newLocation = this.location === '未设置' ? '' : this.location;
    this.showLocationDialog = true;
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async confirmChangeLocation(): Promise<void> {
    // 不再用 undefined，用空字符串表示清空
    const locationValue = this.newLocation.trim();
    console.log('ProfilePage: confirmChangeLocation called with:', locationValue);
    const success = await UserManager.updateUserProfile({ location: locationValue });
    console.log('ProfilePage: updateUserProfile result:', success);

    if (success) {
      this.showLocationDialog = false;
      await this.loadUserData();
      console.log('ProfilePage: After loadUserData, this.location =', this.location);
      promptAction.showToast({ message: '所在地修改成功' });
    } else {
      promptAction.showToast({ message: '所在地修改失败' });
    }
  }

  handleViewHistory(): void {
    router.pushUrl({
      url: 'pages/FootprintPage'
    });
  }

  handleViewFavorites(): void {
    router.pushUrl({
      url: 'pages/FavoritesPage'
    });
  }

  @Builder
  EmailDialog() {
    Column() {
      Scroll() {
        Column() {
          Text('修改邮箱')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入邮箱', text: this.newEmail })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .onChange((value: string) => {
              this.newEmail = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showEmailDialog = false;
                this.newEmail = '';
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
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
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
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
      Scroll() {
        Column() {
          Text('修改手机号')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入手机号', text: this.newPhone })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .type(InputType.PhoneNumber)
            .onChange((value: string) => {
              this.newPhone = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showPhoneDialog = false;
                this.newPhone = '';
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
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
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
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
      Scroll() {
        Column() {
          Text('选择头像')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          Text('请输入头像图片URL')
            .fontSize(T.font(14, this.careMode))
            .fontColor(T.muted)
            .margin({ bottom: 12 })

          TextInput({ placeholder: '请输入图片地址（URL）', text: this.userAvatar })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(14, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .onChange((value: string) => {
              this.userAvatar = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showAvatarDialog = false;
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(Color.White)
              .backgroundColor($r('app.color.focus_color'))
              .layoutWeight(1)
              .margin({ left: 12 })
              .onClick(async () => {
                const success = await UserManager.updateUserProfile({ avatar: this.userAvatar });
                if (success) {
                  this.showAvatarDialog = false;
                  await this.loadUserData();
                  promptAction.showToast({ message: '头像修改成功' });
                } else {
                  promptAction.showToast({ message: '头像修改失败' });
                }
              })
          }
          .width('100%')
        }
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showAvatarDialog = false;
    })
  }

  @Builder
  NicknameDialog() {
    Column() {
      Scroll() {
        Column() {
          Text('修改昵称')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入昵称', text: this.newNickname })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .onChange((value: string) => {
              this.newNickname = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showNicknameDialog = false;
                this.newNickname = '';
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(Color.White)
              .backgroundColor($r('app.color.focus_color'))
              .layoutWeight(1)
              .margin({ left: 12 })
              .onClick(() => {
                this.confirmChangeNickname();
              })
          }
          .width('100%')
        }
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showNicknameDialog = false;
      this.newNickname = '';
    })
  }

  @Builder
  GenderDialog() {
    Column() {
      Scroll() {
        Column() {
          Text('选择性别')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          Column() {
            Button('男')
              .width('100%')
              .height(this.careMode ? 56 : 48)
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.text)
              .backgroundColor(T.photo)
              .margin({ bottom: 12 })
              .onClick(() => {
                this.confirmChangeGender('男');
              })

            Button('女')
              .width('100%')
              .height(this.careMode ? 56 : 48)
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.text)
              .backgroundColor(T.photo)
              .margin({ bottom: 12 })
              .onClick(() => {
                this.confirmChangeGender('女');
              })

            Button('保密')
              .width('100%')
              .height(this.careMode ? 56 : 48)
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.text)
              .backgroundColor(T.photo)
              .margin({ bottom: 20 })
              .onClick(() => {
                this.confirmChangeGender('保密');
              })
          }
          .width('100%')

          Button('取消')
            .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
            .width('100%')
            .fontSize(T.font(16, this.careMode))
            .fontColor(T.muted)
            .backgroundColor(T.border)
            .onClick(() => {
              this.showGenderDialog = false;
            })
        }
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showGenderDialog = false;
    })
  }

  @Builder
  BirthdayDialog() {
    Column() {
      Scroll() {
        Column() {
          Text('修改生日')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '例如：1990-01-01', text: this.newBirthday })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .onChange((value: string) => {
              this.newBirthday = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showBirthdayDialog = false;
                this.newBirthday = '';
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(Color.White)
              .backgroundColor($r('app.color.focus_color'))
              .layoutWeight(1)
              .margin({ left: 12 })
              .onClick(() => {
                this.confirmChangeBirthday();
              })
          }
          .width('100%')
        }
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showBirthdayDialog = false;
      this.newBirthday = '';
    })
  }

  @Builder
  LocationDialog() {
    Column() {
      Scroll() {
        Column() {
          Text('修改所在地')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入所在地', text: this.newLocation })
            .width('100%')
            .height(this.careMode ? 56 : 48)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(T.photo)
            .borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 20 })
            .onChange((value: string) => {
              this.newLocation = value;
            })

          Row() {
            Button('取消')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(T.muted)
              .backgroundColor(T.border)
              .layoutWeight(1)
              .onClick(() => {
                this.showLocationDialog = false;
                this.newLocation = '';
              })

            Button('确定')
              .height(this.careMode ? 56 : 48).padding({ left: 8, right: 8 })
              .fontSize(T.font(16, this.careMode))
              .fontColor(Color.White)
              .backgroundColor($r('app.color.focus_color'))
              .layoutWeight(1)
              .margin({ left: 12 })
              .onClick(() => {
                this.confirmChangeLocation();
              })
          }
          .width('100%')
        }
        .width('100%')
        .onClick((): void => {})
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(12)
      }.width(this.careMode ? '92%' : '86%').constraintSize({ maxHeight: '100%' })
        .scrollBar(BarState.Auto).borderRadius(12).clip(true).onClick((): void => {})
    }
    .width('100%')
    .height('100%')
    .padding({ top: this.getSafeTop() + 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showLocationDialog = false;
      this.newLocation = '';
    })
  }
}

@Entry
@Component
struct AccountSettingsPage {
  @StorageProp('careMode') careMode: boolean = false;
  build() {
    Column() {
      AccountSettingsView()
    }
    .height('100%')
  }
}
