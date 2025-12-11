/**
 * User profile page - View other user's profile information.
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import { FollowManager } from '../common/utils/FollowManager';
import promptAction from '@ohos.promptAction';
import { IUser } from '../viewmodel/User';

@Entry
@Component
export struct UserProfilePage {
  @State targetUsername: string = '';
  @State currentUsername: string = '';
  @State isOwnProfile: boolean = false;
  @State userAvatar: string = '';
  @State email: string = '未设置';
  @State phone: string = '未设置';
  @State nickname: string = '未设置';
  @State gender: string = '未设置';
  @State birthday: string = '未设置';
  @State location: string = '未设置';
  @State memberLevel: number = 1;
  @State points: number = 0;
  @State isFollowing: boolean = false;
  @State followerCount: number = 0;
  @State isLoading: boolean = true;

  async aboutToAppear(): Promise<void> {
    // Get parameters
    const params = router.getParams() as Record<string, Object>;
    if (params && params.username) {
      this.targetUsername = params.username as string;
    }

    // Get current user
    const currentUser = await UserManager.getCurrentUser();
    if (currentUser) {
      this.currentUsername = currentUser.username;
      this.isOwnProfile = (this.currentUsername === this.targetUsername);
    }

    // Load user data
    await this.loadUserData();
    
    // Load follow data if not own profile
    if (!this.isOwnProfile) {
      await this.loadFollowData();
    }
    
    this.isLoading = false;
  }

  onPageShow(): void {
    // Refresh follow data when page becomes visible (especially after following/unfollowing)
    if (!this.isOwnProfile) {
      this.loadFollowData();
    }
  }

  async loadFollowData(): Promise<void> {
    try {
      // Check if current user is following target user
      this.isFollowing = await FollowManager.isFollowing(this.currentUsername, this.targetUsername);
      
      // Get follower count of target user
      this.followerCount = await FollowManager.getFollowerCount(this.targetUsername);
    } catch (error) {
      console.log('UserProfilePage: Error loading follow data', error);
    }
  }

  async loadUserData(): Promise<void> {
    try {
      const userInfo = await UserManager.getUserInfo(this.targetUsername);
      if (userInfo) {
        this.email = userInfo.email || '未设置';
        this.phone = userInfo.phone || '未设置';
        this.userAvatar = userInfo.avatar || '';
        this.nickname = userInfo.nickname || '未设置';
        this.gender = userInfo.gender || '未设置';
        this.birthday = userInfo.birthday || '未设置';
        this.location = userInfo.location || '未设置';
        this.memberLevel = userInfo.memberLevel || 1;
        this.points = userInfo.points || 0;
      }
    } catch (error) {
      console.log('UserProfilePage: Error loading user data', error);
    }
  }

  async handleSendMessage(): Promise<void> {
    try {
      await router.pushUrl({
        url: 'pages/ChatPage',
        params: {
          otherUsername: this.targetUsername
        }
      });
    } catch (error) {
      promptAction.showToast({ message: '打开聊天失败' });
    }
  }

  async handleFollowUser(): Promise<void> {
    try {
      if (this.isFollowing) {
        // Unfollow
        const success = await FollowManager.unfollowUser(this.currentUsername, this.targetUsername);
        if (success) {
          this.isFollowing = false;
          this.followerCount = Math.max(0, this.followerCount - 1);
          promptAction.showToast({ message: '已取消关注' });
        } else {
          promptAction.showToast({ message: '取消关注失败，请重试' });
        }
      } else {
        // Follow
        const success = await FollowManager.followUser(this.currentUsername, this.targetUsername);
        if (success) {
          this.isFollowing = true;
          this.followerCount += 1;
          promptAction.showToast({ message: '已关注' });
        } else {
          promptAction.showToast({ message: '关注失败，请重试' });
        }
      }
    } catch (error) {
      console.log('UserProfilePage: Error handling follow:', error);
      promptAction.showToast({ message: '操作失败' });
    }
  }

  build() {
    Column() {
      // Navigation Bar
      Row() {
        Text('←')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
          .margin({ left: 8 })

        Text(this.isOwnProfile ? '个人中心' : `${this.nickname !== '未设置' ? this.nickname : this.targetUsername}的主页`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .margin({ right: 40 })
      }
      .width('100%')
      .height(56)
      .backgroundColor($r('app.color.focus_color'))
      .alignItems(VerticalAlign.Center)

      // Loading indicator
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .margin({ top: 50 })
      } else {
        Scroll() {
          Column() {
            // User Header Section
            Column() {
              // Avatar
              Stack() {
                if (this.userAvatar) {
                  Image(this.userAvatar)
                    .width(80)
                    .height(80)
                    .borderRadius(40)
                    .objectFit(ImageFit.Cover)
                    .border({ width: 3, color: Color.White })
                } else {
                  Image($r('app.media.icon'))
                    .width(80)
                    .height(80)
                    .borderRadius(40)
                    .border({ width: 3, color: Color.White })
                }
              }
              .margin({ top: 16, bottom: 12 })

              // User Info
              Text(this.nickname !== '未设置' ? this.nickname : this.targetUsername)
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)

              if (this.nickname !== '未设置' && this.nickname !== this.targetUsername) {
                Text(`@${this.targetUsername}`)
                  .fontSize(13)
                  .fontColor('rgba(255, 255, 255, 0.8)')
                  .margin({ top: 4 })
              }

              // Member Level and Points
              Row() {
                Text(`LV${this.memberLevel}`)
                  .fontSize(12)
                  .fontColor('#FFD700')
                  .backgroundColor('rgba(255, 215, 0, 0.2)')
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .borderRadius(12)
                  .margin({ right: 8 })

                Text(`${this.points} 积分`)
                  .fontSize(12)
                  .fontColor(Color.White)
                  .backgroundColor('rgba(255, 255, 255, 0.2)')
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .borderRadius(12)
              }
              .margin({ top: 10, bottom: 16 })

              // Action Buttons
              if (!this.isOwnProfile) {
                Row() {
                  // Send Message Button
                  Button('发送消息')
                    .layoutWeight(1)
                    .height(40)
                    .backgroundColor(Color.White)
                    .fontColor($r('app.color.focus_color'))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .onClick(() => {
                      this.handleSendMessage();
                    })

                  // Follow Button
                  Button(this.isFollowing ? '已关注' : '关注')
                    .layoutWeight(1)
                    .height(40)
                    .backgroundColor(this.isFollowing ? 'rgba(255, 255, 255, 0.3)' : Color.White)
                    .fontColor(this.isFollowing ? Color.White : $r('app.color.focus_color'))
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .border({ 
                      width: 1, 
                      color: Color.White 
                    })
                    .margin({ left: 12 })
                    .onClick(() => {
                      this.handleFollowUser();
                    })
                }
                .width('100%')
                .padding({ left: 16, right: 16 })
                .margin({ bottom: 20 })
              }
            }
            .width('100%')
            .backgroundColor($r('app.color.focus_color'))
            .padding({ bottom: 24 })

            // User Details Section
            Column() {
              // Username
              Row() {
                Text('用户名')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.targetUsername)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: { bottom: '#EEEEEE' } })

              // Email
              Row() {
                Text('邮箱')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.email)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: { bottom: '#EEEEEE' } })

              // Phone
              Row() {
                Text('电话')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.phone)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: { bottom: '#EEEEEE' } })

              // Gender
              Row() {
                Text('性别')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.gender)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: { bottom: '#EEEEEE' } })

              // Birthday
              Row() {
                Text('生日')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.birthday)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: { bottom: '#EEEEEE' } })

              // Location
              Row() {
                Text('地址')
                  .fontSize(14)
                  .fontColor('#666666')
                  .layoutWeight(1)

                Text(this.location)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })

              // Member Level Details
              Column() {
                Text('会员信息')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333333')
                  .margin({ bottom: 12 })

                Row() {
                  Column() {
                    Text(this.memberLevel.toString())
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.focus_color'))

                    Text('等级')
                      .fontSize(12)
                      .fontColor('#999999')
                      .margin({ top: 4 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text(this.points.toString())
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.focus_color'))

                    Text('积分')
                      .fontSize(12)
                      .fontColor('#999999')
                      .margin({ top: 4 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text(this.followerCount.toString())
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.focus_color'))

                    Text('粉丝')
                      .fontSize(12)
                      .fontColor('#999999')
                      .margin({ top: 4 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Center)
                }
                .width('100%')
                .padding({ left: 12, right: 12, top: 12, bottom: 12 })
                .borderRadius(8)
                .backgroundColor('#F5F5F5')
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 16, bottom: 16 })
              .border({ width: { top: 1 }, color: { top: '#EEEEEE' } })
            }
          }
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
