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
import { FollowManager } from '../common/utils/FollowManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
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
  @State nickname: string = '';
  @State gender: string = '';
  @State birthday: string = '';
  @State location: string = '';
  @State memberLevel: number = 1;
  @State points: number = 0;
  @State favoriteCount: number = 0;
  @State followCount: number = 0;
  @State followerCount: number = 0;
  @State historyCount: number = 0;
  @State couponCount: number = 0;
  @State showUsernameDialog: boolean = false;
  @State newUsername: string = '';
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

  async aboutToAppear(): Promise<void> {
    await this.loadUserData();
  }

  onPageShow(): void {
    // Refresh data when page becomes visible
    this.refreshData();
  }

  refreshData(): void {
    if (this.currentUsername) {
      FollowManager.getFollowingCount(this.currentUsername).then((count: number) => {
        this.followCount = count;
        console.log('ProfilePage: followCount refreshed to', count);
      }).catch((error: Error) => {
        console.log('ProfilePage: Error refreshing followCount', error);
      });

      FollowManager.getFollowerCount(this.currentUsername).then((count: number) => {
        this.followerCount = count;
        console.log('ProfilePage: followerCount refreshed to', count);
      }).catch((error: Error) => {
        console.log('ProfilePage: Error refreshing followerCount', error);
      });

      FavoritesManager.getFavoritesByUsername(this.currentUsername).then((favorites) => {
        this.favoriteCount = favorites ? favorites.length : 0;
        console.log('ProfilePage: favoriteCount refreshed to', this.favoriteCount);
      }).catch((error: Error) => {
        console.log('ProfilePage: Error refreshing favoriteCount', error);
      });
    }
  }
  async loadUserData(): Promise<void> {
    try {
      const user = await UserManager.getCurrentUser();
      if (user) {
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

        console.log('ProfilePage: User data loaded:', user.username);

        // Add a small delay to ensure FollowManager is fully initialized
        await new Promise<void>((resolve) => {
          setTimeout(() => {
            resolve();
          }, 100);
        });

        // Load statistics sequentially with async/await
        try {
          console.log('ProfilePage: About to load favorites for:', user.username);
          const favorites = await FavoritesManager.getFavoritesByUsername(user.username);
          this.favoriteCount = favorites ? favorites.length : 0;
          console.log('ProfilePage: favoriteCount loaded =', this.favoriteCount, 'from', favorites?.length ?? 0, 'items');
        } catch (err) {
          console.log('ProfilePage: Error loading favorites:', err);
          this.favoriteCount = 0;
        }

        try {
          console.log('ProfilePage: About to load followingCount for:', user.username);
          const followingCount = await FollowManager.getFollowingCount(user.username);
          this.followCount = followingCount;
          console.log('ProfilePage: followCount loaded =', this.followCount);
        } catch (err) {
          console.log('ProfilePage: Error loading followCount:', err);
          this.followCount = 0;
        }

        try {
          console.log('ProfilePage: About to load followerCount for:', user.username);
          const followerCount = await FollowManager.getFollowerCount(user.username);
          this.followerCount = followerCount;
          console.log('ProfilePage: followerCount loaded =', this.followerCount);
        } catch (err) {
          console.log('ProfilePage: Error loading followerCount:', err);
          this.followerCount = 0;
        }

        // Load other counts
        this.historyCount = 0;
        this.couponCount = 0;

        console.log('ProfilePage: All statistics loaded - favorites:', this.favoriteCount, 'following:', this.followCount, 'followers:', this.followerCount);
      }
    } catch (err) {
      console.log('ProfilePage: Error in loadUserData:', err);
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
          // User Header Section with gradient background
          Column() {
            Row() {
              // Avatar
              Stack() {
                if (this.userAvatar) {
                  Image(this.userAvatar)
                    .width(70)
                    .height(70)
                    .borderRadius(35)
                    .objectFit(ImageFit.Cover)
                    .border({ width: 2, color: Color.White })
                } else {
                  Image($r('app.media.icon'))
                    .width(70)
                    .height(70)
                    .borderRadius(35)
                    .border({ width: 2, color: Color.White })
                }
              }
              .onClick(() => {
                this.handleChangeAvatar();
              })

              // User Info
              Column() {
                Text(this.nickname !== '未设置' ? this.nickname : this.currentUsername)
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)

                // Show username if nickname is set
                if (this.nickname !== '未设置' && this.nickname !== this.currentUsername) {
                  Text(`@${this.currentUsername}`)
                    .fontSize(13)
                    .fontColor('rgba(255, 255, 255, 0.8)')
                    .margin({ top: 4 })
                }

                Row() {
                  Text(`会员等级: LV${this.memberLevel}`)
                    .fontSize(13)
                    .fontColor('#FFD700')
                    .backgroundColor('rgba(255, 215, 0, 0.2)')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .borderRadius(10)

                  Text(`积分: ${this.points}`)
                    .fontSize(13)
                    .fontColor('#FFD700')
                    .backgroundColor('rgba(255, 215, 0, 0.2)')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .borderRadius(10)
                    .margin({ left: 8 })
                }
                .margin({ top: 8 })
              }
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 16 })
              .layoutWeight(1)
            }
            .width(Const.FULL_WIDTH)
            .padding({ left: 20, right: 20, top: 20, bottom: 20 })
          }
          .width(Const.FULL_WIDTH)
          .linearGradient({
            angle: 135,
            colors: [[$r('app.color.focus_color'), 0.0], ['#FF6B9D', 1.0]]
          })
          .margin({ bottom: 12 })

          // View Profile Button
          Button('查看个人主页')
            .width('90%')
            .height(40)
            .backgroundColor(Color.White)
            .fontColor($r('app.color.focus_color'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 12, left: '5%', right: '5%' })
            .onClick(() => {
              router.pushUrl({
                url: 'pages/UserProfilePage',
                params: {
                  username: this.currentUsername
                }
              });
            })

          // Quick Stats Section
          Row() {
            this.StatItem('收藏', `${this.favoriteCount}`, () => {
              this.handleViewFavorites();
            })
            Divider().vertical(true).height(30).color('#E0E0E0')
            this.StatItem('关注', `${this.followCount}`, () => {
              router.pushUrl({
                url: 'pages/FollowListPage'
              });
            })
            Divider().vertical(true).height(30).color('#E0E0E0')
            this.StatItem('粉丝', `${this.followerCount}`, () => {
              router.pushUrl({
                url: 'pages/FollowListPage'
              });
            })
            Divider().vertical(true).height(30).color('#E0E0E0')
            this.StatItem('优惠券', `${this.couponCount}`, () => {
              promptAction.showToast({ message: '优惠券功能开发中' });
            })
          }
          .width(Const.FULL_WIDTH)
          .height(70)
          .backgroundColor(Color.White)
          .justifyContent(FlexAlign.SpaceAround)
          .margin({ bottom: 12 })

          // Personal Information Section
          Column() {
            Row() {
              Text('个人资料')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
            }
            .width(Const.FULL_WIDTH)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor('#F8F8F8')

            this.ProfileItem('昵称', this.nickname, () => {
              this.handleChangeNickname();
            })

            this.ProfileItem('用户名', this.currentUsername, () => {
              this.handleChangeUsername();
            })

            this.ProfileItem('性别', this.gender, () => {
              this.handleChangeGender();
            })

            this.ProfileItem('生日', this.birthday, () => {
              this.handleChangeBirthday();
            })

            this.ProfileItem('所在地', this.location, () => {
              this.handleChangeLocation();
            })
          }
          .width(Const.FULL_WIDTH)
          .backgroundColor(Color.White)
          .margin({ bottom: 12 })

          // Contact Information Section
          Column() {
            Row() {
              Text('联系方式')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
            }
            .width(Const.FULL_WIDTH)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor('#F8F8F8')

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

          // Account Security Section
          Column() {
            Row() {
              Text('账号安全')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
            }
            .width(Const.FULL_WIDTH)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor('#F8F8F8')

            this.RecordItem('修改密码', () => {
              promptAction.showToast({ message: '修改密码功能开发中' });
            })

            this.RecordItem('账号绑定', () => {
              promptAction.showToast({ message: '账号绑定功能开发中' });
            })
          }
          .width(Const.FULL_WIDTH)
          .backgroundColor(Color.White)
          .margin({ bottom: 12 })

          // My Services Section
          Column() {
            Row() {
              Text('我的服务')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
            }
            .width(Const.FULL_WIDTH)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor('#F8F8F8')

            this.RecordItem('浏览记录', () => {
              this.handleViewHistory();
            })

            this.RecordItem('收藏记录', () => {
              this.handleViewFavorites();
            })

            this.RecordItem('客服中心', () => {
              promptAction.showToast({ message: '客服中心功能开发中' });
            })

            this.RecordItem('设置', () => {
              promptAction.showToast({ message: '设置功能开发中' });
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
      if (this.showNicknameDialog) {
        this.NicknameDialog()
      }
      if (this.showGenderDialog) {
        this.GenderDialog()
      }
      if (this.showBirthdayDialog) {
        this.BirthdayDialog()
      }
      if (this.showLocationDialog) {
        this.LocationDialog()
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
  StatItem(label: string, value: string, onClick: () => void) {
    Column() {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
      Text(label)
        .fontSize(13)
        .fontColor('#999999')
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .padding({ top: 12, bottom: 12 })
    .onClick(onClick)
  }

  @Builder
  ProfileItem(label: string, value: string, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
      Blank()
      Row() {
        Text(value)
          .fontSize(15)
          .fontColor(value === '未设置' ? '#BBBBBB' : '#333333')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.End)
        Image($r('app.media.ic_more'))
          .width(16)
          .height(16)
          .margin({ left: 8 })
          .rotate({ angle: 180 })
          .fillColor('#CCCCCC')
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.End)
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(onClick)
    .border({ width: { bottom: 0.5 }, color: '#E8E8E8' })
    .stateStyles({
      pressed: {
        .backgroundColor('#F5F5F5')
      },
      normal: {
        .backgroundColor(Color.White)
      }
    })
  }

  @Builder
  RecordItem(label: string, onClick: () => void) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
      Blank()
      Image($r('app.media.ic_more'))
        .width(16)
        .height(16)
        .rotate({ angle: 180 })
        .fillColor('#CCCCCC')
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(onClick)
    .border({ width: { bottom: 0.5 }, color: '#E8E8E8' })
    .stateStyles({
      pressed: {
        .backgroundColor('#F5F5F5')
      },
      normal: {
        .backgroundColor(Color.White)
      }
    })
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
      promptAction.showToast({ message: '用户名不能为空' });
      return;
    }

    if (this.newUsername === this.currentUsername) {
      this.showUsernameDialog = false;
      return;
    }

    const success = await UserManager.updateUserProfile({ username: this.newUsername });

    if (success) {
      this.showUsernameDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '用户名修改成功' });
    } else {
      promptAction.showToast({ message: '用户名修改失败' });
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

  async confirmChangeLocation(): Promise<void> {
    const locationValue = this.newLocation.trim() === '' ? undefined : this.newLocation.trim();
    const success = await UserManager.updateUserProfile({ location: locationValue });

    if (success) {
      this.showLocationDialog = false;
      await this.loadUserData();
      promptAction.showToast({ message: '所在地修改成功' });
    } else {
      promptAction.showToast({ message: '所在地修改失败' });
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
                promptAction.showToast({ message: '头像修改成功' });
              } else {
                promptAction.showToast({ message: '头像修改失败' });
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

  @Builder
  NicknameDialog() {
    Column() {
      Column() {
        Text('修改昵称')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入昵称', text: this.newNickname })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newNickname = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showNicknameDialog = false;
              this.newNickname = '';
            })

          Button('确定')
            .fontSize(16)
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
      this.showNicknameDialog = false;
      this.newNickname = '';
    })
  }

  @Builder
  GenderDialog() {
    Column() {
      Column() {
        Text('选择性别')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        Column() {
          Button('男')
            .width('100%')
            .height(48)
            .fontSize(16)
            .fontColor('#333333')
            .backgroundColor('#F5F5F5')
            .margin({ bottom: 12 })
            .onClick(() => {
              this.confirmChangeGender('男');
            })

          Button('女')
            .width('100%')
            .height(48)
            .fontSize(16)
            .fontColor('#333333')
            .backgroundColor('#F5F5F5')
            .margin({ bottom: 12 })
            .onClick(() => {
              this.confirmChangeGender('女');
            })

          Button('保密')
            .width('100%')
            .height(48)
            .fontSize(16)
            .fontColor('#333333')
            .backgroundColor('#F5F5F5')
            .margin({ bottom: 20 })
            .onClick(() => {
              this.confirmChangeGender('保密');
            })
        }
        .width('100%')

        Button('取消')
          .width('100%')
          .fontSize(16)
          .fontColor('#666666')
          .backgroundColor('#F0F0F0')
          .onClick(() => {
            this.showGenderDialog = false;
          })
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
      this.showGenderDialog = false;
    })
  }

  @Builder
  BirthdayDialog() {
    Column() {
      Column() {
        Text('修改生日')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入生日 (例如: 1990-01-01)', text: this.newBirthday })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newBirthday = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showBirthdayDialog = false;
              this.newBirthday = '';
            })

          Button('确定')
            .fontSize(16)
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
      this.showBirthdayDialog = false;
      this.newBirthday = '';
    })
  }

  @Builder
  LocationDialog() {
    Column() {
      Column() {
        Text('修改所在地')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        TextInput({ placeholder: '请输入所在地', text: this.newLocation })
          .width('100%')
          .height(48)
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
          .margin({ bottom: 20 })
          .onChange((value: string) => {
            this.newLocation = value;
          })

        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .layoutWeight(1)
            .onClick(() => {
              this.showLocationDialog = false;
              this.newLocation = '';
            })

          Button('确定')
            .fontSize(16)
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
      this.showLocationDialog = false;
      this.newLocation = '';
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

