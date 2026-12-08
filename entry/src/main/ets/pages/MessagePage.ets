import { Theme as T } from '../common/constants/Theme';

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { MessageManager } from '../common/utils/MessageManager';
import { UserManager } from '../common/utils/UserManager';
import { IConversation } from '../common/bean/Conversation';
import promptAction from '@ohos.promptAction';

@Entry
@Component
export struct MessagePage {
  @State conversations: IConversation[] = [];
  @State currentUsername: string = '';
  @State isLoading: boolean = true;
  @StorageLink('messagePageRefresh') @Watch('onRefreshFlagChange') refreshFlag: number = 0;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  private refreshTimer: number = -1;
  @State isEditMode: boolean = false;
  @State selectedConversations: Set<string> = new Set();

  // 监听刷新标志变化，立即刷新会话列表
  onRefreshFlagChange(): void {
    console.log('MessagePage: refreshFlag changed to', this.refreshFlag);
    if (this.currentUsername) {
      this.loadConversations();
    }
  }

  async aboutToAppear(): Promise<void> {
    console.log('MessagePage: aboutToAppear called');
    // Get current user
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      console.log('MessagePage: Current user:', this.currentUsername);
      await this.loadConversations();
      
      // Start auto refresh every 2 seconds
      this.refreshTimer = setInterval(() => {
        console.log('MessagePage: Auto refresh triggered');
        this.loadConversations();
      }, 2000);
    }
    this.isLoading = false;
  }

  aboutToDisappear(): void {
    console.log('MessagePage: aboutToDisappear called');
    if (this.refreshTimer !== -1) {
      clearInterval(this.refreshTimer);
      this.refreshTimer = -1;
    }
  }

  async loadConversations(): Promise<void> {
    console.log('MessagePage: loadConversations called, refreshFlag:', this.refreshFlag);
    const newConversations = await MessageManager.getConversations(this.currentUsername);
    console.log('MessagePage: Loaded conversations:', newConversations.length);
    
    // Force UI update by creating new array
    this.conversations = [...newConversations];
  }

  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / 60000);
    const hours = Math.floor(diff / 3600000);
    const days = Math.floor(diff / 86400000);

    if (minutes < 1) return '刚刚';
    if (minutes < 60) return `${minutes}分钟前`;
    if (hours < 24) return `${hours}小时前`;
    if (days < 7) return `${days}天前`;

    const month = date.getMonth() + 1;
    const day = date.getDate();
    return `${month}-${day}`;
  }

  toggleSelectConversation(conversationId: string): void {
    if (this.selectedConversations.has(conversationId)) {
      this.selectedConversations.delete(conversationId);
    } else {
      this.selectedConversations.add(conversationId);
    }
    // Force update
    this.selectedConversations = new Set(this.selectedConversations);
  }

  selectAll(): void {
    if (this.selectedConversations.size === this.conversations.length) {
      // Deselect all
      this.selectedConversations = new Set();
    } else {
      // Select all
      this.selectedConversations = new Set(this.conversations.map(c => c.conversationId));
    }
  }

  async deleteSelected(): Promise<void> {
    if (this.selectedConversations.size === 0) {
      promptAction.showToast({ message: '请选择要删除的会话' });
      return;
    }

    // Delete all selected conversations
    for (const conversationId of this.selectedConversations) {
      // 找到对应的会话以获取 otherUserId
      const conversation = this.conversations.find(c => c.conversationId === conversationId);
      const otherUserId = conversation?.otherUserId;
      await MessageManager.deleteConversation(conversationId, otherUserId);
    }

    promptAction.showToast({ 
      message: `已删除 ${this.selectedConversations.size} 个会话` 
    });

    // Reset state
    this.selectedConversations = new Set();
    this.isEditMode = false;
    
    // Reload
    await this.loadConversations();
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async openChat(otherUsername: string, otherUserId?: number, otherNickname?: string): Promise<void> {
    await router.pushUrl({
      url: 'pages/ChatPage',
      params: {
        otherUsername: otherUsername,
        otherUserId: otherUserId || 0,
        otherNickname: otherNickname || otherUsername
      }
    });
  }

  onPageShow(): void {
    console.log('MessagePage: onPageShow called');
    // Reload conversations when page becomes visible
    if (this.currentUsername) {
      this.loadConversations();
    }
  }

  @Builder
  ConversationItem(conversation: IConversation) {
    Row() {
      // Checkbox in edit mode
      if (this.isEditMode) {
        Checkbox()
          .select(this.selectedConversations.has(conversation.conversationId))
          .onChange((value: boolean) => {
            this.toggleSelectConversation(conversation.conversationId);
          })
          .selectedColor(T.accent)
          .margin({ right: 12 })
      }

      // Avatar - 使用默认图标而不是首字母 - 单独处理点击事件
      Stack() {
        // Default avatar (icon.png)
        Image($r('app.media.icon'))
          .width(50)
          .height(50)
          .borderRadius(25)
          .objectFit(ImageFit.Cover)

        // User avatar image (if exists)
        AsyncAvatarImage({ username: conversation.otherUsername })
      }
      .width(50)
      .height(50)
      .gesture(
        TapGesture()
          .onAction(() => {
            console.log('Avatar clicked for user:', conversation.otherUsername);
            if (!this.isEditMode) {
              // Click avatar to view user profile
              console.log('Navigating to UserProfilePage for:', conversation.otherUsername);
              router.pushUrl({
                url: 'pages/UserProfilePage',
                params: {
                  username: conversation.otherUsername
                }
              }).catch((err: Error) => {
                console.log('Navigation error:', err.message);
              });
            }
          })
      )

      // Message info
      Column() {
        Row() {
          Text(conversation.otherNickname || conversation.otherUsername)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(T.text)
            .layoutWeight(1)

          Text(this.formatTime(conversation.lastMessageTime))
            .fontSize(12)
            .fontColor(T.subtle)
        }
        .width('100%')
        .margin({ bottom: 6 })

        Row() {
          Text(conversation.lastMessage)
            .fontSize(14)
            .fontColor(T.muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          if (conversation.unreadCount > 0) {
            Text(conversation.unreadCount > 99 ? '99+' : conversation.unreadCount.toString())
              .fontSize(12)
              .fontColor(Color.White)
              .backgroundColor(T.accent)
              .borderRadius(10)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .constraintSize({ minWidth: 20 })
              .textAlign(TextAlign.Center)
          }
        }
        .width('100%')
      }
      .layoutWeight(1)
      .margin({ left: 12 })
      .alignItems(HorizontalAlign.Start)
      .onClick(() => {
        if (this.isEditMode) {
          this.toggleSelectConversation(conversation.conversationId);
        } else {
          this.openChat(conversation.otherUsername, conversation.otherUserId, conversation.otherNickname);
        }
      })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
    .gesture(
      LongPressGesture({ repeat: false })
        .onAction(() => {
          if (!this.isEditMode) {
            this.isEditMode = true;
            this.toggleSelectConversation(conversation.conversationId);
          }
        })
    )
  }

  build() {
    Column() {
      // Header (reuse pastel style)
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          if (this.isEditMode) {
            Text('取消')
              .fontSize(16)
              .fontColor(T.text)
              .onClick(() => {
                this.isEditMode = false;
                this.selectedConversations = new Set();
              })
              .padding({ left: 16, right: 12 })
          } else {
            Text('消息')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .padding({ left: 16 })
          }

          Blank()

          if (this.isEditMode) {
            Text('全选')
              .fontSize(16)
              .fontColor(T.text)
              .onClick(() => {
                this.selectAll();
              })
              .padding({ left: 12, right: 16 })
          }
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
          [T.background, 0],
          [T.background, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // Conversations List
      if (this.isLoading) {
        Column() {
          Text('加载中...')
            .fontSize(16)
            .fontColor(Color.Gray)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (!this.currentUsername) {
        Column() {
          Text('请先登录')
            .fontSize(16)
            .fontColor(Color.Gray)
            .margin({ bottom: 16 })

          Button('去登录')
            .fontSize(14)
            .onClick(() => {
              router.pushUrl({ url: 'pages/LoginPage' });
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.conversations.length === 0) {
        Column() {
          Image($r('app.media.ic_tab_message'))
            .width(80)
            .height(80)
            .opacity(0.18)
            .fillColor(T.accent)
            .margin({ bottom: 16 })

          Text('暂无消息')
            .fontSize(16)
            .fontColor(T.subtle)
            .margin({ bottom: 8 })

          Text('去找找好友聊聊天吧~')
            .fontSize(14)
            .fontColor('#AAAAAA')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List({ space: 1 }) {
          ForEach(this.conversations, (conversation: IConversation) => {
            ListItem() {
              this.ConversationItem(conversation)
            }
          }, (conversation: IConversation) => `${conversation.conversationId}_${conversation.unreadCount}_${conversation.lastMessageTime}`)
        }
        .layoutWeight(1)
        .backgroundColor(T.background)
        .divider({ strokeWidth: 1, color: T.border })
      }

      // Delete button in edit mode
      if (this.isEditMode) {
        Button('删除')
          .width('90%')
          .height(50)
          .backgroundColor(this.selectedConversations.size > 0 ? T.accent : T.border)
          .enabled(this.selectedConversations.size > 0)
          .fontSize(16)
          .fontColor(Color.White)
          .margin({ top: 10, bottom: 10 })
          .onClick(() => {
            this.deleteSelected();
          })
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}

@Component
struct AsyncAvatarImage {
  @Prop username: string;
  @State avatarUrl: string = '';

  async aboutToAppear(): Promise<void> {
    const userInfo = await UserManager.getUserInfo(this.username);
    if (userInfo && userInfo.avatar) {
      this.avatarUrl = userInfo.avatar;
    }
  }

  build() {
    if (this.avatarUrl) {
      Image(this.avatarUrl)
        .width(50)
        .height(50)
        .borderRadius(25)
        .objectFit(ImageFit.Cover)
    }
  }
}
