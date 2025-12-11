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
        Button('取消关注')
          .fontSize(12)
          .height(32)
          .padding({ left: 12, right: 12 })
          .backgroundColor(Color.White)
          .fontColor('#FF6B00')
          .border({ width: 1, color: '#FF6B00' })
          .onClick(() => {
            this.handleUnfollow(username);
          })
      } else {
        Button('移除')
          .fontSize(12)
          .height(32)
          .padding({ left: 12, right: 12 })
          .backgroundColor('#FF6B00')
          .fontColor(Color.White)
          .onClick(() => {
            this.handleRemoveFollower(username);
          })
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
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

        Text('关注与粉丝')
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

      // Tab Bar
      Row() {
        Button(`关注 (${this.followingList.length})`)
          .layoutWeight(1)
          .height(48)
          .backgroundColor(this.currentTabIndex === 0 ? $r('app.color.focus_color') : Color.White)
          .fontColor(this.currentTabIndex === 0 ? Color.White : '#333333')
          .onClick(() => {
            this.currentTabIndex = 0;
          })

        Button(`粉丝 (${this.followerList.length})`)
          .layoutWeight(1)
          .height(48)
          .backgroundColor(this.currentTabIndex === 1 ? $r('app.color.focus_color') : Color.White)
          .fontColor(this.currentTabIndex === 1 ? Color.White : '#333333')
          .onClick(() => {
            this.currentTabIndex = 1;
          })
      }
      .width('100%')
      .backgroundColor('#F5F5F5')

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
            Image($r('app.media.icon'))
              .width(80)
              .height(80)
              .opacity(0.3)
              .margin({ bottom: 16 })

            Text('还没有关注任何人')
              .fontSize(16)
              .fontColor(Color.Gray)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor('#F5F5F5')
        } else {
          List({ space: 1 }) {
            ForEach(this.followingList, (username: string) => {
              ListItem() {
                this.UserListItem(username, true)
              }
            }, (username: string) => username)
          }
          .layoutWeight(1)
          .backgroundColor('#F5F5F5')
        }
      } else {
        // Followers List
        if (this.followerList.length === 0) {
          Column() {
            Image($r('app.media.icon'))
              .width(80)
              .height(80)
              .opacity(0.3)
              .margin({ bottom: 16 })

            Text('还没有粉丝')
              .fontSize(16)
              .fontColor(Color.Gray)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor('#F5F5F5')
        } else {
          List({ space: 1 }) {
            ForEach(this.followerList, (username: string) => {
              ListItem() {
                this.UserListItem(username, false)
              }
            }, (username: string) => username)
          }
          .layoutWeight(1)
          .backgroundColor('#F5F5F5')
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
