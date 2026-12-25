import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ConversationMessage, CustomerExtrasApi } from '../common/network/MarketApi';
import { AiApi } from '../common/network/AiApi';

@Entry
@Component
struct ConversationChatPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State conversationId: number = 0;
  @State productName: string = '';
  @State shopName: string = '';
  @State messages: ConversationMessage[] = [];
  @State inputText: string = '';
  @State loading: boolean = true;
  @State sending: boolean = false;
  @State error: string = '';
  private me: string = '';
  private timer: number = -1;
  private scroller: Scroller = new Scroller();
  private lastCount: number = -1;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.conversationId = (params['conversationId'] as number) || 0;
      this.productName = (params['productName'] as string) || '';
      this.shopName = (params['shopName'] as string) || '';
    }
    this.init();
  }

  aboutToDisappear(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private async init(): Promise<void> {
    try {
      this.me = await AiApi.meSubject();
    } catch (_) {}
    await this.load(true);
    this.timer = setInterval(() => { this.load(false); }, 3000);
  }

  private async load(showLoading: boolean): Promise<void> {
    if (this.conversationId <= 0) {
      this.loading = false;
      this.error = '会话不存在';
      return;
    }
    if (showLoading) this.loading = true;
    try {
      const list = await CustomerExtrasApi.conversationMessages(this.conversationId);
      this.error = '';
      if (list.length !== this.lastCount) {
        this.messages = list;
        this.lastCount = list.length;
        if (list.length > 0) {
          const last = list[list.length - 1];
          CustomerExtrasApi.markRead(this.conversationId, last.sequence).catch(() => {});
        }
        setTimeout(() => { this.scroller.scrollEdge(Edge.Bottom); }, 80);
      }
    } catch (err) {
      if (showLoading || this.messages.length === 0) {
        this.error = (err as Error).message || '聊天记录暂未加载，请重试';
      }
    } finally {
      if (showLoading) this.loading = false;
    }
  }

  private async send(): Promise<void> {
    const text = this.inputText.trim();
    if (text.length === 0 || this.sending) return;
    this.sending = true;
    this.error = '';
    try {
      const sent = await CustomerExtrasApi.sendMessage(this.conversationId, text);
      this.inputText = '';
      const next = this.messages.slice();
      next.push(sent);
      this.messages = next;
      this.lastCount = next.length;
      CustomerExtrasApi.markRead(this.conversationId, sent.sequence).catch(() => {});
      setTimeout(() => { this.scroller.scrollEdge(Edge.Bottom); }, 80);
    } catch (err) {
      this.error = (err as Error).message || '消息发送失败，请重试';
    } finally {
      this.sending = false;
    }
  }

  private isMine(message: ConversationMessage): boolean {
    return this.me.length > 0 && message.sender === this.me;
  }

  private timeLabel(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return value;
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return hour + ':' + minute;
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text(this.shopName.length > 0 ? this.shopName : '商家咨询').fontSize(this.careMode ? 23 : 19)
          .fontWeight(FontWeight.Bold).fontColor(T.text).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.productName.length > 0) {
          Text('咨询商品：' + this.productName).fontSize(this.careMode ? 15 : 11).fontColor(T.muted)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('刷新', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 12)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10).padding({ left: 12, right: 12 })
        .onClick(() => this.load(false))
    }.width('100%').padding({ left: 8, right: 12, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载聊天记录…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        if (this.error.length > 0) {
          Text(this.error).fontSize(this.careMode ? 16 : 13).fontColor(T.accent).width('100%')
            .padding(10).backgroundColor(T.accentSoft).borderRadius(10).margin({ left: 14, right: 14, top: 8 })
        }
        if (this.messages.length === 0) {
          Column({ space: 10 }) {
            Image($r('app.media.orange_ui_message')).width(60).height(60).opacity(0.6)
            Text('发送第一条消息，向商家咨询商品细节').fontSize(this.careMode ? 18 : 15).fontColor(T.muted)
              .textAlign(TextAlign.Center)
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).padding({ left: 24, right: 24 })
        } else {
          List({ space: 12, scroller: this.scroller }) {
            ForEach(this.messages, (message: ConversationMessage) => {
              ListItem() {
                Column({ space: 4 }) {
                  if (this.isMine(message)) {
                    Row() {
                      Blank()
                      Text(message.body).fontSize(this.careMode ? 18 : 15).fontColor(T.text).padding(12)
                        .backgroundColor(T.accentSoft).borderRadius({ topLeft: 16, topRight: 4, bottomLeft: 16, bottomRight: 16 })
                        .constraintSize({ maxWidth: '82%' })
                    }.width('100%')
                  } else {
                    Row({ space: 8 }) {
                      Image($r('app.media.orange_ui_message')).width(32).height(32).padding(5)
                        .backgroundColor(T.white).borderRadius(12)
                      Text(message.body).fontSize(this.careMode ? 18 : 15).fontColor(T.text).padding(12)
                        .backgroundColor(T.white).borderRadius({ topLeft: 4, topRight: 16, bottomLeft: 16, bottomRight: 16 })
                        .constraintSize({ maxWidth: '78%' })
                      Blank()
                    }.width('100%').alignItems(VerticalAlign.Top)
                  }
                  Text(this.timeLabel(message.createdAt)).fontSize(this.careMode ? 13 : 10).fontColor(T.subtle)
                    .width('100%').textAlign(this.isMine(message) ? TextAlign.End : TextAlign.Start)
                }.width('100%')
              }
            }, (message: ConversationMessage) => message.messageId.toString())
          }.width('100%').layoutWeight(1).padding({ left: 14, right: 14, top: 10 }).scrollBar(BarState.Off)
        }
        Row({ space: 8 }) {
          TextInput({ text: this.inputText, placeholder: '输入消息，咨询商品或订单' })
            .layoutWeight(1).height(46).fontSize(this.careMode ? 18 : 15).backgroundColor(T.background)
            .borderRadius(23).padding({ left: 16, right: 16 })
            .onChange((value: string) => { this.inputText = value; })
            .onSubmit(() => { this.send(); })
          Button(this.sending ? '…' : '发送', { type: ButtonType.Normal }).height(46).width(64)
            .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Medium).fontColor(T.white).backgroundColor(T.accent)
            .borderRadius(23).enabled(!this.sending).onClick(() => this.send())
        }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(T.white).border({ width: { top: 0.5 }, color: T.border })
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.getUIContext().px2vp(this.bottomInset) })
  }
}
