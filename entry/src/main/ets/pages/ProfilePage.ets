import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { UserManager } from '../common/utils/UserManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { FootprintManager } from '../common/utils/FootprintManager';
import { FollowManager } from '../common/utils/FollowManager';
import { MessageManager } from '../common/utils/MessageManager';
import { getUnusedCouponCount } from '../common/utils/CouponManager';
import { IOrder } from '../common/utils/OrderManager';
import { filterProfileOrders, profileCount } from '../viewmodel/ProfileDashboardModel';
import WaterFlowComponent from '../view/WaterFlowComponent';
import AIChatDialog from '../view/AIChatDialog';

@Component
export struct ProfileView {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('orders_list') orders: IOrder[] = [];
  @StorageProp('profilePageRefresh') @Watch('reload') refreshFlag: number = 0;
  @StorageProp('favoriteUpdateTrigger') @Watch('refreshFavorites') favoriteTrigger: number = 0;
  @State username: string = '';
  @State nickname: string = '';
  @State avatar: string = '';
  @State memberLevel: number = 1;
  @State points: number = 0;
  @State favoriteCount: number = 0;
  @State footprintCount: number = 0;
  @State followCount: number = 0;
  @State couponCount: number = 0;
  @State unreadCount: number = 0;
  @State statsReady: boolean = false;
  @State keyword: string = '';
  @State category: number = 0;
  @State recommendation: number = 0;
  private loadGeneration: number = 0;
  private scroller: Scroller = new Scroller();
  private helpDialog: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(), alignment: DialogAlignment.Center, customStyle: true, autoCancel: true
  });

  aboutToAppear(): void { this.reload(); }
  aboutToDisappear(): void { this.loadGeneration += 1; }

  reload(): void { this.loadProfile(); }
  private async loadProfile(): Promise<void> {
    const generation = ++this.loadGeneration;
    try {
      const user = await UserManager.getCurrentUser();
      if (generation !== this.loadGeneration || !user) return;
      if (this.username !== user.username) this.statsReady = false;
      this.username = user.username;
      this.nickname = user.nickname || user.username;
      this.avatar = user.avatar || '';
      this.memberLevel = user.memberLevel || 1;
      this.points = user.points || 0;
      await Promise.all([
        getUnusedCouponCount().then((count: number) => { if (generation === this.loadGeneration) this.couponCount = count; }),
        FavoritesManager.getFavoritesByUsername(user.username).then((items) => { if (generation === this.loadGeneration) this.favoriteCount = items.length; }),
        FootprintManager.getFootprintCount(user.username).then((count: number) => { if (generation === this.loadGeneration) this.footprintCount = count; }),
        FollowManager.getFollowStats().then((stats) => { if (generation === this.loadGeneration) this.followCount = stats.followingCount; }),
        MessageManager.getUnreadCount(user.username).then((count: number) => { if (generation === this.loadGeneration) this.unreadCount = count; })
      ]);
      if (generation === this.loadGeneration) this.statsReady = true;
    } catch (_) {
      if (generation === this.loadGeneration) this.getUIContext().getPromptAction().showToast({ message: '部分信息暂未更新，下拉可重试' });
    }
  }

  async refreshFavorites(): Promise<void> {
    if (!this.username) return;
    const user = this.username;
    try {
      const favorites = await FavoritesManager.getFavoritesByUsername(user);
      if (this.username === user) this.favoriteCount = favorites.length;
    } catch (_) {}
  }

  private openPage(url: string): void { router.pushUrl({ url: url }); }
  private openOrders(filter: string): void { router.pushUrl({ url: 'pages/OrderListPage', params: { filter: filter } }); }
  private count(value: number): string { return this.statsReady ? profileCount(value) : '—'; }

  @Builder
  private toolbarAction(label: string, icon: Resource, action: () => void, count: number = 0) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(icon).width(23).height(23).objectFit(ImageFit.Contain)
          if (count > 0) {
            Text(profileCount(count)).fontSize(10).fontColor(T.white).height(15).constraintSize({ minWidth: 15 })
              .padding({ left: 3, right: 3 }).backgroundColor(T.accent).borderRadius(8).translate({ x: 8, y: -4 })
          }
        }.width(30).height(26)
        Text(label).fontSize(this.careMode ? 16 : 10).fontColor(T.text)
      }.width('100%').height(this.careMode ? 66 : 54).justifyContent(FlexAlign.Center)
    }.width(this.careMode ? 64 : 50).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + (count > 0 ? '，' + count + '条未读' : '')).onClick(action)
  }

  @Builder
  private profileToolbar() {
    Row({ space: 4 }) {
      Image($r('app.media.orange_brand_mark')).width(this.careMode ? 30 : 27).height(this.careMode ? 30 : 27)
      Text('我的橙白').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text)
      Blank()
      this.toolbarAction('购物帮助', $r('app.media.orange_ui_headset'), (): void => { this.helpDialog.open(); })
      this.toolbarAction('消息', $r('app.media.orange_ui_message'), () => this.openPage('pages/MessagePage'), this.unreadCount)
      this.toolbarAction('设置', $r('app.media.orange_ui_settings'), () => this.openPage('pages/ExperienceSettingsPage'))
    }.width('100%').padding({ left: 14, right: 8, top: this.getUIContext().px2vp(this.topInset) + 3, bottom: 4 })
      .backgroundColor(T.header)
  }

  @Builder
  private metric(value: number, label: string, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 7 }) {
        Text(this.count(value)).fontSize(this.careMode ? 27 : 24).fontWeight(FontWeight.Bold).fontColor(T.text)
        Text(label).fontSize(this.careMode ? 18 : 12).fontColor(T.muted)
      }.height(this.careMode ? 88 : 74).width('100%').justifyContent(FlexAlign.Center)
    }.layoutWeight(1).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + '，' + this.count(value)).onClick(action)
  }

  @Builder
  private identityCard() {
    Column({ space: 12 }) {
      Button({ type: ButtonType.Normal }) {
        Row({ space: 13 }) {
          Image(this.avatar || $r('app.media.orange_brand_mark')).width(this.careMode ? 70 : 62).height(this.careMode ? 70 : 62)
            .objectFit(ImageFit.Cover).borderRadius(35).backgroundColor(T.header).padding(this.avatar ? 0 : 10)
          Column({ space: 8 }) {
            Text(this.nickname || '欢迎来到橙白').fontSize(this.careMode ? 26 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              Text('LV' + this.memberLevel + ' 会员').fontSize(this.careMode ? 16 : 11).fontColor(T.heroText)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor(T.hero).borderRadius(8).margin({ right: 8, bottom: 3 })
              Text(this.points + ' 积分').fontSize(this.careMode ? 16 : 11).fontColor(T.muted).padding({ top: 4, bottom: 4 })
            }.width('100%')
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text('›').fontSize(26).fontColor(T.subtle)
        }.width('100%')
      }.width('100%').backgroundColor(Color.Transparent).padding(0).borderRadius(12)
        .accessibilityText('编辑账户资料，' + this.nickname).onClick(() => this.openPage('pages/AccountSettingsPage'))
      Row() {
        this.metric(this.couponCount, '优惠券', () => this.openPage('pages/CouponListPage'))
        this.metric(this.favoriteCount, '收藏', () => this.openPage('pages/FavoritesPage'))
        this.metric(this.footprintCount, '足迹', () => this.openPage('pages/FootprintPage'))
        this.metric(this.followCount, '关注', () => this.openPage('pages/FollowListPage'))
      }.width('100%')
      Button({ type: ButtonType.Normal }) {
        Row({ space: 9 }) {
          Text('Aa').fontSize(this.careMode ? 24 : 19).fontWeight(FontWeight.Bold).fontColor(T.accent)
          Column({ space: 3 }) {
            Text(this.careMode ? '大字关怀，看得更清楚' : '让商城更合你的心意').fontSize(this.careMode ? 19 : 13)
              .fontWeight(FontWeight.Medium).fontColor(T.heroText)
            Text(this.careMode ? '更大的文字与操作按钮' : '浏览模式 · 兴趣品类，随时调整')
              .fontSize(this.careMode ? 16 : 10).fontColor(T.muted)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text('去设置 ›').fontSize(this.careMode ? 17 : 11).fontColor(T.accent)
        }.width('100%').padding(12)
      }.width('100%').padding(0).backgroundColor(T.header).borderRadius(12)
        .onClick(() => this.openPage('pages/ExperienceSettingsPage'))
    }.width('100%').padding(16).backgroundColor(T.white).borderRadius(20)
  }

  @Builder
  private orderShortcut(label: string, icon: Resource, filter: string, count: number, showCount: boolean = true) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 8 }) {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(icon).width(this.careMode ? 32 : 29).height(this.careMode ? 32 : 29)
          if (count > 0 && showCount) {
            Text(profileCount(count)).fontSize(10).fontColor(T.accent).height(17).constraintSize({ minWidth: 17 })
              .padding({ left: 3, right: 3 }).backgroundColor(T.white).border({ width: 1, color: T.accent })
              .borderRadius(9).translate({ x: 8, y: -6 })
          }
        }.height(35).width(35).alignContent(Alignment.Center)
        Text(label).fontSize(this.careMode ? 18 : 12).fontColor(T.text).maxLines(1)
      }.height(this.careMode ? 96 : 82).width('100%').justifyContent(FlexAlign.Center)
    }.width(this.careMode ? '50%' : '25%').padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + '，' + count + '笔订单').onClick(() => this.openOrders(filter))
  }

  @Builder
  private orderCard() {
    Column({ space: 6 }) {
      Row() {
        Text('我的订单').fontSize(this.careMode ? 24 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Button('全部 ›', { type: ButtonType.Normal }).height(44).fontSize(this.careMode ? 17 : 12)
          .fontColor(T.muted).backgroundColor(Color.Transparent).borderRadius(10).onClick(() => this.openOrders('all'))
      }.width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        this.orderShortcut('全部订单', $r('app.media.orange_ui_order'), 'all', this.orders.length)
        this.orderShortcut('已下单', $r('app.media.orange_ui_package'), 'active', filterProfileOrders(this.orders, 'active').length)
        this.orderShortcut('已取消', $r('app.media.orange_ui_cancel'), 'cancelled', filterProfileOrders(this.orders, 'cancelled').length)
        this.orderShortcut('再买一单', $r('app.media.orange_ui_rebuy'), 'active', filterProfileOrders(this.orders, 'active').length, false)
      }.width('100%')
    }.width('100%').padding({ left: 14, right: 14, top: 4, bottom: 8 }).backgroundColor(T.white).borderRadius(20)
  }

  @Builder
  private serviceLink(label: string, icon: Resource, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 6 }) {
        Image(icon).width(this.careMode ? 23 : 18).height(this.careMode ? 23 : 18)
        Text(label).fontSize(this.careMode ? 17 : 12).fontColor(T.text).maxLines(1)
      }.width('100%').height(this.careMode ? 50 : 43)
    }.width('100%').padding(0).backgroundColor(Color.Transparent).borderRadius(10).onClick(action)
  }

  @Builder
  private benefitsColumn() {
    Column({ space: 4 }) {
      Text('我的权益').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text('好券随手用').fontSize(this.careMode ? 16 : 10).fontColor(T.muted).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Image($r('app.media.orange_ic_coupon')).width(30).height(30)
          Text(this.count(this.couponCount) + ' 张可用券').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.heroText)
        }.width('100%').height(this.careMode ? 100 : 86).justifyContent(FlexAlign.Center)
      }.width('100%').padding(0).backgroundColor(T.header).borderRadius(12).margin({ top: 7, bottom: 4 })
        .onClick(() => this.openPage('pages/CouponListPage'))
      this.serviceLink('我的收藏', $r('app.media.orange_heart_outline'), () => this.openPage('pages/FavoritesPage'))
      this.serviceLink('浏览足迹', $r('app.media.orange_ui_history'), () => this.openPage('pages/FootprintPage'))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private shoppingColumn() {
    Column({ space: 4 }) {
      Text('购物服务').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text('随时找到帮助').fontSize(this.careMode ? 16 : 10).fontColor(T.muted).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Image($r('app.media.orange_ui_headset')).width(30).height(30)
          Text('购物帮手').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.text)
        }.width('100%').height(this.careMode ? 100 : 86).justifyContent(FlexAlign.Center)
      }.width('100%').padding(0).backgroundColor(T.background).borderRadius(12).margin({ top: 7, bottom: 4 })
        .onClick(() => this.helpDialog.open())
      this.serviceLink('我的消息', $r('app.media.orange_ui_message'), () => this.openPage('pages/MessagePage'))
      this.serviceLink('订单记录', $r('app.media.orange_ui_order'), () => this.openOrders('all'))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private preferencesColumn() {
    Column({ space: 4 }) {
      Text('个性设置').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text('照顾你的习惯').fontSize(this.careMode ? 16 : 10).fontColor(T.muted).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Text('Aa').fontSize(30).fontWeight(FontWeight.Medium).fontColor(T.accent)
          Text(this.careMode ? '大字关怀' : '标准浏览').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.heroText)
        }.width('100%').height(this.careMode ? 100 : 86).justifyContent(FlexAlign.Center)
      }.width('100%').padding(0).backgroundColor(T.header).borderRadius(12).margin({ top: 7, bottom: 4 })
        .onClick(() => this.openPage('pages/ExperienceSettingsPage'))
      this.serviceLink('浏览偏好', $r('app.media.orange_ui_settings'), () => this.openPage('pages/ExperienceSettingsPage'))
      this.serviceLink('账户资料', $r('app.media.orange_ui_account'), () => this.openPage('pages/AccountSettingsPage'))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private servicesCard() {
    if (this.careMode) {
      Column({ space: 12 }) {
        Row({ space: 14 }) {
          Column() { this.benefitsColumn() }.layoutWeight(1)
          Column() { this.shoppingColumn() }.layoutWeight(1)
        }.width('100%').alignItems(VerticalAlign.Top)
        Row({ space: 10 }) {
          Button('浏览偏好', { type: ButtonType.Normal }).layoutWeight(1).height(56).fontSize(20)
            .fontColor(T.accent).backgroundColor(T.header).borderRadius(12).onClick(() => this.openPage('pages/ExperienceSettingsPage'))
          Button('账户资料', { type: ButtonType.Normal }).layoutWeight(1).height(56).fontSize(20)
            .fontColor(T.text).backgroundColor(T.background).borderRadius(12).onClick(() => this.openPage('pages/AccountSettingsPage'))
        }.width('100%')
      }.width('100%').padding(16).backgroundColor(T.white).borderRadius(20)
    } else {
      Row({ space: 10 }) {
        Column() { this.benefitsColumn() }.layoutWeight(1)
        Divider().vertical(true).height(190).color(T.border).strokeWidth(0.5)
        Column() { this.shoppingColumn() }.layoutWeight(1)
        Divider().vertical(true).height(190).color(T.border).strokeWidth(0.5)
        Column() { this.preferencesColumn() }.layoutWeight(1)
      }.width('100%').padding(14).alignItems(VerticalAlign.Top).backgroundColor(T.white).borderRadius(20)
    }
  }

  @Builder
  private profileHeader() {
    Column({ space: 12 }) {
      this.identityCard()
      this.orderCard()
      this.servicesCard()
      Row({ space: 20 }) {
        ForEach(['为你推荐', '品质好物'], (label: string, index: number) => {
          Button({ type: ButtonType.Normal }) {
            Column({ space: 7 }) {
              Text(label).fontSize(this.careMode ? 23 : 18).fontWeight(this.recommendation === index ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.recommendation === index ? T.text : T.muted)
              Row().height(3).width(24).borderRadius(2).backgroundColor(this.recommendation === index ? T.accent : Color.Transparent)
            }.height(this.careMode ? 60 : 52).justifyContent(FlexAlign.Center)
          }.padding({ left: 0, right: 4 }).backgroundColor(Color.Transparent).borderRadius(8)
            .accessibilityText(label + (this.recommendation === index ? '，已选中' : ''))
            .onClick(() => this.recommendation = index)
        }, (label: string) => label)
        Blank()
      }.width('100%')
    }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: 4 })
  }

  build() {
    Column() {
      this.profileToolbar()
      WaterFlowComponent({
        searchKeyword: $keyword, titleIndex: $category, channelIndex: this.recommendation,
        showHeader: true, personalize: true, scroller: this.scroller,
        headerContent: (): void => { this.profileHeader(); },
        onRefreshAction: (): void => { this.reload(); }
      }).layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}

@Entry
@Component
struct ProfilePage {
  build() { Column() { ProfileView() }.width('100%').height('100%') }
}
