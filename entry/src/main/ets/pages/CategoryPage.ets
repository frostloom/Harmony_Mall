import SearchComponent from '../view/SearchComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import { Theme as T } from '../common/constants/Theme';
import { categoryNames } from '../viewmodel/CategoryItem';

@Component
export struct CategoryPage {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State searchKeyword: string = '';
  @State categoryIndex: number = 0;
  @State compactList: boolean = false;
  private listScroller: Scroller = new Scroller();

  build() {
    Column() {
      Blank().height(this.getUIContext().px2vp(this.topRectHeight) + 4)
      Row() {
        Text('发现好物').fontSize(23).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Text('全部品类').fontSize(12).fontColor(T.muted)
        Image(this.compactList ? $r('app.media.orange_ic_categories') : $r('app.media.orange_ic_list'))
          .width(22).height(22).margin({ left: 12 })
          .accessibilityText(this.compactList ? '切换瀑布流视图' : '切换列表视图')
          .onClick(() => this.compactList = !this.compactList)
      }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 12 })
      Row() {
        SearchComponent({ searchKeyword: $searchKeyword })
      }.width('100%').padding({ left: 12, right: 12 })
      Scroll() {
        Row({ space: 22 }) {
          ForEach(categoryNames, (name: string, index: number) => {
            Column({ space: 5 }) {
              Text(name).fontSize(13).fontWeight(this.categoryIndex === index ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.categoryIndex === index ? T.accent : T.muted)
              Row().width(20).height(2).backgroundColor(this.categoryIndex === index ? T.accent : Color.Transparent)
            }.height(42).justifyContent(FlexAlign.Center)
              .onClick(() => { this.categoryIndex = index; this.listScroller.scrollTo({ xOffset: 0, yOffset: 0 }); })
          }, (name: string) => name)
        }.padding({ left: 16, right: 16 })
      }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
      WaterFlowComponent({
        searchKeyword: $searchKeyword,
        titleIndex: $categoryIndex,
        scroller: this.listScroller,
        compactList: this.compactList
      }).layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}

@Entry
@Component
struct CategoryScreen {
  build() {
    Column() { CategoryPage() }.width('100%').height('100%')
  }
}
