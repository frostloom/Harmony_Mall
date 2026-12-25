import router from '@ohos.router';
import { CategoryItem } from '../viewmodel/CategoryItem';
import { Theme as T } from '../common/constants/Theme';
import SearchComponent from '../view/SearchComponent';
import ClassifyComponent from '../view/ClassifyComponent';
import CategoryGridComponent from '../view/CategoryGridComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import HomePromotionBlock from '../view/HomePromotionBlock';
import PromotionStrip from '../view/PromotionStrip';

@Component
export struct HomeView {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('accountMode') accountMode: string = 'customer';
  @State searchKeyword: string = '';
  @State emptyKeyword: string = '';
  @State titleIndex: number = 0;
  @State @Watch('onChannelChanged') channelIndex: number = 0;
  @State recommendationIndex: number = 0;
  @State sortOrder: string = '';
  @State refreshRequest: number = 0;
  private waterFlowScroller: Scroller = new Scroller();

  private openAiAssistant(): void {
    AppStorage.setOrCreate('aiAssistantOpen', true);
  }

  private selectCategory(category: CategoryItem): void {
    if (category.id === -1) router.pushUrl({ url: 'pages/BenefitsPage', params: { tab: 1 } });
    else if (category.id === -2) router.pushUrl({ url: 'pages/FavoritesPage' });
    else if (category.id === -3) router.pushUrl({ url: 'pages/AiProductsPage' });
    else router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '', categoryIndex: category.id } });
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
        Image($r('app.media.haowu_brand_mark')).width(27).height(27).objectFit(ImageFit.Contain)
        Text('好物商城').fontSize(this.careMode ? 24 : 21).fontWeight(FontWeight.Bold).fontColor(T.text)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.accountMode === 'seller') {
          Text('商家版').fontSize(this.careMode ? 14 : 10).fontColor(T.accent)
            .padding({ left: 7, right: 7, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
            .margin({ right: 4 })
        }
        Blank()
        if (!this.careMode) {
          Button('购物帮助', { type: ButtonType.Normal }).height(44).fontSize(13)
            .padding({ left: 8, right: 8 })
            .fontColor(T.muted).backgroundColor(Color.Transparent).borderRadius(12).onClick(() => this.openAiAssistant())
        }
        Button(this.careMode ? '大字版 · 设置' : '偏好', { type: ButtonType.Normal })
          .padding({ left: 8, right: 8 })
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
      PromotionStrip({ promotionId: 'good-price', dismissKey: 'homePromotionClosed' })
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
          this.featureStrip()
          HomePromotionBlock()
        }
      }
      this.recommendationHeader()
    }.width('100%').padding({ left: 12, right: 12, bottom: 8, top: 4 })
  }

  @Builder
  private featureCard(label: string, hint: string, url: string, highlight: boolean = false) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Text(label).fontSize(this.careMode ? 20 : 15).fontWeight(FontWeight.Bold)
          .fontColor(highlight ? T.white : T.text).maxLines(1)
        Text(hint).fontSize(this.careMode ? 15 : 10).fontColor(highlight ? '#FFE8DB' : T.muted)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Start)
        .padding({ left: 12, right: 8 })
    }.layoutWeight(1).height(this.careMode ? 76 : 62).padding(0)
      .backgroundColor(highlight ? T.accent : T.white).borderRadius(14)
      .border(highlight ? { width: 0 } : { width: 0.5, color: T.border })
      .onClick(() => router.pushUrl({ url: url }))
  }

  @Builder
  private featureStrip() {
    Column({ space: 8 }) {
      Row() {
        Text('精选服务').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Text('更多商城能力').fontSize(this.careMode ? 15 : 11).fontColor(T.subtle)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 8 }) {
        this.featureCard('福利', '秒杀 · 优惠券', 'pages/BenefitsPage', this.accountMode !== 'seller')
        this.featureCard('AI 权益', 'Token 充值 / 月卡', 'pages/AiProductsPage')
      }.width('100%')
      Row({ space: 8 }) {
        this.featureCard('AI 服务', '余额 · 套餐 · 密钥', 'pages/AiTokenPage')
        this.featureCard('商家中心', '开店与订单履约', 'pages/SellerCenterPage', this.accountMode === 'seller')
      }.width('100%')
    }.width('100%').padding(12).backgroundColor(T.white).borderRadius(18)
  }

  @Builder
  private careShortcuts() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Button('分类', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .accessibilityText('全部商品分类')
          .fontColor(T.text).backgroundColor(T.white).borderRadius(14).onClick(() => AppStorage.setOrCreate('switchToTab', 1))
        Button('收藏', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .accessibilityText('我的收藏')
          .fontColor(T.text).backgroundColor(T.white).borderRadius(14).onClick(() => router.pushUrl({ url: 'pages/FavoritesPage' }))
        Button('小奶客服', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .accessibilityText('小奶客服')
          .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(14).onClick(() => this.openAiAssistant())
      }.width('100%')
      Row({ space: 10 }) {
        Button('福利', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .fontColor(T.white).backgroundColor(T.accent).borderRadius(14)
          .onClick(() => router.pushUrl({ url: 'pages/BenefitsPage' }))
        Button('AI 权益', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .fontColor(T.text).backgroundColor(T.white).borderRadius(14)
          .onClick(() => router.pushUrl({ url: 'pages/AiProductsPage' }))
        Button('AI 服务', { type: ButtonType.Normal }).layoutWeight(1).height(58).fontSize(20).padding({ left: 6, right: 6 })
          .fontColor(T.text).backgroundColor(T.white).borderRadius(14)
          .onClick(() => router.pushUrl({ url: 'pages/AiTokenPage' }))
      }.width('100%')
      Button('商家中心', { type: ButtonType.Normal }).width('100%').height(58).fontSize(20)
        .fontColor(T.text).backgroundColor(T.white).borderRadius(14).onClick(() => router.pushUrl({ url: 'pages/SellerCenterPage' }))
    }.width('100%')
  }

  @Builder
  private recommendationHeader() {
    Column({ space: 4 }) {
      Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center, justifyContent: FlexAlign.SpaceBetween }) {
        Text(this.channelIndex === 0 ? '为你发现' : ['为你发现', '品质好物', '新鲜上架', '好价精选'][this.channelIndex])
          .fontSize(this.careMode ? 25 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Row() {
          if (this.channelIndex !== 3 && this.sortOrder !== 'asc' && this.sortOrder !== 'desc') {
            Button('换一批', { type: ButtonType.Normal }).fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
              .height(44).padding({ left: 8, right: 8 }).backgroundColor(Color.Transparent).borderRadius(12)
              .accessibilityText('刷新推荐，换一批商品').onClick(() => this.refreshRequest += 1)
          }
          Button('全部好物 ›', { type: ButtonType.Normal }).fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
            .height(44).padding({ left: 8, right: 8 }).backgroundColor(Color.Transparent).borderRadius(12)
            .onClick(() => AppStorage.setOrCreate('switchToTab', 1))
        }
      }.width('100%')
      if (this.channelIndex === 0) {
        Row({ space: 8 }) {
          ForEach(['推荐', '上新', '价格优先'], (label: string, index: number) => {
            Button(label, { type: ButtonType.Normal }).height(this.careMode ? 48 : 36).layoutWeight(1)
              .padding({ left: 6, right: 6 })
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
