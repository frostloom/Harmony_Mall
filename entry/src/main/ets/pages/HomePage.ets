import router from '@ohos.router';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { CategoryItem } from '../viewmodel/CategoryItem';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { Theme as T } from '../common/constants/Theme';
import SearchComponent from '../view/SearchComponent';
import ClassifyComponent from '../view/ClassifyComponent';
import CategoryGridComponent from '../view/CategoryGridComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';
import { UserManager } from '../common/utils/UserManager';

@Component
export struct HomeView {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State searchKeyword: string = '';
  @State emptyKeyword: string = '';
  @State titleIndex: number = 0;
  @State channelIndex: number = 0;
  @State recommendationIndex: number = 0;
  @State sortOrder: string = '';
  @State currentUsername: string = '';
  private waterFlowScroller: Scroller = new Scroller();

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) this.currentUsername = user.username;
  }

  dialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(), alignment: DialogAlignment.Center, customStyle: true, autoCancel: true
  });

  private selectCategory(category: CategoryItem): void {
    if (category.id === -1) {
      router.pushUrl({ url: 'pages/CouponListPage' });
    } else if (category.id === -2) {
      router.pushUrl({ url: 'pages/FavoritesPage' });
    } else if (category.id === -3) {
      AppStorage.setOrCreate('switchToTab', 1);
    } else {
      router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '', categoryIndex: category.id } });
    }
  }

  private selectRecommendation(index: number): void {
    this.recommendationIndex = index;
    this.sortOrder = index === 2 ? 'asc' : (index === 1 ? 'new' : '');
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Blank().height(this.getUIContext().px2vp(this.topRectHeight))
        WaterFlowComponent({
          searchKeyword: $emptyKeyword,
          titleIndex: $titleIndex,
          sortOrder: this.sortOrder,
          channelIndex: this.channelIndex,
          scroller: this.waterFlowScroller,
          showHeader: true,
          headerContent: (): void => { this.homeHeader(); }
        }).width('100%').layoutWeight(1)
      }.width('100%').height('100%').backgroundColor(T.background)
      AIFloatingButton({
        showSummarize: false,
        onChatAction: (): void => this.dialogController.open(),
        onBackToTopAction: (): void => {
          this.waterFlowScroller.scrollTo({
            xOffset: 0, yOffset: 0, animation: { duration: 450, curve: Curve.FastOutSlowIn }
          });
        }
      })
    }.width('100%').height('100%').backgroundColor(T.background)
  }

  @Builder
  private homeHeader() {
    Column({ space: 11 }) {
      Row({ space: 8 }) {
        Image($r('app.media.orange_brand_mark')).width(30).height(30).objectFit(ImageFit.Contain)
          .accessibilityText('橙白商城标志')
        Text('橙白').fontSize(26).fontWeight(FontWeight.Bold).fontColor(T.text).letterSpacing(-1)
        Text('日常好物，慢慢挑').fontSize(11).fontColor(T.muted)
        Blank()
        Stack() {
          SymbolGlyph($r('sys.symbol.bag')).fontSize(24).fontColor([T.text])
        }.width(38).height(38).onClick(() => router.pushUrl({ url: 'pages/CartPage' }))
      }.width('100%').height(38).alignItems(VerticalAlign.Center)
      SearchComponent({ searchKeyword: $searchKeyword })
      ClassifyComponent({ selectedIndex: $channelIndex })
      CategoryGridComponent({ onSelect: (category: CategoryItem) => this.selectCategory(category) })
      this.showcase()
      this.couponStrip()
      this.highlightCards()
      this.recommendationHeader()
    }
    .width('100%').padding({ left: 12, right: 12, top: 4, bottom: 6 })
    .backgroundColor(T.background)
  }

  @Builder
  private showcase() {
    Row() {
      Column({ space: 7 }) {
        Text('生活焕新季').fontSize(11).fontColor(T.heroText)
        Text('换新好物').fontSize(24).fontWeight(FontWeight.Bold).fontColor(T.heroText)
        Text('一站买齐').fontSize(24).fontWeight(FontWeight.Bold).fontColor(T.heroText)
        Button('逛逛精选 →').height(30).fontSize(11).fontWeight(FontWeight.Medium)
          .fontColor(T.white).backgroundColor(T.accent).borderRadius(16)
          .onClick((): void => this.selectRecommendation(0))
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Image($r('app.media.orange_headphones')).width(132).height(132)
        .objectFit(ImageFit.Contain)
    }.width('100%').height(154).padding({ left: 16, right: 8 })
      .borderRadius(14).backgroundColor(T.hero).clip(true)
  }

  @Builder
  private couponStrip() {
    Row({ space: 8 }) {
      Image($r('app.media.orange_ic_coupon')).width(18).height(18)
      Text('好礼券').fontSize(12).fontWeight(FontWeight.Medium).fontColor(T.accent)
      Blank()
      Text('领券享好价').fontSize(13).fontWeight(FontWeight.Bold).fontColor(T.accent)
      Text('│').fontSize(11).fontColor(T.border)
      Text('查看券包').fontSize(11).fontColor(T.muted)
      Text('→').fontSize(14).fontColor(T.accent)
    }.width('100%').height(38).padding({ left: 4, right: 6 })
      .accessibilityText('查看优惠券').onClick(() => router.pushUrl({ url: 'pages/CouponListPage' }))
  }

  @Builder
  private highlightCards() {
    Row({ space: 9 }) {
      Column({ space: 8 }) {
        Row() {
          Text('今日好价').fontSize(15).fontWeight(FontWeight.Bold).fontColor(T.text)
          Blank()
          Text('↗').fontSize(16).fontColor(T.muted)
        }.width('100%')
        Row({ space: 4 }) {
          Image($r('app.media.orange_plant')).width(53).height(53).objectFit(ImageFit.Contain)
          Blank()
          Text('¥79').fontSize(21).fontWeight(FontWeight.Bold).fontColor(T.accent)
        }.width('100%').layoutWeight(1)
      }.layoutWeight(1).height(104).padding(10).backgroundColor(T.white)
        .border({ width: 1, color: T.border, radius: 12 }).onClick(() => this.selectRecommendation(2))
      Column({ space: 8 }) {
        Row() {
          Text('品质新选').fontSize(15).fontWeight(FontWeight.Bold).fontColor(T.text)
          Blank()
          Text('↗').fontSize(16).fontColor(T.muted)
        }.width('100%')
        Row({ space: 4 }) {
          Image($r('app.media.orange_speaker')).width(53).height(53).objectFit(ImageFit.Contain)
          Blank()
          Text('¥249').fontSize(21).fontWeight(FontWeight.Bold).fontColor(T.accent)
        }.width('100%').layoutWeight(1)
      }.layoutWeight(1).height(104).padding(10).backgroundColor(T.white)
        .border({ width: 1, color: T.border, radius: 12 }).onClick(() => this.channelIndex = 1)
    }.width('100%')
  }

  @Builder
  private recommendationHeader() {
    Column({ space: 8 }) {
      Row({ space: 7 }) {
        Text('为你推荐').fontSize(20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Text(waterFlowData.length + ' 件精选').fontSize(11).fontColor(T.muted)
        Blank()
        Text('查看全部  ↗').fontSize(11).fontColor(T.muted)
          .onClick(() => AppStorage.setOrCreate('switchToTab', 1))
      }.width('100%').height(28)
      Row({ space: 24 }) {
        ForEach(['综合推荐', '新品', '好价', '收藏'], (label: string, index: number) => {
          Column({ space: 5 }) {
            Text(label).fontSize(12).fontWeight(this.recommendationIndex === index ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.recommendationIndex === index ? T.accent : T.muted)
            Row().width(24).height(2).backgroundColor(this.recommendationIndex === index ? T.accent : Color.Transparent)
          }.height(28).justifyContent(FlexAlign.Center).onClick(() => {
            if (index === 3) router.pushUrl({ url: 'pages/FavoritesPage' });
            else this.selectRecommendation(index);
          })
        }, (label: string) => label)
      }.width('100%')
    }.width('100%').margin({ top: 2, bottom: 2 })
  }
}

@Entry
@Component
struct HomePage {
  build() {
    Column() { HomeView() }.width('100%').height('100%')
  }
}
