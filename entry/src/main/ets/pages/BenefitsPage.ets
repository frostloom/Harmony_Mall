import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { SeckillView } from './SeckillPage';
import { CouponListView } from './CouponListPage';

/**
 * 福利中心: merges 限时秒杀 and 优惠券 into one entry.
 * Embedded in MainPage's 福利 tab and also reachable as a standalone page.
 */
@Component
export struct BenefitsView {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @Prop embedded: boolean = false;
  @Prop initialTab: number = 0;
  @State tab: number = 0;

  aboutToAppear(): void {
    if (this.initialTab === 1) this.tab = 1;
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('福利中心').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('限时秒杀 · 领券好价').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private tabButton(label: string, value: number, hint: string) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 6 }) {
        Text(label).fontSize(this.careMode ? 19 : 15).fontWeight(this.tab === value ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(this.tab === value ? T.accent : T.muted)
        if (this.tab === value && hint.length > 0) {
          Text(hint).fontSize(this.careMode ? 14 : 10).fontColor(T.accent)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 }).backgroundColor(T.accentSoft).borderRadius(8)
        }
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
    }.layoutWeight(1).height(this.careMode ? 52 : 44).padding(0)
      .backgroundColor(this.tab === value ? T.white : Color.Transparent).borderRadius(12)
      .accessibilityText(label + (this.tab === value ? '，已选中' : ''))
      .onClick(() => { this.tab = value; })
  }

  build() {
    Column() {
      if (!this.embedded) {
        this.pageToolbar()
      }
      Column() {
        Row({ space: 6 }) {
          this.tabButton('限时秒杀', 0, '抢购')
          this.tabButton('优惠券', 1, '')
        }.width('100%').padding(4).backgroundColor(T.white).borderRadius(14)
          .border({ width: 0.5, color: T.border })
      }.width('100%').padding({ left: 16, right: 16, top: this.embedded ? 10 : 10, bottom: 4 })
      if (this.tab === 0) {
        Column() { SeckillView({ embedded: true }) }.width('100%').layoutWeight(1)
      } else {
        Column() { CouponListView({ embedded: true }) }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({
        top: this.embedded ? this.getUIContext().px2vp(this.topInset) : 0,
        bottom: this.embedded ? 0 : this.getUIContext().px2vp(this.bottomInset)
      })
  }
}

@Entry
@Component
struct BenefitsPage {
  @State initialTab: number = 0;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, Object>;
    if (params && params['tab'] === 1) this.initialTab = 1;
  }

  build() {
    Column() {
      BenefitsView({ embedded: false, initialTab: this.initialTab })
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
