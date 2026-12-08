import router from '@ohos.router';
import { CategoryItem } from '../viewmodel/CategoryItem';
import { Theme as T } from '../common/constants/Theme';
import SearchComponent from '../view/SearchComponent';
import ClassifyComponent from '../view/ClassifyComponent';
import CategoryGridComponent from '../view/CategoryGridComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import AIChatDialog from '../view/AIChatDialog';

@Component
export struct HomeView {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @State searchKeyword: string = '';
  @State emptyKeyword: string = '';
  @State titleIndex: number = 0;
  @State @Watch('onChannelChanged') channelIndex: number = 0;
  @State recommendationIndex: number = 0;
  @State sortOrder: string = '';
  @State refreshRequest: number = 0;
  private waterFlowScroller: Scroller = new Scroller();
  private dialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(), alignment: DialogAlignment.Center, customStyle: true, autoCancel: true
  });

  private selectCategory(category: CategoryItem): void {
    if (category.id === -1) router.pushUrl({ url: 'pages/CouponListPage' });
    else if (category.id === -2) router.pushUrl({ url: 'pages/FavoritesPage' });
    else router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '', categoryIndex: category.id } });
  }

  private openResults(sort: string): void {
    router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '', sort: sort } });
  }

  private selectRecommendation(index: number): void {
    this.recommendationIndex = index;
    this.sortOrder = index === 2 ? 'asc' : (index === 1 ? 'new' : '');
  }

  onChannelChanged(): void {
    this.recommendationIndex = 0;
    this.sortOrder = '';
    this.waterFlowScroller.scrollToIndex(0, false, ScrollAlign.START);
  }

  @Builder
  private fixedHeader() {
    Column({ space: 5 }) {
      Row({ space: 7 }) {
        Image($r('app.media.orange_brand_mark')).width(27).height(27).objectFit(ImageFit.Contain)
        Text('橙白').fontSize(this.careMode ? 26 : 23).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        if (!this.careMode) {
          Button('购物帮助', { type: ButtonType.Normal }).height(44).fontSize(13)
            .fontColor(T.muted).backgroundColor(Color.Transparent).borderRadius(12).onClick(() => this.dialogController.open())
        }
        Button(this.careMode ? '大字版 · 设置' : '偏好', { type: ButtonType.Normal })
          .height(44).fontSize(this.careMode ? 17 : 13).fontColor(T.text).backgroundColor(Color.Transparent).borderRadius(12)
          .accessibilityText('浏览偏好设置').onClick(() => router.pushUrl({ url: 'pages/ExperienceSettingsPage' }))
      }.width('100%').height(this.careMode ? 48 : 44)
      SearchComponent({ searchKeyword: $searchKeyword })
      ClassifyComponent({ selectedIndex: $channelIndex })
    }.width('100%').padding({ left: 12, right: 12, top: this.getUIContext().px2vp(this.topRectHeight) + 2 })
      .linearGradient({ angle: 180, colors: [[T.header, 0], [T.background, 1]] })
  }

  build() {
    Column() {
      this.fixedHeader()
      WaterFlowComponent({
        searchKeyword: $emptyKeyword, titleIndex: $titleIndex, sortOrder: this.sortOrder,
        channelIndex: this.channelIndex, scroller: this.waterFlowScroller, showHeader: true, personalize: true,
        refreshRequest: this.refreshRequest,
        headerContent: (): void => { this.homeHeader(); }
      }).width('100%').layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(T.background)
  }

  @Builder
  private homeHeader() {
    Column({ space: 12 }) {
      if (this.channelIndex === 0) {
        if (this.careMode) {
          this.careShortcuts()
        } else {
          Column() { CategoryGridComponent({ onSelect: (category: CategoryItem) => this.selectCategory(category) }) }
            .width('100%').padding({ top: 4, bottom: 4 }).backgroundColor(T.white).borderRadius(18)
          this.featureRow()
        }
      }
      this.recommendationHeader()
    }.width('100%').padding({ left: 12, right: 12, bottom: 8, top: 4 })
  }

  @Builder
  private careShortcuts() {
    Row({ space: 10 }) {
      Button('全部分类', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20)
        .fontColor(T.text).backgroundColor(T.white).borderRadius(14).onClick(() => AppStorage.setOrCreate('switchToTab', 1))
      Button('我的收藏', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20)
        .fontColor(T.text).backgroundColor(T.white).borderRadius(14).onClick(() => router.pushUrl({ url: 'pages/FavoritesPage' }))
      Button('购物帮助', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(14).onClick(() => this.dialogController.open())
    }.width('100%')
  }

  @Builder
  private featureRow() {
    Row({ space: 10 }) {
      Button({ type: ButtonType.Normal }) {
        Row() {
          Column({ space: 6 }) {
            Text('生活焕新').fontSize(11).fontColor(T.heroText)
            Text('好物，刚刚好').fontSize(18).fontWeight(FontWeight.Bold).fontColor(T.heroText)
            Text('发现品质新选  ›').fontSize(11).fontColor(T.accent).margin({ top: 5 })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Image($r('app.media.orange_headphones')).width(70).height(96).objectFit(ImageFit.Contain)
        }.padding({ left: 12, right: 2 }).width('100%').height('100%').alignItems(VerticalAlign.Center)
      }.layoutWeight(1.5).height(112).padding(0).borderRadius(16).backgroundColor(T.hero)
        .accessibilityText('生活焕新，查看新品').onClick(() => this.openResults('new'))
      Button({ type: ButtonType.Normal }) {
        Column({ space: 7 }) {
          Row() {
            Text('好价精选').fontSize(15).fontWeight(FontWeight.Bold).fontColor(T.text)
            Blank()
            Text('›').fontSize(20).fontColor(T.muted)
          }.width('100%')
          Row() {
            Image($r('app.media.orange_apple')).width(48).height(52).objectFit(ImageFit.Contain)
            Column({ space: 3 }) {
              Text('日常好物').fontSize(10).fontColor(T.muted)
              Text('轻松挑').fontSize(13).fontWeight(FontWeight.Bold).fontColor(T.accent)
            }.layoutWeight(1)
          }.width('100%')
        }.width('100%').height('100%').padding(12).justifyContent(FlexAlign.Center)
      }.layoutWeight(1).height(112).padding(0).backgroundColor(T.white).borderRadius(16)
        .accessibilityText('好价精选，按价格从低到高查看').onClick(() => this.openResults('asc'))
    }.width('100%')
  }

  @Builder
  private recommendationHeader() {
    Column({ space: 4 }) {
      Row() {
        Text(this.channelIndex === 0 ? '为你发现' : ['为你发现', '品质好物', '新鲜上架', '好价精选'][this.channelIndex])
          .fontSize(this.careMode ? 25 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        if (this.channelIndex !== 3 && this.sortOrder !== 'asc' && this.sortOrder !== 'desc') {
          Button('换一批', { type: ButtonType.Normal }).fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
            .height(44).padding({ left: 8, right: 8 }).backgroundColor(Color.Transparent).borderRadius(12)
            .accessibilityText('刷新推荐，换一批商品').onClick(() => this.refreshRequest += 1)
        }
        Button('全部好物 ›', { type: ButtonType.Normal }).fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
          .height(44).padding({ left: 8, right: 8 }).backgroundColor(Color.Transparent).borderRadius(12)
          .onClick(() => AppStorage.setOrCreate('switchToTab', 1))
      }.width('100%')
      if (this.channelIndex === 0) {
        Row({ space: 8 }) {
          ForEach(['推荐', '上新', '价格优先'], (label: string, index: number) => {
            Button(label, { type: ButtonType.Normal }).height(this.careMode ? 48 : 36).layoutWeight(1)
              .fontSize(this.careMode ? 18 : 12).fontWeight(this.recommendationIndex === index ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.recommendationIndex === index ? T.accent : T.muted)
              .backgroundColor(this.recommendationIndex === index ? T.accentSoft : T.white).borderRadius(10)
              .accessibilityText(label + (this.recommendationIndex === index ? '，已选中' : ''))
              .onClick(() => this.selectRecommendation(index))
          }, (label: string) => label)
        }.width('100%')
      }
    }.width('100%')
  }
}

@Entry
@Component
struct HomePage {
  build() { Column() { HomeView() }.width('100%').height('100%') }
}
