import { Theme as T } from '../common/constants/Theme';

@Builder function EmptyContent(): void {}

@Component
export default struct PastelHeader {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @BuilderParam content: () => void = EmptyContent;

  build() {
    Column() {
      Blank().height(this.getUIContext().px2vp(this.topRectHeight) + 4)
      this.content()
    }.width('100%').backgroundColor(T.background)
  }
}