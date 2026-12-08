import { Theme as T } from '../common/constants/Theme';
import { promotionProduct } from '../viewmodel/PromotionModel';
import { openPromotion } from '../common/utils/PromotionNavigator';

@Component
export default struct HomePromotionBlock {
  @State private cornerShown: boolean = true;
  aboutToAppear(): void { this.cornerShown = AppStorage.get<boolean>('homeCornerPromotionClosed') !== true; }

  private async open(id: string): Promise<void> {
    try { await openPromotion(id); }
    catch (_) { this.getUIContext().getPromptAction().showToast({ message: '活动暂未打开，请重试' }); }
  }

  build() {
    Row({ space: 8 }) {
      Button({ type: ButtonType.Normal }) {
        Row({ space: 5 }) {
          Column({ space: 7 }) {
            Text('好物焕新季').fontSize(19).fontWeight(FontWeight.Bold).fontColor('#7A3218').maxLines(1)
            Text('给生活，加一点新').fontSize(11).fontColor('#9D5D39').maxLines(1)
            Text('逛上新  ›').fontSize(12).fontWeight(FontWeight.Medium).fontColor(T.accent)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Image(promotionProduct('orange_headphones').image_url).width(62).height(82).objectFit(ImageFit.Contain)
            .rotate({ angle: 7 })
        }.width('100%').height('100%').padding({ left: 14, right: 8 }).alignItems(VerticalAlign.Center)
      }.layoutWeight(1).height(106).padding(0).borderRadius(16)
        .linearGradient({ angle: 120, colors: [['#FFE8CA', 0], ['#FFF6E9', 1]] })
        .accessibilityText('好物焕新季，查看新品').onClick(() => this.open('new-arrivals'))
      if (this.cornerShown) {
        Column() {
          Row() {
            Text('推广').fontSize(9).fontColor('#AA7C44').layoutWeight(1)
            Button('×', { type: ButtonType.Normal }).width(30).height(30).padding(0).fontSize(19)
              .fontColor('#92704A').backgroundColor(Color.Transparent).borderRadius(10)
              .accessibilityText('关闭领券推广').onClick(() => {
                this.cornerShown = false;
                AppStorage.setOrCreate('homeCornerPromotionClosed', true);
              })
          }.width('100%').padding({ left: 10 })
          Button({ type: ButtonType.Normal }) {
            Column({ space: 4 }) {
              Image($r('app.media.orange_ic_coupon')).width(30).height(26).objectFit(ImageFit.Contain)
              Text('领券中心').fontSize(13).fontWeight(FontWeight.Bold).fontColor('#8A4F1F')
            }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
          }.width('100%').height(68).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
            .accessibilityText('打开领券中心').onClick(() => this.open('coupons'))
        }.width(84).height(106).backgroundColor('#FFF0BF').borderRadius(16)
          .border({ width: 0.5, color: '#F2D995' })
      }
    }.width('100%').alignItems(VerticalAlign.Top)
  }
}
