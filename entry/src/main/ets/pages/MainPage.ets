
import router from '@ohos.router';
import { HomeView } from './HomePage';
import { CartView } from './CartPage';
import { ProfileView } from './ProfilePage';
import { MessagePage } from './MessagePage';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { MessageManager } from '../common/utils/MessageManager';
import { UserManager } from '../common/utils/UserManager';

@Entry
@Component
struct MainPage {
  @State currentIndex: number = 0;
  @State unreadMessageCount: number = 0;
  @StorageLink('switchToTab') @Watch('onSwitchTabChange') switchToTab: number = -1;
  private tabsController: TabsController = new TabsController();
  private updateTimer: number = -1;

  // 监听 Tab 切换请求
  onSwitchTabChange(): void {
    if (this.switchToTab >= 0 && this.switchToTab <= 3) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1; // 重置
    }
  }

  async aboutToAppear(): Promise<void> {
    // 检查是否有传入的 tabIndex 参数
    const params = router.getParams() as Record<string, number> | null;
    if (params && params.tabIndex !== undefined) {
      this.currentIndex = params.tabIndex;
      this.tabsController.changeIndex(this.currentIndex);
    }
    
    // Initialize global refresh flags
    AppStorage.setOrCreate('messagePageRefresh', 0);
    AppStorage.setOrCreate('profilePageRefresh', 0);
    AppStorage.setOrCreate('switchToTab', -1);
    
    await this.updateUnreadCount();
    
    // Update unread count every 3 seconds
    this.updateTimer = setInterval(async () => {
      await this.updateUnreadCount();
    }, 3000);
  }

  // 页面显示时（包括从其他页面返回），刷新当前Tab数据
  onPageShow(): void {
    console.log('MainPage: onPageShow, currentIndex =', this.currentIndex);
    
    // 检查是否需要切换到指定Tab（从其他页面返回时）
    if (this.switchToTab >= 0 && this.switchToTab <= 3) {
      this.currentIndex = this.switchToTab;
      this.tabsController.changeIndex(this.switchToTab);
      this.switchToTab = -1; // 重置
    }
    
    // 如果当前在"我的"Tab，触发刷新
    if (this.currentIndex === 3) {
      const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
      AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
    }
    // 如果当前在"消息"Tab，触发刷新
    if (this.currentIndex === 1) {
      this.updateUnreadCount();
      const currentFlag = AppStorage.get<number>('messagePageRefresh') || 0;
      AppStorage.set<number>('messagePageRefresh', currentFlag + 1);
    }
  }

  aboutToDisappear(): void {
    if (this.updateTimer !== -1) {
      clearInterval(this.updateTimer);
    }
  }

  async updateUnreadCount(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.unreadMessageCount = await MessageManager.getUnreadCount(user.username);
    }
  }

  build() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
      // Tab 1: Home
      TabContent() {
        HomeView()
      }
      .tabBar(this.TabBuilder(0, '首页', $r('app.media.ic_tab_home'), 0))

      // Tab 2: Message
      TabContent() {
        MessagePage()
      }
      .tabBar(this.TabBuilder(1, '消息', $r('app.media.ic_tab_message'), this.unreadMessageCount))

      // Tab 3: Cart
      TabContent() {
        CartView({ showBackButton: false })
      }
      .tabBar(this.TabBuilder(2, '购物车', $r('app.media.ic_tab_cart'), 0))

      // Tab 4: Profile
      TabContent() {
        ProfileView()
      }
      .tabBar(this.TabBuilder(3, '我的', $r('app.media.ic_tab_profile'), 0))
    }
    .backgroundColor(Color.White)
    .barMode(BarMode.Fixed)
    .scrollable(false)
    .onChange((index: number) => {
      this.currentIndex = index;
      // Refresh unread count and message list when switching to message tab
      if (index === 1) {
        console.log('MainPage: Switching to message tab, triggering refresh');
        this.updateUnreadCount();
        // Trigger MessagePage refresh by updating global storage
        const currentFlag = AppStorage.get<number>('messagePageRefresh') || 0;
        AppStorage.set<number>('messagePageRefresh', currentFlag + 1);
      }
      // Refresh profile data when switching to profile tab
      if (index === 3) {
        console.log('MainPage: Switching to profile tab, triggering refresh');
        const currentFlag = AppStorage.get<number>('profilePageRefresh') || 0;
        AppStorage.set<number>('profilePageRefresh', currentFlag + 1);
      }
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource, badgeCount: number) {
    Column() {
      Stack() {
        Image(icon)
          .width(24)
          .height(24)
          .objectFit(ImageFit.Contain)
          .fillColor(this.currentIndex === index ? '#FF9500' : '#999999')

        // Show badge only if unread count > 0 and this is the message tab
        if (index === 1 && badgeCount > 0) {
          Circle()
            .width(18)
            .height(18)
            .fill('#FF4D4D')
            .align(Alignment.TopEnd)
            .margin({ top: -4, right: -4 })

          Text((badgeCount > 99 ? '99+' : badgeCount.toString()))
            .fontColor(Color.White)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .align(Alignment.Center)
            .width(18)
            .height(18)
            .align(Alignment.TopEnd)
            .margin({ top: -4, right: -4 })
        }
      }
      .width(24)
      .height(24)
      .margin({ bottom: 4 })
      
      Text(name)
        .fontColor(this.currentIndex === index ? '#FF9500' : '#999999')
        .fontSize(10)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.White)
  }
}
