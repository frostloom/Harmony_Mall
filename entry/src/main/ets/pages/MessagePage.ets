
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { MessageManager } from '../common/utils/MessageManager';
import { UserManager } from '../common/utils/UserManager';
import { IConversation } from '../common/bean/Conversation';

@Entry
@Component
export struct MessagePage {
  @State conversations: IConversation[] = [];
  @State currentUsername: string = '';
  @State isLoading: boolean = true;

  async aboutToAppear(): Promise<void> {
    // Get current user
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      await this.loadConversations();
    }
    this.isLoading = false;
  }

  async loadConversations(): Promise<void> {
    this.conversations = await MessageManager.getConversations(this.currentUsername);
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

  openChat(otherUsername: string): void {
    router.pushUrl({
      url: 'pages/ChatPage',
      params: {
        otherUsername: otherUsername
      }
    });
  }

  @Builder
  ConversationItem(conversation: IConversation) {
    Row() {
      // Avatar
      Column() {
        Text(conversation.otherUsername.charAt(0).toUpperCase())
          .fontSize(20)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Bold)
      }
      .width(50)
      .height(50)
      .backgroundColor('#007DFF')
      .borderRadius(25)
      .justifyContent(FlexAlign.Center)

      // Message info
      Column() {
        Row() {
          Text(conversation.otherUsername)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')
            .layoutWeight(1)

          Text(this.formatTime(conversation.lastMessageTime))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')
        .margin({ bottom: 6 })

        Row() {
          Text(conversation.lastMessage)
            .fontSize(14)
            .fontColor('#666666')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          if (conversation.unreadCount > 0) {
            Text(conversation.unreadCount > 99 ? '99+' : conversation.unreadCount.toString())
              .fontSize(12)
              .fontColor(Color.White)
              .backgroundColor(Color.Red)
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
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .onClick(() => {
      this.openChat(conversation.otherUsername);
    })
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('消息')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .backgroundColor('#FFFFFF')
      .padding({ left: 16 })
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)', offsetY: 2 })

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
            .opacity(0.3)
            .margin({ bottom: 16 })

          Text('暂无消息')
            .fontSize(16)
            .fontColor(Color.Gray)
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
          }, (conversation: IConversation) => conversation.conversationId)
        }
        .layoutWeight(1)
        .backgroundColor('#F5F5F5')
        .divider({ strokeWidth: 1, color: '#F0F0F0' })
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F1F3F5')
  }
}
