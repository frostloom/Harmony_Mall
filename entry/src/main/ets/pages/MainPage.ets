import { HomeView } from './HomePage';
import { CartView } from './CartPage';
import { ProfileView } from './ProfilePage';
import { CategoryPage } from './CategoryPage';
import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';

@Entry
@Component
struct MainPage {
  @State currentIndex: number = 0;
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
        .tabBar(this.TabBuilder(0, '首页', $r('app.media.ic_tab_home')))
      TabContent() { CategoryPage() }
        .tabBar(this.TabBuilder(1, '分类', $r('app.media.orange_ic_categories')))
      TabContent() { CartView({ showBackButton: false }) }
        .tabBar(this.TabBuilder(2, '购物车', $r('app.media.ic_tab_cart')))
      TabContent() { ProfileView() }
        .tabBar(this.TabBuilder(3, '我的', $r('app.media.ic_tab_profile')))
    }
    .backgroundColor(T.background)
    .barMode(BarMode.Fixed)
    .barHeight(60)
    .padding({ bottom: this.getUIContext().px2vp(this.bottomRectHeight) })
    .scrollable(false)
    .onChange((index: number) => {
      this.currentIndex = index;
      if (index === 3) {
        const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
        AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
      }
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource) {
    Column({ space: 3 }) {
      Stack() {
        if (this.currentIndex === index) {
          Row().width(32).height(26).borderRadius(13).backgroundColor(T.accentSoft).align(Alignment.Center)
        }
        Image(icon).width(23).height(23).objectFit(ImageFit.Contain)
          .fillColor(this.currentIndex === index ? T.accent : T.muted).align(Alignment.Center)
      }.width(38).height(28)
      Text(name).fontColor(this.currentIndex === index ? T.accent : T.muted)
        .fontSize(10).fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }.width('100%').height('100%').justifyContent(FlexAlign.Center).backgroundColor(T.white)
  }
}
