import { Theme as T } from '../common/constants/Theme';
/**
 * Chat page for one-on-one conversation.
 */

import router from '@ohos.router';
import { MessageManager } from '../common/utils/MessageManager';
import { UserManager } from '../common/utils/UserManager';
import { IMessage } from '../common/bean/Message';
import Message from '../common/bean/Message';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Consts } from '../common/constants/CommonConstants';
import { AuthApi } from '../common/network/ApiService';

@Entry
@Component
export struct ChatPage {
  @State otherUsername: string = '';
  @State otherNickname: string = '';
  @State otherUserId: number = 0;
  @State currentUsername: string = '';
  @State messages: IMessage[] = [];
  @State inputMessage: string = '';
  @State conversationId: string = '';
  @State otherUserAvatar: string = '';
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  
  private scroller: Scroller = new Scroller();
  private refreshTimer: number = -1;  // 实时刷新定时器
  private lastMessageCount: number = 0;  // 记录消息数量，用于判断是否有新消息

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    // Get parameters
    const params = router.getParams() as Record<string, Object>;
    if (params && params.otherUsername) {
      this.otherUsername = params.otherUsername as string;
    }
    if (params && params.otherUserId) {
      this.otherUserId = params.otherUserId as number;
    }
    if (params && params.otherNickname) {
      this.otherNickname = params.otherNickname as string;
    }

