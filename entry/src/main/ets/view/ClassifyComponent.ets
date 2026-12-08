import { Theme as T } from '../common/constants/Theme';

const HOME_CHANNELS: string[] = ['推荐', '品质好物', '上新', '好价精选'];

@Component
export default struct ClassifyComponent {
  @Link selectedIndex: number;

  build() {
    Scroll() {
      Row({ space: 25 }) {
        ForEach(HOME_CHANNELS, (channel: string, index: number) => {
          Column({ space: 6 }) {
            Text(channel).fontSize(14)
              .fontWeight(this.selectedIndex === index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.selectedIndex === index ? T.text : T.muted)
            Row().width(20).height(2).borderRadius(1)
              .backgroundColor(this.selectedIndex === index ? T.accent : Color.Transparent)
          }.height(38).justifyContent(FlexAlign.Center)
            .accessibilityText(channel).onClick(() => this.selectedIndex = index)
        }, (channel: string) => channel)
      }.padding({ left: 4, right: 4 })
    }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
  }
}