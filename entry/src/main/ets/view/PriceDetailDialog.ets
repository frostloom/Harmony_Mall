import { Theme as T } from '../common/constants/Theme';

@CustomDialog
export default struct PriceDetailDialog {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  controller: CustomDialogController;
  totalPrice: number = 0;
  productTotal: number = 0;
  productDiscount: number = 0;
  couponDiscount: number = 0;

  @Builder
  private amountRow(label: string, value: number, discount: boolean = false, total: boolean = false) {
    if (this.careMode) {
      Column({ space: 6 }) {
        Text(label).fontSize(total ? 22 : 20).fontColor(total ? T.text : T.muted).width('100%')
        Text((discount ? '−¥' : '¥') + value.toFixed(2)).fontSize(total ? 28 : 22)
          .fontWeight(FontWeight.Bold).fontColor(discount || total ? T.accent : T.text)
          .width('100%').textAlign(TextAlign.End)
      }.width('100%').padding({ top: 10, bottom: 10 })
    } else {
      Row({ space: 12 }) {
        Text(label).fontSize(total ? 18 : 15).fontColor(total ? T.text : T.muted)
        Text((discount ? '−¥' : '¥') + value.toFixed(2)).fontSize(total ? 24 : 17)
          .fontWeight(total ? FontWeight.Bold : FontWeight.Medium).fontColor(discount || total ? T.accent : T.text)
          .layoutWeight(1).textAlign(TextAlign.End)
      }.width('100%').padding({ top: 10, bottom: 10 })
    }
  }

  build() {
    Scroll() {
      Column({ space: 8 }) {
        Row() {
          Text('金额明细').fontSize(this.careMode ? 25 : 20).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
          Button('×', { type: ButtonType.Normal }).width(44).height(44).fontSize(26).padding(0)
            .fontColor(T.muted).backgroundColor(T.background).borderRadius(22)
            .accessibilityText('关闭金额明细').onClick(() => this.controller.close())
        }.width('100%')
        this.amountRow('商品原价合计', this.productTotal)
        if (this.productDiscount > 0) this.amountRow('商品优惠', this.productDiscount, true)
        if (this.couponDiscount > 0) this.amountRow('已选优惠券', this.couponDiscount, true)
        Divider().color(T.border)
        this.amountRow('应付合计', this.totalPrice, false, true)
      }.width('100%').padding({ left: 20, right: 20, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 18 })
    }.width('100%').constraintSize({ maxHeight: '85%' }).scrollBar(BarState.Auto)
      .backgroundColor(T.white).borderRadius({ topLeft: 22, topRight: 22 }).clip(true)
  }
}