    // Get current user
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
    }

    // Load other user's info from server (includes ID, avatar and nickname)
    if (this.otherUserId === 0 || !this.otherNickname) {
      try {
        const response = await AuthApi.getUserByUsername(this.otherUsername);
        if (response.code === 200 && response.data) {
          this.otherUserId = response.data.id;
          if (response.data.avatar) {
            this.otherUserAvatar = response.data.avatar;
          }
          if (response.data.nickname && !this.otherNickname) {
            this.otherNickname = response.data.nickname;
          }
        }
      } catch (err) {
        console.error('ChatPage: Failed to get other user info from server');
      }
    }

    // 如果还没有昵称，默认使用用户名
    if (!this.otherNickname) {
      this.otherNickname = this.otherUsername;
    }

    // Fallback to local for avatar
    if (!this.otherUserAvatar) {
      const otherUserInfo = await UserManager.getUserInfo(this.otherUsername);
      if (otherUserInfo?.avatar) {
        this.otherUserAvatar = otherUserInfo.avatar;
      }
    }

    // Generate conversation ID
    this.conversationId = Message.generateConversationId(this.currentUsername, this.otherUsername);

    // Load messages
    await this.loadMessages();

    // Mark as read
    await MessageManager.markConversationAsRead(this.conversationId, this.currentUsername);
    
    // 启动实时刷新定时器（每2秒检查新消息）
    this.startAutoRefresh();
  }

  aboutToDisappear(): void {
    // 离开页面时停止刷新
    this.stopAutoRefresh();
  }

  private startAutoRefresh(): void {
    this.refreshTimer = setInterval(async () => {
      await this.refreshMessages();
    }, 2000);
  }

  private stopAutoRefresh(): void {
    if (this.refreshTimer !== -1) {
      clearInterval(this.refreshTimer);
      this.refreshTimer = -1;
    }
  }

  private async refreshMessages(): Promise<void> {
    const newMessages = await MessageManager.getMessagesWithUser(
      this.otherUserId,
      this.currentUsername,
      this.otherUsername
    );
    
    // 只有消息数量变化时才更新并滚动
    if (newMessages.length !== this.lastMessageCount) {
      this.messages = newMessages;
      this.lastMessageCount = newMessages.length;
      
      // 滚动到底部显示新消息
      setTimeout(() => {
        this.scroller.scrollEdge(Edge.Bottom);
      }, 100);
      
      // 标记已读
      await MessageManager.markConversationAsRead(this.conversationId, this.currentUsername);
    }
  }

  async loadMessages(): Promise<void> {
    // 使用新方法，优先从服务器获取
    this.messages = await MessageManager.getMessagesWithUser(
      this.otherUserId, 
      this.currentUsername, 
      this.otherUsername
    );
    this.lastMessageCount = this.messages.length;
    
    // Scroll to bottom after messages loaded
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 100);
  }

  async sendMessage(): Promise<void> {
    if (!this.inputMessage.trim()) {
      promptAction.showToast({ message: '请输入消息内容' });
      return;
    }

    if (!this.currentUsername) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }

    const success = await MessageManager.sendMessage(
      this.currentUsername,
      this.otherUsername,
      this.inputMessage,
      this.otherUserId  // 传递用户ID以使用服务端发送
    );

    if (success) {
      this.inputMessage = '';
      await this.loadMessages();
    } else {
      promptAction.showToast({ message: '发送失败' });
    }
  }

  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / 60000);
    const hours = Math.floor(diff / 3600000);

    if (minutes < 1) return '刚刚';
    if (minutes < 60) return `${minutes}分钟前`;
    if (hours < 24) {
      const h = date.getHours();
      const m = date.getMinutes().toString().padStart(2, '0');
      return `${h}:${m}`;
    }

    const month = date.getMonth() + 1;
    const day = date.getDate();
    const h = date.getHours();
    const m = date.getMinutes().toString().padStart(2, '0');
    return `${month}-${day} ${h}:${m}`;
  }

  private isMine(message: IMessage): boolean {
    return message.senderUsername === this.currentUsername;
  }

  // 判断是否需要显示发送者名字（连续同一人发送的消息只显示第一条的名字）
  private shouldShowSenderName(message: IMessage, index: number): boolean {
    // 自己的消息不显示名字
    if (this.isMine(message)) {
      return false;
    }
    // 私聊不需要显示名字（标题栏已经显示了）
    return false;
  }

  @Builder
  MessageBubble(message: IMessage, index: number) {
    Row() {
      if (this.isMine(message)) {
        Blank()
      }

      Column() {
        // Message bubble
        Text(message.content)
          .fontSize(15)
          .fontColor(this.isMine(message) ? Color.White : '#444444')
          .padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .backgroundColor(this.isMine(message) ? T.accent : T.accentSoft)
          .borderRadius(14)
          .shadow({ color: 'rgba(0,0,0,0.04)', radius: 8, offsetY: 4 })

        // Time
        Text(this.formatTime(message.timestamp))
          .fontSize(10)
          .fontColor('#AAAAAA')
          .margin({ top: 4 })
      }
      .alignItems(this.isMine(message) ? HorizontalAlign.End : HorizontalAlign.Start)

      if (!this.isMine(message)) {
        Blank()
      }
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .justifyContent(this.isMine(message) ? FlexAlign.End : FlexAlign.Start)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // 主内容区域
      Column() {
        // 占位：为固定导航栏留出空间
        Blank().height(this.getSafeTop() + 64)

        // Messages area - 消息列表区域
        Scroll(this.scroller) {
          Column() {
            if (this.messages.length === 0) {
              Column() {
                Text('暂无消息')
                  .fontSize(16)
                  .fontColor('#AAAAAA')
                  .margin({ top: 100 })
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            } else {
              ForEach(this.messages, (message: IMessage, index: number) => {
                this.MessageBubble(message, index)
              }, (message: IMessage) => message.id)
            }

            // Extra space at bottom
            Row()
              .height(20)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .backgroundColor(T.background)
        .align(Alignment.Top)
        .onAreaChange(() => {
          // 键盘弹出/收起时自动滚动到底部
          setTimeout(() => {
            this.scroller.scrollEdge(Edge.Bottom);
          }, 100);
        })

        // Input area - 输入区域
        Row() {
          TextInput({ placeholder: '说点什么...', text: this.inputMessage })
            .layoutWeight(1)
            .height(40)
            .backgroundColor(T.background)
            .borderRadius(20)
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => {
              this.inputMessage = value;
            })
            .onSubmit(() => {
              this.sendMessage();
            })
            .onFocus(() => {
              // 获取焦点时滚动到底部
              setTimeout(() => {
                this.scroller.scrollEdge(Edge.Bottom);
              }, 200);
            })

          Button('发送')
            .fontSize(14)
            .height(40)
            .backgroundColor(T.accent)
            .fontColor(Color.White)
            .margin({ left: 12 })
            .onClick(() => {
              this.sendMessage();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 12, bottom: 12 })
        .backgroundColor(Color.White)
        .shadow({ radius: 8, color: '#10000000', offsetY: -2 })
      }
      .width('100%')
      .height('100%')

      // Navigation bar - 固定在顶部（使用绝对定位）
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
            .onClick(async () => {
              // 先标记消息已读
              if (this.conversationId && this.currentUsername) {
                await MessageManager.markConversationAsRead(this.conversationId, this.currentUsername);
              }
              // 再触发刷新
              const currentFlag = AppStorage.get<number>('messagePageRefresh') || 0;
              AppStorage.set<number>('messagePageRefresh', currentFlag + 1);
              router.back();
            })
            .margin({ left: 8 })

          // Avatar and username
          Row() {
            if (this.otherUserAvatar) {
              Image(this.otherUserAvatar)
                .width(36)
                .height(36)
                .borderRadius(18)
                .objectFit(ImageFit.Cover)
                .margin({ right: 8 })
            } else {
              Image($r('app.media.icon'))
                .width(36)
                .height(36)
                .borderRadius(18)
                .objectFit(ImageFit.Cover)
                .margin({ right: 8 })
            }

            Text(this.otherNickname || this.otherUsername)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
          }
          .layoutWeight(1)
        }
        .width('100%')
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ bottom: 12 })
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          [T.background, 0],
          [T.background, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })
      .position({ x: 0, y: 0 })
      .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    }
    .width('100%')
    .height('100%')
    .backgroundColor(T.background)
  }
}

