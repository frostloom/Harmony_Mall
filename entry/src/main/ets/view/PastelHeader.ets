import { CommonConstants as Const } from '../common/constants/CommonConstants';

@Component
export default struct PastelHeader {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @BuilderParam content: () => void;

  private calcSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  build() {
    Column() {
      Blank().height(this.calcSafeTop() + 4)
      this.content()
    }
    .width(Const.FULL_WIDTH)
    .backgroundColor('#FFE5F1')
    .linearGradient({
      angle: 135,
      colors: [
        ['#FFE5F1', 0],
        ['#FFF6E6', 1]
      ]
    })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }
}
