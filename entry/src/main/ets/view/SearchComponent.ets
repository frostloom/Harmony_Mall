import { Theme as T } from '../common/constants/Theme';

@Component
export default struct SearchComponent {
  @Link searchKeyword: string;
  @Prop isResultPage: boolean = false;
  @Prop showBackButton: boolean = false;

  private onSearch(): void {
    this.searchKeyword = this.searchKeyword.trim();
    if (!this.isResultPage) {
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/SearchResultPage', params: { keyword: this.searchKeyword }
      });
    }
  }

  build() {
    Row({ space: 8 }) {
      if (this.showBackButton) {
        Text('‹').fontSize(32).fontColor(T.text).width(30).height(44)
          .textAlign(TextAlign.Center).accessibilityText('返回')
          .onClick(() => this.getUIContext().getRouter().back())
      }
      Row() {
        Search({ value: this.searchKeyword, placeholder: '搜你喜欢的好物' })
          .layoutWeight(1).height(40).fontColor(T.text).textFont({ size: 14 })
          .placeholderColor(T.muted).backgroundColor(Color.Transparent)
          .onChange((value: string) => this.searchKeyword = value)
          .onSubmit(() => this.onSearch())
        Button('搜索').fontSize(13).fontWeight(FontWeight.Medium)
          .fontColor(T.white).backgroundColor(T.accent).width(58).height(34)
          .borderRadius(18).onClick(() => this.onSearch())
      }
      .layoutWeight(1).height(44).padding({ right: 4 })
      .backgroundColor(T.white).border({ width: 1.3, color: T.accent, radius: 24 })
    }.width('100%')
  }
}