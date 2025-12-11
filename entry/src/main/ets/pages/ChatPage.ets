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

@Entry
@Component
export struct ChatPage {
  @State otherUsername: string = '';
  @State currentUsername: string = '';
  @State messages: IMessage[] = [];
  @State inputMessage: string = '';
  @State conversationId: string = '';
  @State otherUserAvatar: string = '';
  
  private scroller: Scroller = new Scroller();

  async aboutToAppear(): Promise<void> {
    // Get parameters
    const params = router.getParams() as Record<string, Object>;
    if (params && params.otherUsername) {
      this.otherUsername = params.otherUsername as string;
    }

    // Get current user
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
    }

    // Load other user's avatar
    const otherUserInfo = await UserManager.getUserInfo(this.otherUsername);
    if (otherUserInfo?.avatar) {
      this.otherUserAvatar = otherUserInfo.avatar;
    }

    // Generate conversation ID
    this.conversationId = Message.generateConversationId(this.currentUsername, this.otherUsername);

    // Load messages
    await this.loadMessages();

    // Mark as read
    await MessageManager.markConversationAsRead(this.conversationId, this.currentUsername);
  }

  async loadMessages(): Promise<void> {
    this.messages = await MessageManager.getConversationMessages(this.conversationId);
    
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
      this.inputMessage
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

  @Builder
  MessageBubble(message: IMessage) {
    Row() {
      if (message.senderUsername === this.currentUsername) {
        Blank()
      }

      Column() {
        // Username (only for received messages)
        if (message.senderUsername !== this.currentUsername) {
          Text(message.senderUsername)
            .fontSize(12)
            .fontColor('#999999')
            .margin({ bottom: 4 })
        }

        // Message bubble
        Text(message.content)
          .fontSize(16)
          .fontColor(message.senderUsername === this.currentUsername ? Color.White : '#333333')
          .padding(12)
          .backgroundColor(message.senderUsername === this.currentUsername ? '#007DFF' : '#F0F0F0')
          .borderRadius(8)

        // Time
        Text(this.formatTime(message.timestamp))
          .fontSize(10)
          .fontColor('#AAAAAA')
          .margin({ top: 4 })
      }
      .alignItems(message.senderUsername === this.currentUsername ? HorizontalAlign.End : HorizontalAlign.Start)

      if (message.senderUsername !== this.currentUsername) {
        Blank()
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .justifyContent(message.senderUsername === this.currentUsername ? FlexAlign.End : FlexAlign.Start)
  }

  build() {
    Column() {
      // Navigation bar
      Row() {
        Text('←')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            // Trigger message list refresh when going back
            const currentFlag = AppStorage.get<number>('messagePageRefresh') || 0;
            AppStorage.set<number>('messagePageRefresh', currentFlag + 1);
            router.back();
          })
          .margin({ left: 8 })

        // Avatar and username
        Row() {
          // Avatar - 使用默认图标而不是首字母
          if (this.otherUserAvatar) {
            Image(this.otherUserAvatar)
              .width(36)
              .height(36)
              .borderRadius(18)
              .objectFit(ImageFit.Cover)
              .margin({ right: 8 })
              .gesture(
                TapGesture()
                  .onAction(() => {
                    console.log('Avatar clicked in ChatPage for:', this.otherUsername);
                    router.pushUrl({
                      url: 'pages/UserProfilePage',
                      params: {
                        username: this.otherUsername
                      }
                    }).catch((err: Error) => {
                      console.log('Navigation error:', err.message);
                    });
                  })
              )
          } else {
            Image($r('app.media.ic_tab_message'))
              .width(36)
              .height(36)
              .fillColor('#FFFFFF')
              .objectFit(ImageFit.Contain)
              .margin({ right: 8 })
              .gesture(
                TapGesture()
                  .onAction(() => {
                    console.log('Avatar (default) clicked in ChatPage for:', this.otherUsername);
                    router.pushUrl({
                      url: 'pages/UserProfilePage',
                      params: {
                        username: this.otherUsername
                      }
                    }).catch((err: Error) => {
                      console.log('Navigation error:', err.message);
                    });
                  })
              )
          }

          Text(this.otherUsername)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
        }
        .layoutWeight(1)
      }
      .width('100%')
      .height(56)
      .backgroundColor($r('app.color.focus_color'))
      .alignItems(VerticalAlign.Center)

      // Messages area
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
            ForEach(this.messages, (message: IMessage) => {
              this.MessageBubble(message)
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
      .backgroundColor('#F5F5F5')
      .align(Alignment.Top)

      // Input area
      Row() {
        TextInput({ placeholder: '说点什么...', text: this.inputMessage })
          .layoutWeight(1)
          .height(40)
          .backgroundColor(Color.White)
          .borderRadius(20)
          .padding({ left: 16, right: 16 })
          .onChange((value: string) => {
            this.inputMessage = value;
          })
          .onSubmit(() => {
            this.sendMessage();
          })

        Button('发送')
          .fontSize(14)
          .height(40)
          .backgroundColor($r('app.color.focus_color'))
          .margin({ left: 12 })
          .onClick(() => {
            this.sendMessage();
          })
      }
      .width('100%')
      .padding(12)
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#10000000', offsetY: -2 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
