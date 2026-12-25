import { HomeView } from './HomePage';
import { CartView } from './CartPage';
import { ProfileView } from './ProfilePage';
import { CategoryPage } from './CategoryPage';
import { BenefitsView } from './BenefitsPage';
import { SellerWorkspace } from './SellerWorkspacePage';
import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ICartItemData } from '../common/utils/CartManager';
import ActionIcon from '../view/ActionIcon';
import { openPendingPromotion } from '../common/utils/PromotionNavigator';

@Entry
@Component
struct MainPage {
  @State currentIndex: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('accountMode') @Watch('onAccountModeChanged') accountMode: string = 'customer';
  @StorageProp('shopping_cart_list') cartList: ICartItemData[] = [];
  @StorageLink('bottomRectHeight') bottomRectHeight: number = 0;
  @StorageLink('switchToTab') @Watch('onSwitchTabChange') switchToTab: number = -1;
  private tabsController: TabsController = new TabsController();

  onAccountModeChanged(): void {
    if (this.accountMode === 'seller') {
      this.currentIndex = 0;
    } else {
      this.currentIndex = 0;
      try { this.tabsController.changeIndex(0); } catch (_) {}
    }
  }

  onSwitchTabChange(): void {
    if (this.switchToTab >= 0 && this.switchToTab <= 4) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1;
    }
  }

  aboutToAppear(): void {
    AppStorage.setOrCreate('profilePageRefresh', 0);
    AppStorage.setOrCreate('switchToTab', -1);
    const params = router.getParams() as Record<string, number>;
    if (params && params.tabIndex >= 0 && params.tabIndex <= 4) {
      this.currentIndex = params.tabIndex;
    }
  }

  onPageShow(): void {
    AppStorage.setOrCreate('cartPageRefresh', (AppStorage.get<number>('cartPageRefresh') || 0) + 1);
    if (this.accountMode !== 'seller') {
      openPendingPromotion().then((opened: boolean) => {
        if (!opened) this.getUIContext().getPromptAction().showToast({ message: '活动暂未打开，可从首页再次进入' });
      });
    }
    if (this.switchToTab >= 0 && this.switchToTab <= 4) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1;
    }
    if (this.currentIndex === 4) {
      const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
      AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
    }
  }

  build() {
    if (this.accountMode === 'seller') {
      SellerWorkspace()
    } else {
      this.buyerTabs()
    }
  }

  @Builder
  buyerTabs() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController, index: this.currentIndex }) {
      TabContent() { HomeView() }
        .tabBar(this.TabBuilder(0, '首页', $r('app.media.orange_nav_home'), $r('app.media.orange_nav_home_active')))
      TabContent() { CategoryPage() }
        .tabBar(this.TabBuilder(1, '分类', $r('app.media.orange_nav_category'), $r('app.media.orange_nav_category_active')))
      TabContent() { BenefitsView({ embedded: true }) }
        .tabBar(this.BenefitsTabBuilder())
      TabContent() { CartView({ showBackButton: false }) }
        .tabBar(this.TabBuilder(3, '购物车', $r('app.media.orange_nav_cart'), $r('app.media.orange_nav_cart_active')))
      TabContent() { ProfileView() }
        .tabBar(this.TabBuilder(4, '我的', $r('app.media.orange_nav_profile'), $r('app.media.orange_nav_profile_active')))
    }
    .backgroundColor(T.background)
    .barMode(BarMode.Fixed)
    .barHeight(this.careMode ? 80 : 64)
    .padding({ bottom: this.getUIContext().px2vp(this.bottomRectHeight) })
    .scrollable(false)
    .onChange((index: number) => {
      this.currentIndex = index;
      if (index === 3) AppStorage.setOrCreate('cartPageRefresh', (AppStorage.get<number>('cartPageRefresh') || 0) + 1);
      if (index === 4) {
        const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
        AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
      }
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource, selectedIcon: Resource) {
    Column({ space: 1 }) {
      ActionIcon({ icon: this.currentIndex === index ? selectedIcon : icon, iconSize: this.careMode ? 28 : 24,
        selected: this.currentIndex === index, count: index === 3 ? this.cartCount() : 0 })
      Text(name).fontColor(this.currentIndex === index ? T.accent : T.muted)
        .fontSize(this.careMode ? 18 : 12).lineHeight(this.careMode ? 24 : 17)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .width('100%').maxLines(1).textAlign(TextAlign.Center)
    }.width('100%').height(this.careMode ? 80 : 64).justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center).backgroundColor(T.white)
      .accessibilityText(name + (index === 3 && this.cartCount() > 0 ? '，' + this.cartCount() + '件商品' : '') +
        (this.currentIndex === index ? '，已选中' : ''))
  }

  /**
   * The 福利 entry sits between 分类 and 购物车 as a raised, glowing gradient pill
   * so it reads bigger and brighter than the other four tabs.
   */
  @Builder
  BenefitsTabBuilder() {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column({ space: 1 }) {
          Row() {
            Image($r('app.media.orange_ic_coupon')).width(this.careMode ? 28 : 24).height(this.careMode ? 28 : 24)
              .objectFit(ImageFit.Contain)
          }.width(this.careMode ? 38 : 32).height(this.careMode ? 38 : 32)
            .justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
            .backgroundColor('#33FFFFFF').borderRadius(16)
            .border({ width: 1, color: '#66FFFFFF' })
          Text('福利').fontSize(this.careMode ? 20 : 14).lineHeight(this.careMode ? 25 : 19)
            .fontWeight(FontWeight.Bold).fontColor('#FFFFFF').maxLines(1)
        }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        Text('✦').fontSize(this.careMode ? 16 : 13).fontColor('#FFF2B0')
      }
      .width(this.careMode ? 78 : 68).height(this.careMode ? 68 : 58)
      .linearGradient({ angle: 140, colors: [['#FF8A4C', 0], ['#F2561D', 0.55], ['#D92E12', 1]] })
      .borderRadius(22)
      .border({ width: 1.5, color: '#FFE5A6' })
      .shadow({ color: this.currentIndex === 2 ? '#88F0461A' : '#55F0461A', radius: 18, offsetY: 5 })
      .scale({ x: this.currentIndex === 2 ? 1.08 : 1, y: this.currentIndex === 2 ? 1.08 : 1 })
      .translate({ y: this.careMode ? -10 : -8 })
    }.width('100%').height(this.careMode ? 80 : 64).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(T.white)
      .accessibilityText('福利' + (this.currentIndex === 2 ? '，已选中' : ''))
  }

  private cartCount(): number {
    return this.cartList.reduce((sum: number, item: ICartItemData) => sum + item.quantity, 0);
  }
}
