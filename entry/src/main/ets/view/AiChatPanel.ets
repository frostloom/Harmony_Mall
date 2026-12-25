import { Theme as T } from '../common/constants/Theme';
import { AIService, ChatMessage, PendingActionCard } from '../viewmodel/AIChatModel';
import { IProductItem } from '../viewmodel/ProductItem';
import { CartManager } from '../common/utils/CartManager';

/**
 * Shared AI customer service chat body.
 * Reuses my-market's /ai/assistant/chat pipeline (JEV intent pre-check, tool loop,
 * pending-action confirmation) through AIService, so both the full page and the
 * global floating dialog stay on the same logic.
 */
@Component
export struct AiChatPanel {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop compact: boolean = false;
  @Prop showHeader: boolean = false;
  @Prop showFullAction: boolean = true;
  @Prop headerTopInset: number = 0;
  @Prop extraLabel: string = '';
  onClose: () => void = (): void => {};
  onOpenFull: () => void = (): void => {};
  onExtra: () => void = (): void => {};
  onOpenProduct: (item: IProductItem) => void = (_item: IProductItem): void => {};
  @State messages: ChatMessage[] = [{
    content: '您好，我是好物商城小奶客服。可以帮您挑好物、查订单、用优惠券，也能协助申请售后。',
    isUser: false
  }];
  @State inputText: string = '';
  @State thinking: boolean = false;
  @State resolvingActionId: string = '';
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const initPrompt = AppStorage.Get<string>('ai_init_prompt');
    if (initPrompt && initPrompt.length > 0) {
      this.inputText = initPrompt;
      setTimeout(() => {
        const prompt = this.inputText;
        AppStorage.SetOrCreate('ai_init_prompt', '');
        this.send(prompt);
      }, 120);
    }
  }

  private quickPrompts(): string[] {
    return ['推荐一款适合送礼的耳机', '查一下我的订单', '有哪些优惠券可以用', '怎么申请售后'];
  }

  private bodySize(): number {
    if (this.careMode) return 18;
    return this.compact ? 14 : 15;
  }

  private titleSize(): number {
    if (this.careMode) return 19;
    return this.compact ? 16 : 17;
  }

  private async send(text: string): Promise<void> {
    const content = text.trim();
    if (content.length === 0 || this.thinking) return;
    this.messages.push({ content: content, isUser: true });
    this.inputText = '';
    this.thinking = true;
    setTimeout(() => { this.scroller.scrollEdge(Edge.Bottom); }, 60);
    try {
      const reply = await AIService.sendMessage(content);
      this.messages.push(reply);
    } catch (_) {
      this.messages.push({ content: '网络不太稳定，请稍后再试。', isUser: false });
    } finally {
      this.thinking = false;
      setTimeout(() => { this.scroller.scrollEdge(Edge.Bottom); }, 60);
    }
  }

  private async resolve(messageIndex: number, action: PendingActionCard, decision: string): Promise<void> {
    if (this.resolvingActionId.length > 0) return;
    const message = this.messages[messageIndex];
    if (!message) return;
    this.resolvingActionId = action.actionId;
    try {
      const reply = await AIService.resolveAction(message.pendingSessionId || '', action.actionId, decision);
      const updated: ChatMessage = {
        content: message.content,
        isUser: false,
        recommendations: message.recommendations,
        pendingActions: [],
        pendingSessionId: message.pendingSessionId
      };
      this.messages.splice(messageIndex, 1, updated);
      this.messages.push({ content: reply, isUser: false });
      if (decision === 'confirm') {
        if (action.tool.indexOf('cart') >= 0 || action.tool.indexOf('after_sale') < 0) {
          await CartManager.loadFromServer();
        }
        this.getUIContext().getPromptAction().showToast({
          message: action.tool.indexOf('cart') >= 0 ? '已加入购物车' : '操作已完成'
        });
      } else {
        this.getUIContext().getPromptAction().showToast({ message: '已取消' });
      }
      setTimeout(() => { this.scroller.scrollEdge(Edge.Bottom); }, 60);
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '操作失败，请重试' });
    } finally {
      this.resolvingActionId = '';
    }
  }

  private async addToCart(item: IProductItem): Promise<void> {
    const ok = await CartManager.addToCart(item, 1,
      item.colors && item.colors.length > 0 ? item.colors[0] : '',
      item.capacities && item.capacities.length > 0 ? item.capacities[0] : '');
    this.getUIContext().getPromptAction().showToast({ message: ok ? '已加入购物车' : '加入购物车失败，请重试' });
  }

  private reset(): void {
    AIService.resetSession();
    this.messages = [{
      content: '已开启新会话。想挑点什么，或者需要订单与售后帮助？',
      isUser: false
    }];
    this.inputText = '';
    this.thinking = false;
    this.resolvingActionId = '';
  }

  @Builder
  private chatHeader() {
    Row({ space: 8 }) {
      Image($r('app.media.haowu_brand_mark')).width(34).height(34).borderRadius(17)
        .backgroundColor(T.white).padding(2).objectFit(ImageFit.Contain)
      Column({ space: 1 }) {
        Row({ space: 6 }) {
          Text('小奶客服').fontSize(this.careMode ? 22 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text('在线').fontSize(this.careMode ? 14 : 10).fontColor(T.accent)
            .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(T.accentSoft).borderRadius(8)
        }.alignItems(VerticalAlign.Center)
        if (!this.compact) {
          Text('选品 · 订单 · 优惠 · 售后').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('新会话', { type: ButtonType.Normal }).height(34).fontSize(this.careMode ? 15 : 12)
        .fontColor(T.text).backgroundColor(T.background).borderRadius(10).padding({ left: 9, right: 9 })
        .onClick(() => this.reset())
      if (this.extraLabel.length > 0) {
        Button(this.extraLabel, { type: ButtonType.Normal }).height(34).fontSize(this.careMode ? 15 : 12)
          .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10).padding({ left: 9, right: 9 })
          .onClick(() => this.onExtra())
      }
      if (this.showFullAction) {
        Button('全屏', { type: ButtonType.Normal }).height(34).fontSize(this.careMode ? 15 : 12)
          .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10).padding({ left: 9, right: 9 })
          .onClick(() => this.onOpenFull())
      }
      Button('✕', { type: ButtonType.Normal }).width(34).height(34).padding(0)
        .fontSize(this.careMode ? 17 : 14).fontColor(T.muted).backgroundColor(T.white).borderRadius(17)
        .accessibilityText('关闭小奶客服').onClick(() => this.onClose())
    }.width('100%')
      .padding({ left: 12, right: 10, top: this.getUIContext().px2vp(this.headerTopInset || 0) + 10, bottom: 10 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(T.header).border({ width: { bottom: 0.5 }, color: T.border })
  }

  @Builder
  private quickChip(label: string) {
    Button(label, { type: ButtonType.Normal }).height(this.compact ? 34 : 38).fontSize(this.careMode ? 17 : 13)
      .fontColor(T.heroText).backgroundColor(T.hero).borderRadius(14).padding({ left: 12, right: 12 })
      .enabled(!this.thinking).onClick(() => { this.send(label); })
  }

  @Builder
  private recommendationCard(item: IProductItem) {
    Row({ space: 10 }) {
      Image(item.image_url).width(this.compact ? 46 : 54).height(this.compact ? 46 : 54)
        .objectFit(ImageFit.Cover).borderRadius(12).backgroundColor(T.photo)
      Column({ space: 3 }) {
        Text(item.name).fontSize(this.careMode ? 17 : (this.compact ? 13 : 14)).fontWeight(FontWeight.Medium)
          .fontColor(T.text).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Text(item.price).fontSize(this.careMode ? 18 : (this.compact ? 14 : 15)).fontWeight(FontWeight.Bold)
          .fontColor(T.accent)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).onClick(() => this.onOpenProduct(item))
      Button('加入购物车', { type: ButtonType.Normal }).height(this.compact ? 32 : 36)
        .fontSize(this.careMode ? 15 : (this.compact ? 11 : 12))
        .fontColor(T.white).backgroundColor(T.accent).borderRadius(10).padding({ left: 10, right: 10 })
        .onClick(() => { this.addToCart(item); })
    }.width('100%').padding(this.compact ? 8 : 10).backgroundColor(T.white).borderRadius(14)
      .border({ width: 0.5, color: T.border })
  }

  @Builder
  private pendingCard(messageIndex: number, action: PendingActionCard) {
    Column({ space: 8 }) {
      Text(action.displayName || '待确认操作').fontSize(this.careMode ? 17 : (this.compact ? 13 : 14))
        .fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text(action.preview).fontSize(this.careMode ? 16 : (this.compact ? 12 : 13)).fontColor(T.muted)
        .width('100%').lineHeight(this.careMode ? 24 : (this.compact ? 18 : 19))
      Row({ space: 10 }) {
        Button('取消', { type: ButtonType.Normal }).layoutWeight(1).height(this.compact ? 36 : 40)
          .fontSize(this.careMode ? 17 : (this.compact ? 13 : 14))
          .fontColor(T.text).backgroundColor(T.background).borderRadius(12)
          .enabled(this.resolvingActionId.length === 0)
          .onClick(() => { this.resolve(messageIndex, action, 'cancel'); })
        Button(this.resolvingActionId === action.actionId ? '处理中…' : '确认', { type: ButtonType.Normal })
          .layoutWeight(1).height(this.compact ? 36 : 40)
          .fontSize(this.careMode ? 17 : (this.compact ? 13 : 14))
          .fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
          .enabled(this.resolvingActionId.length === 0)
          .onClick(() => { this.resolve(messageIndex, action, 'confirm'); })
      }.width('100%')
    }.width('100%').padding(this.compact ? 10 : 12).backgroundColor(T.white).borderRadius(14)
      .border({ width: 1, color: '#F0D5C1' })
  }

  @Builder
  private messageRow(message: ChatMessage, messageIndex: number) {
    Column({ space: 8 }) {
      if (message.isUser) {
        Row() {
          Blank()
          Text(message.content).fontSize(this.bodySize()).fontColor(T.text).padding(this.compact ? 10 : 12)
            .backgroundColor(T.accentSoft).borderRadius({ topLeft: 16, topRight: 4, bottomLeft: 16, bottomRight: 16 })
            .constraintSize({ maxWidth: '82%' })
        }.width('100%')
      } else {
        Row({ space: 8 }) {
          Image($r('app.media.haowu_brand_mark')).width(this.compact ? 30 : 34).height(this.compact ? 30 : 34)
            .borderRadius(17).backgroundColor(T.white).padding(2).objectFit(ImageFit.Contain)
          Column({ space: 8 }) {
            Text(message.content).fontSize(this.bodySize()).fontColor(T.text).padding(this.compact ? 10 : 12)
              .backgroundColor(T.white).borderRadius({ topLeft: 4, topRight: 16, bottomLeft: 16, bottomRight: 16 })
              .width('100%').lineHeight(this.careMode ? 27 : (this.compact ? 20 : 22))
            if (message.pendingActions && message.pendingActions.length > 0) {
              ForEach(message.pendingActions, (action: PendingActionCard) => {
                this.pendingCard(messageIndex, action)
              }, (action: PendingActionCard) => action.actionId)
            }
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%').alignItems(VerticalAlign.Top)
        if (message.recommendations && message.recommendations.length > 0) {
          Column({ space: 8 }) {
            ForEach(message.recommendations, (item: IProductItem) => {
              this.recommendationCard(item)
            }, (item: IProductItem) => item.id || item.name)
          }.width('100%').padding({ left: this.compact ? 34 : 40 })
        }
      }
    }.width('100%')
  }

  build() {
    Column() {
      if (this.showHeader) {
        this.chatHeader()
      }
      List({ space: this.compact ? 10 : 12, scroller: this.scroller }) {
        ForEach(this.messages, (message: ChatMessage, messageIndex: number) => {
          ListItem() { this.messageRow(message, messageIndex) }
        }, (message: ChatMessage, messageIndex: number) => messageIndex.toString() + message.content.length.toString() +
          (message.pendingActions ? message.pendingActions.length.toString() : '0'))
        if (this.thinking) {
          ListItem() {
            Row({ space: 8 }) {
              Image($r('app.media.haowu_brand_mark')).width(this.compact ? 30 : 34).height(this.compact ? 30 : 34)
                .borderRadius(17).backgroundColor(T.white).padding(2).objectFit(ImageFit.Contain)
              Text('小奶客服正在思考…').fontSize(this.careMode ? 17 : (this.compact ? 13 : 14)).fontColor(T.muted)
                .padding(this.compact ? 10 : 12).backgroundColor(T.white).borderRadius(14)
            }.width('100%')
          }
        }
        ListItem() {
          Column({ space: 8 }) {
            Text('猜你想问').fontSize(this.careMode ? 16 : 12).fontColor(T.subtle).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.quickPrompts(), (prompt: string) => {
                Row() { this.quickChip(prompt) }.margin({ right: 8, bottom: 8 })
              }, (prompt: string) => prompt)
            }.width('100%')
          }.width('100%').padding({ top: 4, bottom: 8 })
        }
      }.width('100%').layoutWeight(1).padding({ left: this.compact ? 10 : 14, right: this.compact ? 10 : 14, top: 10 })
        .scrollBar(BarState.Off)
      Row({ space: 8 }) {
        TextInput({ text: this.inputText, placeholder: '想买点什么？也可以问订单和售后' })
          .layoutWeight(1).height(this.compact ? 42 : 46).fontSize(this.bodySize()).backgroundColor(T.background)
          .borderRadius(this.compact ? 21 : 23).padding({ left: 14, right: 14 })
          .onChange((value: string) => { this.inputText = value; })
          .onSubmit(() => { this.send(this.inputText); })
        Button(this.thinking ? '…' : '发送', { type: ButtonType.Normal }).height(this.compact ? 42 : 46)
          .width(this.compact ? 58 : 64).padding(0)
          .fontSize(this.careMode ? 18 : (this.compact ? 14 : 15)).fontWeight(FontWeight.Medium)
          .fontColor(T.white).backgroundColor(T.accent).borderRadius(this.compact ? 21 : 23)
          .enabled(!this.thinking).onClick(() => { this.send(this.inputText); })
      }.width('100%').padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .backgroundColor(T.white).border({ width: { top: 0.5 }, color: T.border })
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
