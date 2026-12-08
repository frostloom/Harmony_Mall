import { Theme as T } from '../common/constants/Theme';

/** Reserve a separate top strip for counts so badges never cover the icon glyph. */
@Component
export default struct ActionIcon {
  @Prop icon: Resource = $r('app.media.orange_ui_order');
  @Prop iconSize: number = 24;
  @Prop slotWidth: number = 56;
  @Prop count: number = 0;
  @Prop selected: boolean = false;
  @Prop outlined: boolean = false;

  private countLabel(): string { return this.count > 99 ? '99+' : Math.floor(this.count).toString(); }
  private badgeWidth(): number { return this.count > 99 ? 28 : (this.count > 9 ? 22 : 16); }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Row() {
        Image(this.icon).width(this.iconSize).height(this.iconSize).objectFit(ImageFit.Contain)
      }.width(44).height(this.iconSize + 4).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
        .backgroundColor(this.selected ? T.accentSoft : Color.Transparent).borderRadius(16)
      if (this.count > 0) {
        Row() {
          Text(this.countLabel()).fontSize('10vp').fontWeight(FontWeight.Medium)
            .fontColor(this.outlined ? T.accent : T.white).maxLines(1).textAlign(TextAlign.Center)
        }.width(this.badgeWidth()).height(16).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
          .backgroundColor(this.outlined ? T.white : T.accent)
          .border({ width: this.outlined ? 1 : 0, color: T.accent }).borderRadius(8)
          .position({ top: 0, right: 0 })
      }
    }.width(this.slotWidth).height(this.iconSize + 18).hitTestBehavior(HitTestMode.None)
  }
}
