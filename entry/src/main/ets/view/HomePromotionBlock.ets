import { Theme as T } from '../common/constants/Theme';
import { promotionProduct } from '../viewmodel/PromotionModel';
import { openPromotion } from '../common/utils/PromotionNavigator';

@Component
export default struct HomePromotionBlock {
  private async open(id: string): Promise<void> {
    try { await openPromotion(id); }
    catch (_) { this.getUIContext().getPromptAction().showToast({ message: '活动暂未打开，请重试' }); }
  }

  build() {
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
    }.width('100%').height(106).padding(0).borderRadius(16)
      .linearGradient({ angle: 120, colors: [['#FFE8CA', 0], ['#FFF6E9', 1]] })
      .accessibilityText('好物焕新季，查看新品').onClick(() => this.open('new-arrivals'))
  }
}
