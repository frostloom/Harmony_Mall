import { Theme as T } from '../common/constants/Theme';
/**
 * Follow List Page - View following list and followers
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import { FollowManager } from '../common/utils/FollowManager';
import { FollowUserInfo } from '../common/network/ApiModels';
import promptAction from '@ohos.promptAction';

@Entry
@Component
export struct FollowListPage {
  @State currentUsername: string = '';
  @State currentUserId: number = 0;
  @State followingList: FollowUserInfo[] = [];
  @State followerList: FollowUserInfo[] = [];
  @State currentTabIndex: number = 0;
  @State isLoading: boolean = true;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    // Get current user
    const currentUser = await UserManager.getCurrentUser();
    if (currentUser) {
      this.currentUsername = currentUser.username;
      this.currentUserId = currentUser.id;
      await this.loadFollowData();
    }
    this.isLoading = false;
  }

  async loadFollowData(): Promise<void> {
    try {
      // Load following list with full user info
      this.followingList = await FollowManager.getFollowingUsers(this.currentUserId);
      
      // Load follower list with full user info
      this.followerList = await FollowManager.getFollowerUsers(this.currentUserId);
    } catch (error) {
      console.log('FollowListPage: Error loading follow data', error);
    }
  }

  async handleUnfollow(user: FollowUserInfo): Promise<void> {
    try {
      console.info(`FollowListPage: Unfollowing user id=${user.id}, username=${user.username}`);
      const success = await FollowManager.unfollowUser(this.currentUsername, user.username, user.id);
      if (success) {
        this.followingList = this.followingList.filter(u => u.id !== user.id);
        promptAction.showToast({ message: '已取消关注' });
      } else {
        promptAction.showToast({ message: '取消关注失败' });
      }
    } catch (error) {
      console.error('FollowListPage: Error unfollowing', error);
      promptAction.showToast({ message: '操作失败' });
    }
  }

  async handleRemoveFollower(user: FollowUserInfo): Promise<void> {
    // TODO: Implement remove follower functionality
    promptAction.showToast({ message: '该功能开发中' });
  }

  async handleViewProfile(username: string): Promise<void> {
    await router.pushUrl({
      url: 'pages/UserProfilePage',
      params: {
        username: username
      }
    });
  }

  @Builder
  UserListItem(user: FollowUserInfo, isFollowing: boolean = false) {
    Row() {
      // Avatar
      Stack() {
        Image($r('app.media.icon'))
          .width(50)
          .height(50)
          .borderRadius(25)

        if (user.avatar) {
          Image(user.avatar)
            .width(50)
            .height(50)
            .borderRadius(25)
            .objectFit(ImageFit.Cover)
        }
      }
      .width(50)
      .height(50)
      .onClick(() => {
        this.handleViewProfile(user.username);
      })
      .margin({ right: 12 })

      // User Info
      Column() {
        Text(user.nickname || user.username)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(T.text)
          .onClick(() => {
            this.handleViewProfile(user.username);
          })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      // Action Button
      if (isFollowing) {
        Text('取消关注')
          .fontSize(13)
          .fontColor(T.accent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(T.accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.handleUnfollow(user);
          })
      } else {
        Text('移除')
          .fontSize(13)
          .fontColor(T.accent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(T.accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.handleRemoveFollower(user);
          })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 28, top: 14, bottom: 14 })
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
    .margin({ bottom: 14, left: 16, right: 16 })
  }

  build() {
    Column() {
      // Navigation Bar
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          Text('←')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              router.back();
            })
            .margin({ left: 8 })

          Text('关注与粉丝')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .margin({ left: 8 })
        }
        .width(Const.FULL_WIDTH)
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width(Const.FULL_WIDTH)
      .linearGradient({
        angle: 135,
        colors: [
          [T.background, 0],
          [T.background, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // Tab Bar
      Row() {
        Column() {
          Text(`关注 (${this.followingList.length})`)
            .fontSize(15)
            .fontWeight(this.currentTabIndex === 0 ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.currentTabIndex === 0 ? T.accent : T.muted)
          
          if (this.currentTabIndex === 0) {
            Divider()
              .width(40)
              .strokeWidth(3)
              .color(T.accent)
              .margin({ top: 6 })
          }
        }
        .layoutWeight(1)
        .height(48)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.currentTabIndex = 0;
        })

        Column() {
          Text(`粉丝 (${this.followerList.length})`)
            .fontSize(15)
            .fontWeight(this.currentTabIndex === 1 ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.currentTabIndex === 1 ? T.accent : T.muted)
          
          if (this.currentTabIndex === 1) {
            Divider()
              .width(40)
              .strokeWidth(3)
              .color(T.accent)
              .margin({ top: 6 })
          }
        }
        .layoutWeight(1)
        .height(48)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.currentTabIndex = 1;
        })
      }
      .width('100%')
      .backgroundColor(Color.White)
      .margin({ top: 12 })

      // Content
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(50)
            .height(50)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.currentTabIndex === 0) {
        // Following List
        if (this.followingList.length === 0) {
          Column() {
            Image($r('app.media.ic_favorite'))
              .width(90)
              .height(90)
              .fillColor(T.accent)
              .opacity(0.2)
              .margin({ bottom: 16 })

            Text('还没有关注任何人')
              .fontSize(16)
              .fontColor(T.subtle)
              .margin({ bottom: 8 })

            Text('去发现感兴趣的人吧～')
              .fontSize(14)
              .fontColor('#AAAAAA')
          }
          .width(Const.FULL_WIDTH)
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          List() {
            ForEach(this.followingList, (user: FollowUserInfo) => {
              ListItem() {
                this.UserListItem(user, true)
              }
            }, (user: FollowUserInfo) => user.id.toString())
          }
          .width(Const.FULL_WIDTH)
          .layoutWeight(1)
          .margin({ top: 12 })
        }
      } else {
        // Followers List
        if (this.followerList.length === 0) {
          Column() {
            Image($r('app.media.ic_favorite'))
              .width(90)
              .height(90)
              .fillColor(T.accent)
              .opacity(0.2)
              .margin({ bottom: 16 })

            Text('还没有粉丝')
              .fontSize(16)
              .fontColor(T.subtle)
              .margin({ bottom: 8 })

            Text('分享精彩内容，吸引更多粉丝～')
              .fontSize(14)
              .fontColor('#AAAAAA')
          }
          .width(Const.FULL_WIDTH)
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          List() {
            ForEach(this.followerList, (user: FollowUserInfo) => {
              ListItem() {
                this.UserListItem(user, false)
              }
            }, (user: FollowUserInfo) => user.id.toString())
          }
          .width(Const.FULL_WIDTH)
          .layoutWeight(1)
          .margin({ top: 12 })
        }
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}
