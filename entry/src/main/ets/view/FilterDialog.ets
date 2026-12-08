import { Theme as T } from '../common/constants/Theme';
import { categoryNames } from '../viewmodel/CategoryItem';

@CustomDialog
export default struct FilterDialog {
  controller: CustomDialogController;
  @Link selectedIndex: number;
  @State tempSelectedIndex: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;

  aboutToAppear(): void { this.tempSelectedIndex = this.selectedIndex; }

  build() {
    Column({ space: 12 }) {
      Row() {
        Text('按品类筛选').fontSize(this.careMode ? 25 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Button('×', { type: ButtonType.Circle }).width(44).height(44).padding(0).fontSize(27).fontColor(T.muted)
          .backgroundColor(T.background).accessibilityText('关闭筛选，不应用修改').onClick(() => this.controller.close())
      }.width('100%')
      Scroll() {
        Column({ space: 12 }) {
          Text('选好后点确定，也可清空筛选查看全部。').fontSize(this.careMode ? 18 : 13).fontColor(T.muted).width('100%')
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(categoryNames, (name: string, index: number) => {
              Button(index === 0 ? '全部品类' : name, { type: ButtonType.Normal })
                .width(this.careMode ? '48%' : '31%').height(this.careMode ? 56 : 48)
                .padding({ left: 6, right: 6 })
                .fontSize(this.careMode ? 20 : 15).fontColor(this.tempSelectedIndex === index ? T.accent : T.text)
                .backgroundColor(this.tempSelectedIndex === index ? T.accentSoft : T.background)
                .border({ width: 1, color: this.tempSelectedIndex === index ? T.accent : Color.Transparent })
                .borderRadius(12).margin({ bottom: 12 })
                .accessibilityText(name + (this.tempSelectedIndex === index ? '，已选中' : '，未选择'))
                .onClick(() => this.tempSelectedIndex = this.tempSelectedIndex === index ? 0 : index)
            }, (name: string) => name)
          }.width('100%')
        }.width('100%')
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
      Row({ space: 12 }) {
        Button('清空筛选').layoutWeight(1).height(this.careMode ? 56 : 52).padding({ left: 8, right: 8 })
          .fontSize(this.careMode ? 21 : 17).fontColor(T.text)
          .backgroundColor(T.background).onClick(() => this.tempSelectedIndex = 0)
        Button('确定').layoutWeight(1).height(this.careMode ? 56 : 52).padding({ left: 8, right: 8 })
          .fontSize(this.careMode ? 21 : 17).fontColor(T.white)
          .backgroundColor(T.accent).onClick(() => { this.selectedIndex = this.tempSelectedIndex; this.controller.close(); })
      }.width('100%')
    }.width('100%').height(this.careMode ? '75%' : '58%').backgroundColor(T.white)
      .borderRadius({ topLeft: 24, topRight: 24 })
      .padding({ left: 20, right: 20, top: 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
  }
}
