import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { AfterSaleEntry, CustomerExtrasApi } from '../common/network/MarketApi';
import { formatYuan } from '../common/utils/CatalogManager';

@Entry
@Component
struct AfterSalesPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State items: AfterSaleEntry[] = [];
  @State loading: boolean = true;
  @State submitting: boolean = false;
  @State error: string = '';
  @State notice: string = '';
  @State applyLineId: number = 0;
  @State applyProductName: string = '';
  @State applyQuantity: string = '1';
  @State applyReason: string = '';
  private request: number = 0;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.applyLineId = (params['lineId'] as number) || 0;
      this.applyProductName = (params['productName'] as string) || '';
      const quantity = (params['quantity'] as number) || 1;
      this.applyQuantity = quantity.toString();
      if (this.applyLineId > 0 && quantity > 1) this.applyReason = '';
    }
    this.load();
  }

  onPageShow(): void { this.load(); }
  aboutToDisappear(): void { this.request += 1; }

  private async load(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const list = await CustomerExtrasApi.afterSales();
      if (request === this.request) this.items = list;
    } catch (err) {
      if (request === this.request) this.error = (err as Error).message || '售后记录暂未加载，请重试';
    } finally {
      if (request === this.request) this.loading = false;
    }
  }

  private statusLabel(status: string): string {
    if (status === 'REQUESTED') return '待商家处理';
    if (status === 'APPROVED') return '商家已同意';
    if (status === 'REFUNDING') return '退款处理中';
    if (status === 'REFUNDED') return '已退款';
    if (status === 'SUCCEEDED') return '退款完成';
    if (status === 'REJECTED') return '商家已拒绝';
    if (status === 'CANCELLED') return '已取消';
    if (status === 'CLOSED') return '已关闭';
    return status || '处理中';
  }

  private dateLabel(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return value;
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return month + '-' + day + ' ' + hour + ':' + minute;
  }

  private async submit(): Promise<void> {
    if (this.submitting || this.applyLineId <= 0) return;
    const quantity = Number(this.applyQuantity);
    const reason = this.applyReason.trim();
    if (!Number.isInteger(quantity) || quantity <= 0) {
      this.getUIContext().getPromptAction().showToast({ message: '申请数量须为正整数' });
      return;
    }
    if (reason.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写售后原因' });
      return;
    }
    this.submitting = true;
    this.error = '';
    this.notice = '';
    try {
      const result = await CustomerExtrasApi.applyAfterSale(this.applyLineId, quantity, reason);
      this.notice = '售后申请已提交，编号 #' + result.requestId.toString() + '，状态：' + this.statusLabel(result.status);
      this.applyLineId = 0;
      this.applyProductName = '';
      this.applyReason = '';
      await this.load();
    } catch (err) {
      this.error = (err as Error).message || '售后申请提交失败，请重试';
    } finally {
      this.submitting = false;
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('售后服务').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('退货退款申请与处理进度').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private applyCard() {
    Column({ space: 10 }) {
      Text('申请售后').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text(this.applyProductName || ('订单行 #' + this.applyLineId.toString())).fontSize(this.careMode ? 17 : 14)
        .fontColor(T.text).width('100%')
      Row({ space: 8 }) {
        Text('申请数量').fontSize(this.careMode ? 17 : 14).fontColor(T.muted).width(88)
        TextInput({ text: this.applyQuantity, placeholder: '数量' }).layoutWeight(1).height(42).type(InputType.Number)
          .fontSize(this.careMode ? 17 : 14).backgroundColor(T.background).borderRadius(12).padding({ left: 12, right: 12 })
          .onChange((value: string) => { this.applyQuantity = value; })
      }.width('100%').alignItems(VerticalAlign.Center)
      TextInput({ text: this.applyReason, placeholder: '请填写售后原因，例如：商品破损' }).width('100%').height(44)
        .fontSize(this.careMode ? 17 : 14).backgroundColor(T.background).borderRadius(12).padding({ left: 12, right: 12 })
        .onChange((value: string) => { this.applyReason = value; })
      Row({ space: 10 }) {
        Button('取消', { type: ButtonType.Normal }).layoutWeight(1).height(44).fontSize(this.careMode ? 17 : 14)
          .fontColor(T.text).backgroundColor(T.background).borderRadius(12)
          .onClick(() => { this.applyLineId = 0; this.applyProductName = ''; })
        Button(this.submitting ? '提交中…' : '提交申请', { type: ButtonType.Normal }).layoutWeight(1).height(44)
          .fontSize(this.careMode ? 17 : 14).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
          .enabled(!this.submitting).onClick(() => this.submit())
      }.width('100%')
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18).border({ width: 1, color: '#F0D5C1' })
  }

  @Builder
  private itemCard(item: AfterSaleEntry) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text('申请 #' + item.requestId.toString()).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
          .layoutWeight(1)
        Text(this.statusLabel(item.status)).fontSize(this.careMode ? 15 : 12).fontColor(T.accent)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor(T.accentSoft).borderRadius(10)
      }.width('100%')
      Text(item.productName + ' × ' + item.quantity.toString()).fontSize(this.careMode ? 17 : 14).fontColor(T.text).width('100%')
      Text('退款金额 ' + formatYuan(item.refundCents)).fontSize(this.careMode ? 16 : 13).fontColor(T.accent)
        .fontWeight(FontWeight.Medium).width('100%')
      Text('原因：' + item.reason).fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
      Text(this.dateLabel(item.createdAt)).fontSize(this.careMode ? 15 : 12).fontColor(T.subtle).width('100%')
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载售后记录…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.error.length > 0) {
              Text(this.error).fontSize(this.careMode ? 17 : 13).fontColor(T.accent).width('100%')
                .padding(12).backgroundColor(T.accentSoft).borderRadius(12)
            }
            if (this.notice.length > 0) {
              Text(this.notice).fontSize(this.careMode ? 17 : 13).fontColor(T.heroText).width('100%')
                .padding(12).backgroundColor(T.hero).borderRadius(12)
            }
            if (this.applyLineId > 0) {
              this.applyCard()
            }
            if (this.items.length === 0) {
              Column({ space: 8 }) {
                Image($r('app.media.orange_ui_package')).width(56).height(56).opacity(0.6)
                Text('暂无售后记录').fontSize(this.careMode ? 19 : 15).fontColor(T.text)
                Text('在订单列表中点击商品旁的「申请售后」即可发起').fontSize(this.careMode ? 16 : 13)
                  .fontColor(T.muted).textAlign(TextAlign.Center)
              }.width('100%').padding({ top: 32, bottom: 32 }).backgroundColor(T.white).borderRadius(18)
                .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.items, (item: AfterSaleEntry) => {
                this.itemCard(item)
              }, (item: AfterSaleEntry) => item.requestId.toString() + item.status)
            }
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 20 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
