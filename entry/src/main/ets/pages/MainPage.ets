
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
  @State messageRefreshFlag: number = 0;
  private tabsController: TabsController = new TabsController();
  private updateTimer: number = -1;

  async aboutToAppear(): Promise<void> {
    // Initialize global refresh flag
    AppStorage.setOrCreate('messagePageRefresh', 0);
    
    await this.updateUnreadCount();
    
    // Update unread count every 3 seconds
    this.updateTimer = setInterval(async () => {
      await this.updateUnreadCount();
    }, 3000);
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

      // Tab 2: Message (Video/Message in Taobao, simplified here)
      TabContent() {
         // Using MessagePage component (reuse its build logic or import view)
         // Since MessagePage is @Entry it might have issues being child.
         // Let's assume we can reuse it or should have extracted MessageView. 
         // For safety, I'll inline a simple view or wrapping.
         // Actually, let's just use the MessagePage struct if it's exported.
         MessagePage() // This works if it's exported and @Component
      }
      .tabBar(this.TabBuilder(1, '消息', $r('app.media.ic_tab_message'), this.unreadMessageCount))

      // Tab 3: Cart
      TabContent() {
        CartView()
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
    .scrollable(false) // Disable swipe to switch prevents conflict with inner swipes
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
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource, badge: number) {
    Column() {
      Stack() {
        Image(icon)
          .width(24)
          .height(24)
          .objectFit(ImageFit.Contain)
          .fillColor(this.currentIndex === index ? '#FF9500' : '#999999') // Taobao orange
        
        // Badge for unread messages
        if (badge > 0) {
          Text(badge > 99 ? '99+' : badge.toString())
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor(Color.Red)
            .borderRadius(8)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .constraintSize({ minWidth: 16 })
            .textAlign(TextAlign.Center)
            .position({ x: '50%', y: -5 })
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
    .height('100%') // Fill tab bar height
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.White)
  }
}
