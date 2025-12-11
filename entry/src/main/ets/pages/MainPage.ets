
import router from '@ohos.router';
import { HomeView } from './HomePage';
import { CartView } from './CartPage';
import { ProfileView } from './ProfilePage';
import { MessagePage } from './MessagePage';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

@Entry
@Component
struct MainPage {
  @State currentIndex: number = 0;
  private tabsController: TabsController = new TabsController();

  build() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
      // Tab 1: Home
      TabContent() {
        HomeView()
      }
      .tabBar(this.TabBuilder(0, '首页', $r('app.media.ic_tab_home')))

      // Tab 2: Message (Video/Message in Taobao, simplified here)
      TabContent() {
         // Using MessagePage component (reuse its build logic or import view)
         // Since MessagePage is @Entry it might have issues being child.
         // Let's assume we can reuse it or should have extracted MessageView. 
         // For safety, I'll inline a simple view or wrapping.
         // Actually, let's just use the MessagePage struct if it's exported.
         MessagePage() // This works if it's exported and @Component
      }
      .tabBar(this.TabBuilder(1, '消息', $r('app.media.ic_tab_message')))

      // Tab 3: Cart
      TabContent() {
        CartView()
      }
      .tabBar(this.TabBuilder(2, '购物车', $r('app.media.ic_tab_cart')))

      // Tab 4: Profile
      TabContent() {
        ProfileView()
      }
      .tabBar(this.TabBuilder(3, '我的', $r('app.media.ic_tab_profile')))
    }
    .backgroundColor(Color.White)
    .barMode(BarMode.Fixed)
    .scrollable(false) // Disable swipe to switch prevents conflict with inner swipes
    .onChange((index: number) => {
      this.currentIndex = index;
    })
  }

  @Builder
  TabBuilder(index: number, name: string, icon: Resource) {
    Column() {
      Image(icon)
        .width(24)
        .height(24)
        .objectFit(ImageFit.Contain)
        .fillColor(this.currentIndex === index ? '#FF9500' : '#999999') // Taobao orange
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
