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
  private amountRow(label: string, value: number, discount: boolean = false) {
    Row({ space: 12 }) {
      Text(label).fontSize(this.careMode ? 20 : 15).fontColor(T.muted).layoutWeight(1)
      Text((discount ? '−¥' : '¥') + value.toFixed(2)).fontSize(this.careMode ? 22 : 17)
        .fontWeight(FontWeight.Medium).fontColor(discount ? T.accent : T.text)
    }.width('100%').padding({ top: 10, bottom: 10 })
  }

  build() {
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
      Row({ space: 12 }) {
        Text('应付合计').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
        Text('¥' + this.totalPrice.toFixed(2)).fontSize(this.careMode ? 28 : 24).fontWeight(FontWeight.Bold).fontColor(T.accent)
      }.width('100%').padding({ top: 12, bottom: 8 })
    }.width('100%').padding({ left: 20, right: 20, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 18 })
      .backgroundColor(T.white).borderRadius({ topLeft: 22, topRight: 22 })
  }
}
