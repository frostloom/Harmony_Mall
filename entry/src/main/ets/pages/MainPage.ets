import { HomeView } from './HomePage';
import { CartView } from './CartPage';
import { ProfileView } from './ProfilePage';
import { CategoryPage } from './CategoryPage';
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
  @StorageProp('shopping_cart_list') cartList: ICartItemData[] = [];
  @StorageLink('bottomRectHeight') bottomRectHeight: number = 0;
  @StorageLink('switchToTab') @Watch('onSwitchTabChange') switchToTab: number = -1;
  private tabsController: TabsController = new TabsController();

  onSwitchTabChange(): void {
    if (this.switchToTab >= 0 && this.switchToTab <= 3) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1;
    }
  }

  aboutToAppear(): void {
    AppStorage.setOrCreate('profilePageRefresh', 0);
    AppStorage.setOrCreate('switchToTab', -1);
    const params = router.getParams() as Record<string, number>;
    if (params && params.tabIndex >= 0 && params.tabIndex <= 3) {
      this.currentIndex = params.tabIndex;
    }
  }

  onPageShow(): void {
    AppStorage.setOrCreate('cartPageRefresh', (AppStorage.get<number>('cartPageRefresh') || 0) + 1);
    openPendingPromotion().then((opened: boolean) => {
      if (!opened) this.getUIContext().getPromptAction().showToast({ message: '活动暂未打开，可从首页再次进入' });
    });
    if (this.switchToTab >= 0 && this.switchToTab <= 3) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1;
    }
    if (this.currentIndex === 3) {
      const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
      AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
    }
  }

  build() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController, index: this.currentIndex }) {
      TabContent() { HomeView() }
        .tabBar(this.TabBuilder(0, '首页', $r('app.media.orange_nav_home'), $r('app.media.orange_nav_home_active')))
      TabContent() { CategoryPage() }
        .tabBar(this.TabBuilder(1, '分类', $r('app.media.orange_nav_category'), $r('app.media.orange_nav_category_active')))
      TabContent() { CartView({ showBackButton: false }) }
        .tabBar(this.TabBuilder(2, '购物车', $r('app.media.orange_nav_cart'), $r('app.media.orange_nav_cart_active')))
      TabContent() { ProfileView() }
        .tabBar(this.TabBuilder(3, '我的', $r('app.media.orange_nav_profile'), $r('app.media.orange_nav_profile_active')))
    }
    .backgroundColor(T.background)
    .barMode(BarMode.Fixed)
    .barHeight(this.careMode ? 80 : 64)
    .padding({ bottom: this.getUIContext().px2vp(this.bottomRectHeight) })
    .scrollable(false)
    .onChange((index: number) => {
      this.currentIndex = index;
      if (index === 2) AppStorage.setOrCreate('cartPageRefresh', (AppStorage.get<number>('cartPageRefresh') || 0) + 1);
      if (index === 3) {
        const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
        AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
      }
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource, selectedIcon: Resource) {
    Column({ space: 1 }) {
      ActionIcon({ icon: this.currentIndex === index ? selectedIcon : icon, iconSize: this.careMode ? 28 : 24,
        selected: this.currentIndex === index, count: index === 2 ? this.cartCount() : 0 })
      Text(name).fontColor(this.currentIndex === index ? T.accent : T.muted)
        .fontSize(this.careMode ? 18 : 12).lineHeight(this.careMode ? 24 : 17)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .width('100%').maxLines(1).textAlign(TextAlign.Center)
    }.width('100%').height(this.careMode ? 80 : 64).justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center).backgroundColor(T.white)
      .accessibilityText(name + (index === 2 && this.cartCount() > 0 ? '，' + this.cartCount() + '件商品' : '') +
        (this.currentIndex === index ? '，已选中' : ''))
  }

  private cartCount(): number {
    return this.cartList.reduce((sum: number, item: ICartItemData) => sum + item.quantity, 0);
  }
}
