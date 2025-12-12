/**
 * Follow List Page - View following list and followers
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import { FollowManager } from '../common/utils/FollowManager';
import promptAction from '@ohos.promptAction';

@Entry
@Component
export struct FollowListPage {
  @State currentUsername: string = '';
  @State followingList: string[] = [];
  @State followerList: string[] = [];
  @State currentTabIndex: number = 0;
  @State isLoading: boolean = true;
  @State userAvatars: Map<string, string> = new Map();
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    // Get current user
    const currentUser = await UserManager.getCurrentUser();
    if (currentUser) {
      this.currentUsername = currentUser.username;
      await this.loadFollowData();
    }
    this.isLoading = false;
  }

  async loadFollowData(): Promise<void> {
    try {
      // Load following list
      this.followingList = await FollowManager.getFollowingList(this.currentUsername);
      
      // Load follower list
      this.followerList = await FollowManager.getFollowerList(this.currentUsername);
      
      // Preload avatars for all users
      await this.loadAvatars();
    } catch (error) {
      console.log('FollowListPage: Error loading follow data', error);
    }
  }

  async loadAvatars(): Promise<void> {
    // Combine and deduplicate users
    const allUsersArray = this.followingList.concat(this.followerList);
    const uniqueUsers: string[] = [];
    const seen = new Map<string, boolean>();
    
    for (const username of allUsersArray) {
      if (!seen.has(username)) {
        seen.set(username, true);
        uniqueUsers.push(username);
      }
    }
    
    for (const username of uniqueUsers) {
      try {
        const userInfo = await UserManager.getUserInfo(username);
        if (userInfo && userInfo.avatar) {
          this.userAvatars.set(username, userInfo.avatar);
        }
      } catch (err) {
        console.log('FollowListPage: Error loading avatar for', username);
      }
    }
  }

  async handleUnfollow(username: string): Promise<void> {
    try {
      const success = await FollowManager.unfollowUser(this.currentUsername, username);
      if (success) {
        this.followingList = this.followingList.filter(u => u !== username);
        promptAction.showToast({ message: '已取消关注' });
      }
    } catch (error) {
      promptAction.showToast({ message: '操作失败' });
    }
  }

  async handleRemoveFollower(username: string): Promise<void> {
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
  UserListItem(username: string, isFollowing: boolean = false) {
    Row() {
      // Avatar
      Stack() {
        Image($r('app.media.icon'))
          .width(50)
          .height(50)
          .borderRadius(25)

        if (this.userAvatars.has(username)) {
          Image(this.userAvatars.get(username)!)
            .width(50)
            .height(50)
            .borderRadius(25)
            .objectFit(ImageFit.Cover)
        }
      }
      .width(50)
      .height(50)
      .onClick(() => {
        this.handleViewProfile(username);
      })
      .margin({ right: 12 })

      // User Info
      Column() {
        Text(username)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .onClick(() => {
            this.handleViewProfile(username);
          })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      // Action Button
      if (isFollowing) {
        Text('取消关注')
          .fontSize(13)
          .fontColor('#FF6B9D')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#FFE7F1')
          .borderRadius(12)
          .onClick(() => {
            this.handleUnfollow(username);
          })
      } else {
        Text('移除')
          .fontSize(13)
          .fontColor('#FF6B9D')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#FFE7F1')
          .borderRadius(12)
          .onClick(() => {
            this.handleRemoveFollower(username);
          })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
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
            .fontColor('#5A3E5E')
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
            .fontColor('#5A3E5E')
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
          ['#FFE5F1', 0],
          ['#FFF6E6', 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // Tab Bar
      Row() {
        Column() {
          Text(`关注 (${this.followingList.length})`)
            .fontSize(15)
            .fontWeight(this.currentTabIndex === 0 ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.currentTabIndex === 0 ? '#FF6B9D' : '#666666')
          
          if (this.currentTabIndex === 0) {
            Divider()
              .width(40)
              .strokeWidth(3)
              .color('#FF6B9D')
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
            .fontColor(this.currentTabIndex === 1 ? '#FF6B9D' : '#666666')
          
          if (this.currentTabIndex === 1) {
            Divider()
              .width(40)
              .strokeWidth(3)
              .color('#FF6B9D')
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
              .fillColor('#FF6B9D')
              .opacity(0.2)
              .margin({ bottom: 16 })

            Text('还没有关注任何人')
              .fontSize(16)
              .fontColor('#888888')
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
            ForEach(this.followingList, (username: string) => {
              ListItem() {
                this.UserListItem(username, true)
              }
            }, (username: string) => username)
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
              .fillColor('#FF6B9D')
              .opacity(0.2)
              .margin({ bottom: 16 })

            Text('还没有粉丝')
              .fontSize(16)
              .fontColor('#888888')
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
            ForEach(this.followerList, (username: string) => {
              ListItem() {
                this.UserListItem(username, false)
              }
            }, (username: string) => username)
          }
          .width(Const.FULL_WIDTH)
          .layoutWeight(1)
          .margin({ top: 12 })
        }
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F7F8FA')
  }
}
