import { Theme as T } from '../common/constants/Theme';
import { promotionById, promotionProduct } from '../viewmodel/PromotionModel';
import { openPromotion } from '../common/utils/PromotionNavigator';

@Component
export default struct PromotionStrip {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop promotionId: string = 'good-price';
  @Prop dismissKey: string = 'homePromotionClosed';
  @Prop inset: boolean = true;
  @State private shown: boolean = true;

  aboutToAppear(): void { this.shown = AppStorage.get<boolean>(this.dismissKey) !== true; }
  private close(): void { this.shown = false; AppStorage.setOrCreate(this.dismissKey, true); }
  private async open(): Promise<void> {
    try { await openPromotion(this.promotionId); }
    catch (_) { this.getUIContext().getPromptAction().showToast({ message: '活动暂未打开，请重试' }); }
  }

  build() {
    if (this.shown) {
      Column() {
        Row() {
          Button({ type: ButtonType.Normal }) {
            Row({ space: 10 }) {
              if (!this.careMode) {
                Image(this.promotionId === 'coupons' ? $r('app.media.orange_ic_coupon') :
                  promotionProduct(promotionById(this.promotionId).productId).image_url)
                  .width(40).height(44).objectFit(ImageFit.Contain)
              }
              Column({ space: 4 }) {
                Row({ space: 6 }) {
                  Text(promotionById(this.promotionId).title).fontSize(this.careMode ? 18 : 14)
                    .fontWeight(FontWeight.Bold).fontColor(T.heroText).maxLines(1)
                    .layoutWeight(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('推广').fontSize(9).fontColor('#9D7B5B')
                }.width('100%')
                Text(promotionById(this.promotionId).subtitle).fontSize(this.careMode ? 15 : 11).fontColor('#957553')
                  .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Text('›').fontSize(24).fontColor(T.accent)
            }.width('100%').height('100%').padding({ left: 12, right: 2 }).alignItems(VerticalAlign.Center)
          }.layoutWeight(1).height(this.careMode ? 80 : 64).padding(0).backgroundColor(Color.Transparent).borderRadius(14)
            .accessibilityText(promotionById(this.promotionId).title + '，' + promotionById(this.promotionId).action)
            .onClick(() => this.open())
          Button('×', { type: ButtonType.Normal }).width(44).height(44).padding(0).fontSize(23)
            .fontColor('#9D7B5B').backgroundColor(Color.Transparent).borderRadius(16)
            .accessibilityText('关闭这条推广').onClick(() => this.close())
        }.width('100%').borderRadius(15).border({ width: 0.5, color: '#F3D9B3' })
          .linearGradient({ angle: 90, colors: [['#FFF2D8', 0], ['#FFF9EC', 1]] })
      }.width('100%').padding({ left: this.inset ? 12 : 0, right: this.inset ? 12 : 0,
        top: this.inset ? 4 : 0, bottom: this.inset ? 8 : 0 })
    }
  }
}
