import { Theme as T } from '../common/constants/Theme';
import { CategoryItem, marketCategories } from '../viewmodel/CategoryItem';

export const interestCategories: CategoryItem[] = [
  { id: 1, name: '手机通讯', icon: $r('app.media.orange_ic_tech'), background: '#EAF0F8' },
  ...marketCategories.filter((item: CategoryItem) => item.id > 0)
];

@Component
export struct ModeOptions {
  @Link careMode: boolean;

  @Builder
  private option(care: boolean, title: string, description: string) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        Text(care ? '大' : 'Aa').fontSize(care ? 30 : 24).fontWeight(FontWeight.Bold)
          .fontColor(this.careMode === care ? T.accent : T.text).width(52).height(54).textAlign(TextAlign.Center)
          .backgroundColor(this.careMode === care ? T.accentSoft : T.background).borderRadius(14)
        Column({ space: 5 }) {
          Text(title).fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text(description).fontSize(this.careMode ? 17 : 13).fontColor(T.muted).lineHeight(this.careMode ? 24 : 19)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text(this.careMode === care ? '✓' : '○').fontSize(24).fontColor(this.careMode === care ? T.accent : T.subtle)
      }.width('100%').padding(16).alignItems(VerticalAlign.Center)
    }.width('100%').constraintSize({ minHeight: this.careMode ? 136 : 112 })
      .padding(0).backgroundColor(T.white).borderRadius(18)
      .border({ width: this.careMode === care ? 2 : 1, color: this.careMode === care ? T.accent : T.border })
      .accessibilityText(title + (this.careMode === care ? '，已选择' : '，未选择') + '，' + description)
      .onClick(() => this.careMode = care)
  }

  build() {
    Column({ space: 12 }) {
      this.option(false, '标准版', '双列好物 · 一屏多看一点')
      this.option(true, '大字关怀版', '字更大、按钮更大、看得更清楚')
    }.width('100%')
  }
}

@Component
export struct InterestOptions {
  @Link interests: number[];
  @Prop careMode: boolean = false;

  private toggle(id: number): void {
    this.interests = this.interests.includes(id) ? this.interests.filter((value: number) => value !== id) : [...this.interests, id];
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
      ForEach(interestCategories, (category: CategoryItem) => {
        Button({ type: ButtonType.Normal }) {
          Stack({ alignContent: Alignment.Center }) {
            Column({ space: 9 }) {
              Image(category.icon).width(48).height(48).padding(10).objectFit(ImageFit.Contain)
                .backgroundColor(category.background).borderRadius(15)
              Text(category.name).fontSize(this.careMode ? 18 : 13).fontWeight(FontWeight.Medium)
                .width('100%').textAlign(TextAlign.Center).maxLines(1)
                .fontColor(this.interests.includes(category.id) ? T.accent : T.text)
            }.width('100%').alignItems(HorizontalAlign.Center)
            if (this.interests.includes(category.id)) {
              Row() {
                Text('✓').fontSize('12vp').fontColor(T.white)
              }.width(18).height(18).justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
                .backgroundColor(T.accent).borderRadius(9).position({ top: 8, right: 8 })
            }
          }.width('100%').height('100%')
        }.width(this.careMode ? '48%' : '31%').height(this.careMode ? 120 : 108).padding(0)
          .backgroundColor(this.interests.includes(category.id) ? T.accentSoft : T.white)
          .borderRadius(16).border({ width: 1, color: this.interests.includes(category.id) ? T.accent : T.border })
          .margin({ bottom: 12 }).accessibilityText(category.name + (this.interests.includes(category.id) ? '，已选择' : '，未选择'))
          .onClick(() => this.toggle(category.id))
      }, (category: CategoryItem) => category.id.toString())
    }.width('100%')
  }
}
