import { Theme as T } from '../common/constants/Theme';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

// Default builder to satisfy mandatory default value lint when parent does not pass content.
@Builder function EmptyContent(): void {}

@Component
export default struct PastelHeader {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @BuilderParam content: () => void = EmptyContent;

  private calcSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  build() {
    Column() {
      Blank().height(this.calcSafeTop() + 4)
      this.content()
    }
    .width(Const.FULL_WIDTH)
    .backgroundColor(T.header)
    .linearGradient({
      angle: 135,
      colors: [
        [T.header, 0],
        [T.header, 1]
      ]
    })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }
}
