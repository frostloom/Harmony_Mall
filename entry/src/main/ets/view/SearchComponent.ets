import { Theme as T } from '../common/constants/Theme';

@Component
export default struct SearchComponent {
  @Link @Watch('syncKeyword') searchKeyword: string;
  @Prop isResultPage: boolean = false;
  @Prop showBackButton: boolean = false;
  @StorageProp('careMode') careMode: boolean = false;
  @State input: string = '';

  aboutToAppear(): void { this.syncKeyword(); }
  syncKeyword(): void { this.input = this.searchKeyword; }

  private onSearch(): void {
    this.searchKeyword = this.input.trim();
    this.input = this.searchKeyword;
    this.getUIContext().getFocusController().clearFocus();
    if (!this.isResultPage) {
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/SearchResultPage', params: { keyword: this.searchKeyword }
      });
    }
  }

  build() {
    Row({ space: 8 }) {
      if (this.showBackButton) {
        Button('‹', { type: ButtonType.Normal }).fontSize(32).fontColor(T.text).width(44).height(48)
          .backgroundColor(Color.Transparent).borderRadius(12).accessibilityText('返回')
          .onClick(() => this.getUIContext().getRouter().back())
      }
      Row() {
        Search({ value: this.input, placeholder: '搜你喜欢的好物' })
          .layoutWeight(1).height(this.careMode ? 50 : 42).fontColor(T.text).textFont({ size: this.careMode ? 20 : 14 })
          .placeholderFont({ size: this.careMode ? 20 : 14 })
          .placeholderColor(T.muted).backgroundColor(Color.Transparent)
          .onChange((value: string) => this.input = value)
          .onSubmit(() => this.onSearch())
        Button('搜索').fontSize(this.careMode ? 19 : 14).fontWeight(FontWeight.Medium)
          .fontColor(T.white).backgroundColor(T.accent).width(this.careMode ? 74 : 62).height(this.careMode ? 46 : 38)
          .borderRadius(20).onClick(() => this.onSearch())
      }
      .layoutWeight(1).height(this.careMode ? 56 : 48).padding({ right: 4 })
      .backgroundColor(T.white).border({ width: 1.5, color: T.accent, radius: 28 })
    }.width('100%')
  }
}
