import SearchComponent from '../view/SearchComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import { Theme as T } from '../common/constants/Theme';
import { categoryNames } from '../viewmodel/CategoryItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { queryProducts } from '../viewmodel/ProductFeed';

@Component
export struct CategoryPage {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @State searchKeyword: string = '';
  @State categoryIndex: number = 0;
  @State compactList: boolean = false;
  @State sortOrder: string = '';
  private listScroller: Scroller = new Scroller();

  private resultCount(): number {
    return queryProducts(waterFlowData, { keyword: this.searchKeyword, category: this.categoryIndex, sort: this.sortOrder, channel: 0 }).length;
  }

  @Builder
  private sortButton(label: string, value: string) {
    Button(label, { type: ButtonType.Normal }).layoutWeight(1).height(this.careMode ? 52 : 44)
      .padding({ left: 6, right: 6 }).fontSize(this.careMode ? 19 : 13)
      .fontColor(this.sortOrder === value ? T.accent : T.muted).backgroundColor(Color.Transparent).borderRadius(10)
      .fontWeight(this.sortOrder === value ? FontWeight.Medium : FontWeight.Normal)
      .accessibilityText(label + (this.sortOrder === value ? '，已选中' : ''))
      .onClick(() => this.sortOrder = value)
  }

  build() {
    Column() {
      Row() {
        Text('发现好物').fontSize(this.careMode ? 28 : 24).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        if (!this.careMode) {
          Button({ type: ButtonType.Normal }) {
            Row({ space: 6 }) {
              Image(this.compactList ? $r('app.media.orange_ic_categories') : $r('app.media.orange_ic_list')).width(19).height(19)
              Text(this.compactList ? '双列' : '单列').fontSize(12).fontColor(T.muted)
            }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
          }.width(76).height(44).padding(0).backgroundColor(T.white).borderRadius(12)
            .accessibilityText(this.compactList ? '切换瀑布流视图' : '切换列表视图')
            .onClick(() => this.compactList = !this.compactList)
        }
      }.width('100%').padding({ left: 16, right: 12, top: this.getUIContext().px2vp(this.topRectHeight) + 6, bottom: 8 })
      Row() { SearchComponent({ searchKeyword: $searchKeyword, isResultPage: true }) }
        .width('100%').padding({ left: 12, right: 12 })
      Scroll() {
        Row({ space: 8 }) {
          ForEach(categoryNames, (name: string, index: number) => {
            Button(name, { type: ButtonType.Normal }).height(this.careMode ? 50 : 44)
              .fontSize(this.careMode ? 20 : 14).fontWeight(this.categoryIndex === index ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.categoryIndex === index ? T.accent : T.muted)
              .backgroundColor(this.categoryIndex === index ? T.accentSoft : T.white).borderRadius(12)
              .padding({ left: 16, right: 16 }).accessibilityText(name + (this.categoryIndex === index ? '，已选中' : ''))
              .onClick(() => this.categoryIndex = index)
          }, (name: string) => name)
        }.padding({ left: 12, right: 12, top: 12, bottom: 4 })
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
      Row({ space: 2 }) {
        this.sortButton('综合', '')
        this.sortButton('新品', 'new')
        Button(this.sortOrder === 'desc' ? '价格 ↓' : '价格 ↑', { type: ButtonType.Normal })
          .layoutWeight(1).height(this.careMode ? 52 : 44).padding({ left: 6, right: 6 })
          .fontSize(this.careMode ? 19 : 13)
          .fontColor(this.sortOrder === 'asc' || this.sortOrder === 'desc' ? T.accent : T.muted)
          .backgroundColor(Color.Transparent).borderRadius(10)
          .accessibilityText(this.sortOrder === 'asc' ? '价格从低到高，再点切换高到低' : '按价格从低到高排序')
          .onClick(() => this.sortOrder = this.sortOrder === 'asc' ? 'desc' : 'asc')
        Text(this.resultCount() + '件').fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
          .width(this.careMode ? 54 : 42).textAlign(TextAlign.End).maxLines(1)
      }.width('100%').padding({ left: 6, right: 12 })
      WaterFlowComponent({
        searchKeyword: $searchKeyword, titleIndex: $categoryIndex, scroller: this.listScroller,
        compactList: this.compactList, sortOrder: this.sortOrder
      }).layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}

@Entry
@Component
struct CategoryScreen {
  build() { Column() { CategoryPage() }.width('100%').height('100%') }
}
