import { Theme as T } from '../common/constants/Theme';

const HOME_CHANNELS: string[] = ['推荐', '品质好物', '上新', '好价精选'];

@Component
export default struct ClassifyComponent {
  @Link selectedIndex: number;
  @StorageProp('careMode') careMode: boolean = false;

  build() {
    Scroll() {
      Row({ space: 20 }) {
        ForEach(HOME_CHANNELS, (channel: string, index: number) => {
          Column({ space: 6 }) {
            Text(channel).fontSize(this.careMode ? 20 : 15)
              .fontWeight(this.selectedIndex === index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.selectedIndex === index ? T.text : T.muted)
            Row().width(20).height(2).borderRadius(1)
              .backgroundColor(this.selectedIndex === index ? T.accent : Color.Transparent)
          }.height(this.careMode ? 54 : 44).padding({ left: 3, right: 3 }).justifyContent(FlexAlign.Center)
            .accessibilityText(channel + (this.selectedIndex === index ? '，已选中' : ''))
            .onClick(() => this.selectedIndex = index)
        }, (channel: string) => channel)
      }.padding({ left: 4, right: 4 })
    }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
  }
}
