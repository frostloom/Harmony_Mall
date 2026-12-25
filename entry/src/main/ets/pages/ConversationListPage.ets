import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ConversationItem, CustomerExtrasApi } from '../common/network/MarketApi';

@Entry
@Component
struct ConversationListPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State conversations: ConversationItem[] = [];
  @State loading: boolean = true;
  @State error: string = '';

  aboutToAppear(): void { this.load(); }
  onPageShow(): void { this.load(); }

  private async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      this.conversations = await CustomerExtrasApi.conversations();
    } catch (err) {
      this.error = (err as Error).message || '消息列表暂未加载，请重试';
    } finally {
      this.loading = false;
    }
  }

  private statusLabel(status: string): string {
    if (status === 'DRAFT') return '待开启';
    if (status === 'OPEN') return '沟通中';
    if (status === 'CLOSED') return '已结束';
    if (status === 'BLOCKED') return '已屏蔽';
    return status || '沟通中';
  }

  private title(item: ConversationItem): string {
    if (item.contextKind === 'PRODUCT') return '商品咨询 #' + item.contextRef.toString();
    if (item.contextKind === 'ORDER') return '订单咨询 #' + item.contextRef.toString();
    if (item.contextKind === 'AFTER_SALE') return '售后咨询 #' + item.contextRef.toString();
    return '店铺咨询 #' + item.shopId.toString();
  }

  private hint(item: ConversationItem): string {
    if (item.contextKind === 'PRODUCT') return '咨询商品细节、库存与发货';
    if (item.contextKind === 'ORDER') return '咨询订单进度与配送';
    if (item.contextKind === 'AFTER_SALE') return '沟通售后处理进度';
    return '与商家在线沟通';
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('我的消息').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('与商家沟通商品、订单与售后').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('刷新', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).padding({ left: 12, right: 12 })
        .onClick(() => this.load())
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载消息…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.error.length > 0) {
        Column({ space: 16 }) {
          Text(this.error).fontSize(this.careMode ? 18 : 15).fontColor(T.muted)
          Button('重试', { type: ButtonType.Normal }).height(44).fontSize(this.careMode ? 18 : 15).fontColor(T.white)
            .backgroundColor(T.accent).borderRadius(12).padding({ left: 20, right: 20 }).onClick(() => this.load())
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.conversations.length === 0) {
        Column({ space: 12 }) {
          Image($r('app.media.orange_ui_message')).width(64).height(64).opacity(0.6)
          Text('还没有咨询消息').fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text('在商品详情页点击「问商家」即可发起咨询').fontSize(this.careMode ? 17 : 14).fontColor(T.muted)
            .textAlign(TextAlign.Center)
          Button('去逛逛', { type: ButtonType.Normal }).height(44).fontSize(this.careMode ? 18 : 15).fontColor(T.white)
            .backgroundColor(T.accent).borderRadius(12).padding({ left: 22, right: 22 })
            .onClick(() => router.pushUrl({ url: 'pages/MainPage', params: { tabIndex: 0 } }))
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).padding({ left: 24, right: 24 })
      } else {
        List({ space: 12 }) {
          ForEach(this.conversations, (item: ConversationItem) => {
            ListItem() {
              Button({ type: ButtonType.Normal }) {
                Row({ space: 12 }) {
                  Image($r('app.media.orange_ui_message')).width(46).height(46).padding(8)
                    .backgroundColor(T.accentSoft).borderRadius(14)
                  Column({ space: 4 }) {
                    Row({ space: 8 }) {
                      Text(this.title(item)).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold)
                        .fontColor(T.text).layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(this.statusLabel(item.status)).fontSize(this.careMode ? 15 : 11).fontColor(T.accent)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
                    }.width('100%')
                    Text(this.hint(item)).fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Text('›').fontSize(24).fontColor(T.subtle)
                }.width('100%').padding(14).alignItems(VerticalAlign.Center)
              }.width('100%').padding(0).backgroundColor(T.white).borderRadius(18)
                .border({ width: 0.5, color: T.border })
                .onClick(() => router.pushUrl({
                  url: 'pages/ConversationChatPage',
                  params: { conversationId: item.conversationId }
                }))
            }
          }, (item: ConversationItem) => item.conversationId.toString() + item.status + item.version.toString())
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
          .scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
