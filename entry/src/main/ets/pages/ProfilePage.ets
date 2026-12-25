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
import ActionIcon from '../view/ActionIcon';
import PromotionStrip from '../view/PromotionStrip';

interface ProfileMetricParam {
  value: number;
  label: string;
  action: () => void;
}

@Component
export struct ProfileView {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('accountMode') accountMode: string = 'customer';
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
  @State refreshRequest: number = 0;
  private loadGeneration: number = 0;
  private scroller: Scroller = new Scroller();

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
  private openBenefits(tab: number = 0): void { router.pushUrl({ url: 'pages/BenefitsPage', params: { tab: tab } }); }
  private openAiAssistant(): void { AppStorage.setOrCreate('aiAssistantOpen', true); }
  private openOrders(filter: string): void { router.pushUrl({ url: 'pages/OrderListPage', params: { filter: filter } }); }
  private count(value: number): string { return this.statsReady ? profileCount(value) : '—'; }

  @Builder
  private toolbarAction(label: string, icon: Resource, action: () => void, count: number = 0) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 2 }) {
        ActionIcon({ icon: icon, iconSize: this.careMode ? 26 : 22, slotWidth: 48, count: count })
        Text(label).fontSize(this.careMode ? 16 : 10).lineHeight(this.careMode ? 22 : 14)
          .fontColor(T.text).width('100%').maxLines(1).textAlign(TextAlign.Center)
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    }.width(this.careMode ? 68 : 52).height(this.careMode ? 68 : 56).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + (count > 0 ? '，' + count + '条未读' : '')).onClick(action)
  }

  @Builder
  private profileToolbar() {
    Row({ space: 4 }) {
      Image($r('app.media.haowu_brand_mark')).width(this.careMode ? 30 : 27).height(this.careMode ? 30 : 27)
      Text('我的').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text)
        .layoutWeight(1).maxLines(1)
      this.toolbarAction('购物帮助', $r('app.media.orange_ui_headset'), (): void => { this.openAiAssistant(); })
      this.toolbarAction('消息', $r('app.media.orange_ui_message'), () => this.openPage('pages/MessagePage'), this.unreadCount)
      this.toolbarAction('设置', $r('app.media.orange_ui_settings'), () => this.openPage('pages/ExperienceSettingsPage'))
    }.width('100%').padding({ left: 14, right: 8, top: this.getUIContext().px2vp(this.topInset) + 3, bottom: 4 })
      .backgroundColor(T.header)
  }

  @Builder
  private metric($$: ProfileMetricParam) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Text(this.count($$.value)).fontSize(this.careMode ? 27 : 23).lineHeight(this.careMode ? 34 : 29)
          .fontWeight(FontWeight.Bold).fontColor(T.text).width('100%').textAlign(TextAlign.Center)
        Text($$.label).fontSize(this.careMode ? 18 : 12).lineHeight(this.careMode ? 25 : 18)
          .fontColor(T.muted).width('100%').textAlign(TextAlign.Center).maxLines(1)
      }.height('100%').width('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    }.layoutWeight(1).height(this.careMode ? 80 : 62).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText($$.label + '，' + this.count($$.value)).onClick($$.action)
  }

  @Builder
  private identityCard() {
    Column({ space: 8 }) {
      Button({ type: ButtonType.Normal }) {
        Row({ space: 13 }) {
          Image(this.avatar || $r('app.media.haowu_brand_mark')).width(this.careMode ? 64 : 54).height(this.careMode ? 64 : 54)
            .objectFit(ImageFit.Cover).borderRadius(35).backgroundColor(T.header).padding(this.avatar ? 0 : 10)
          Column({ space: 8 }) {
            Text(this.nickname || '欢迎来到好物商城').fontSize(this.careMode ? 25 : 21).fontWeight(FontWeight.Bold).fontColor(T.text)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              Text('LV' + this.memberLevel + ' 会员').fontSize(this.careMode ? 16 : 11).fontColor(T.heroText)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor(T.hero).borderRadius(8).margin({ right: 8, bottom: 3 })
              Text(this.accountMode === 'seller' ? '商家模式' : '买家模式').fontSize(this.careMode ? 16 : 11)
                .fontColor(this.accountMode === 'seller' ? T.white : T.accent)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .backgroundColor(this.accountMode === 'seller' ? T.accent : T.accentSoft).borderRadius(8).margin({ right: 8, bottom: 3 })
              Text(this.points + ' 积分').fontSize(this.careMode ? 16 : 11).fontColor(T.muted).padding({ top: 4, bottom: 4 })
            }.width('100%')
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Text('›').fontSize(26).fontColor(T.subtle)
        }.width('100%').padding({ top: 8, bottom: 8 }).alignItems(VerticalAlign.Center)
      }.width('100%').constraintSize({ minHeight: this.careMode ? 96 : 72 })
        .backgroundColor(Color.Transparent).padding(0).borderRadius(12)
        .accessibilityText('编辑账户资料，' + this.nickname).onClick(() => this.openPage('pages/AccountSettingsPage'))
      Row() {
        this.metric({ value: this.couponCount, label: '福利', action: () => this.openBenefits(1) })
        this.metric({ value: this.favoriteCount, label: '收藏', action: () => this.openPage('pages/FavoritesPage') })
        this.metric({ value: this.footprintCount, label: '足迹', action: () => this.openPage('pages/FootprintPage') })
        this.metric({ value: this.followCount, label: '关注', action: () => this.openPage('pages/FollowListPage') })
      }.width('100%')
    }.width('100%').padding(this.careMode ? 16 : 14).backgroundColor(T.white).borderRadius(18)
  }

  @Builder
  private orderShortcut(label: string, icon: Resource, filter: string, count: number, showCount: boolean = true) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        ActionIcon({ icon: icon, iconSize: this.careMode ? 32 : 28, count: showCount ? count : 0, outlined: true })
        Text(label).fontSize(this.careMode ? 18 : 12).lineHeight(this.careMode ? 25 : 18)
          .fontColor(T.text).width('100%').textAlign(TextAlign.Center).maxLines(1)
      }.height('100%').width('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    }.width(this.careMode ? '50%' : '25%').height(this.careMode ? 94 : 78)
      .padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + '，' + count + '笔订单').onClick(() => this.openOrders(filter))
  }

  @Builder
  private orderCard() {
    Column({ space: 2 }) {
      Row() {
        Text('我的订单').fontSize(this.careMode ? 24 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Button('全部 ›', { type: ButtonType.Normal }).height(this.careMode ? 48 : 40).fontSize(this.careMode ? 17 : 12)
          .fontColor(T.muted).backgroundColor(Color.Transparent).borderRadius(10).onClick(() => this.openOrders('all'))
      }.width('100%').alignItems(VerticalAlign.Center)
      Flex({ wrap: FlexWrap.Wrap }) {
        this.orderShortcut('全部订单', $r('app.media.orange_ui_order'), 'all', this.orders.length)
        this.orderShortcut('已下单', $r('app.media.orange_ui_package'), 'active', filterProfileOrders(this.orders, 'active').length)
        this.orderShortcut('已取消', $r('app.media.orange_ui_cancel'), 'cancelled', filterProfileOrders(this.orders, 'cancelled').length)
        this.orderShortcut('再买一单', $r('app.media.orange_ui_rebuy'), 'active', filterProfileOrders(this.orders, 'active').length, false)
      }.width('100%')
    }.width('100%').padding({ left: 14, right: 14, top: 4, bottom: 8 }).backgroundColor(T.white).borderRadius(18)
  }

  @Builder
  private serviceLink(label: string, icon: Resource, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 4 }) {
        Image(icon).width(this.careMode ? 23 : 18).height(this.careMode ? 23 : 18)
        Text(label).fontSize(this.careMode ? 17 : 12).fontColor(T.text).maxLines(1)
          .layoutWeight(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').height('100%').alignItems(VerticalAlign.Center)
    }.width('100%').height(this.careMode ? 50 : 40).padding(0).backgroundColor(Color.Transparent).borderRadius(10).onClick(action)
  }

  @Builder
  private benefitsColumn() {
    Column({ space: 4 }) {
      Text('我的权益').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Image($r('app.media.orange_ic_coupon')).width(28).height(28).objectFit(ImageFit.Contain)
          Text(this.count(this.couponCount) + ' 张可用券').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.heroText)
            .width('100%').textAlign(TextAlign.Center).maxLines(1)
        }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      }.width('100%').height(this.careMode ? 100 : 76).padding(0).backgroundColor(T.header).borderRadius(12).margin({ top: 6, bottom: 2 })
        .onClick(() => this.openBenefits(1))
      this.serviceLink('我的收藏', $r('app.media.orange_heart_outline'), () => this.openPage('pages/FavoritesPage'))
      this.serviceLink('浏览足迹', $r('app.media.orange_ui_history'), () => this.openPage('pages/FootprintPage'))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private shoppingColumn() {
    Column({ space: 4 }) {
      Text('购物服务').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Image($r('app.media.orange_ui_headset')).width(28).height(28).objectFit(ImageFit.Contain)
          Text('购物帮手').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.text)
            .width('100%').textAlign(TextAlign.Center).maxLines(1)
        }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      }.width('100%').height(this.careMode ? 100 : 76).padding(0).backgroundColor(T.background).borderRadius(12).margin({ top: 6, bottom: 2 })
        .onClick(() => this.openAiAssistant())
      this.serviceLink('我的消息', $r('app.media.orange_ui_message'), () => this.openPage('pages/ConversationListPage'))
      this.serviceLink('订单记录', $r('app.media.orange_ui_order'), () => this.openOrders('all'))
      this.serviceLink('收货地址', $r('app.media.orange_ui_account'), () => this.openPage('pages/AddressListPage'))
      this.serviceLink('售后服务', $r('app.media.orange_ui_package'), () => this.openPage('pages/AfterSalesPage'))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private preferencesColumn() {
    Column({ space: 4 }) {
      Text('个性设置').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Button({ type: ButtonType.Normal }) {
        Column({ space: 5 }) {
          Text('Aa').fontSize(27).lineHeight(28).fontWeight(FontWeight.Medium).fontColor(T.accent).textAlign(TextAlign.Center)
          Text(this.careMode ? '大字关怀' : '标准浏览').fontSize(this.careMode ? 19 : 12).fontWeight(FontWeight.Medium).fontColor(T.heroText)
            .width('100%').textAlign(TextAlign.Center).maxLines(1)
        }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      }.width('100%').height(this.careMode ? 100 : 76).padding(0).backgroundColor(T.header).borderRadius(12).margin({ top: 6, bottom: 2 })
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
            .padding({ left: 6, right: 6 })
            .fontColor(T.accent).backgroundColor(T.header).borderRadius(12).onClick(() => this.openPage('pages/ExperienceSettingsPage'))
          Button('账户资料', { type: ButtonType.Normal }).layoutWeight(1).height(56).fontSize(20)
            .padding({ left: 6, right: 6 })
            .fontColor(T.text).backgroundColor(T.background).borderRadius(12).onClick(() => this.openPage('pages/AccountSettingsPage'))
        }.width('100%')
      }.width('100%').padding(16).backgroundColor(T.white).borderRadius(20)
    } else {
      Row({ space: 10 }) {
        Column() { this.benefitsColumn() }.layoutWeight(1)
        Column() { this.shoppingColumn() }.layoutWeight(1)
        Column() { this.preferencesColumn() }.layoutWeight(1)
      }.width('100%').padding(12).alignItems(VerticalAlign.Top).backgroundColor(T.white).borderRadius(20)
    }
  }

  @Builder
  private featureLink(label: string, hint: string, url: string, highlight: boolean = false) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Text(label).fontSize(this.careMode ? 20 : 15).fontWeight(FontWeight.Bold)
          .fontColor(highlight ? T.white : T.text).maxLines(1)
        Text(hint).fontSize(this.careMode ? 15 : 10).fontColor(highlight ? '#FFE8DB' : T.muted).maxLines(1)
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Start)
        .padding({ left: 12, right: 8 })
    }.layoutWeight(1).height(this.careMode ? 76 : 62).padding(0)
      .backgroundColor(highlight ? T.accent : T.background).borderRadius(14)
      .onClick(() => this.openPage(url))
  }

  @Builder
  private featureCard() {
    Column({ space: 8 }) {
      Row() {
        Text('商城服务').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Text('更多玩法').fontSize(this.careMode ? 15 : 11).fontColor(T.subtle)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 8 }) {
        this.featureLink('福利', '秒杀 · 优惠券', 'pages/BenefitsPage', true)
        this.featureLink('AI 权益', 'Token 充值 / 月卡', 'pages/AiProductsPage')
      }.width('100%')
      Row({ space: 8 }) {
        this.featureLink('AI 服务', '余额 · 套餐 · 密钥', 'pages/AiTokenPage')
        this.featureLink('商家中心', '开店经营', 'pages/SellerCenterPage')
      }.width('100%')
    }.width('100%').padding(12).backgroundColor(T.white).borderRadius(18)
  }

  @Builder
  private sellerWorkbenchCard() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text('商家工作台').fontSize(this.careMode ? 21 : 16).fontWeight(FontWeight.Bold).fontColor(T.white)
          Text('店铺概览 · 订单发货 · 库存入库 · 售后处理').fontSize(this.careMode ? 15 : 11).fontColor('#FFE8DB')
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text('进入商家中心 ›').fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Medium).fontColor(T.heroText)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 }).backgroundColor(T.white).borderRadius(10)
      }.width('100%').padding(14).alignItems(VerticalAlign.Center)
    }.width('100%').padding(0).borderRadius(18)
      .linearGradient({ angle: 135, colors: [['#CF461C', 0], ['#E8732D', 1]] })
      .onClick(() => this.openPage('pages/SellerCenterPage'))
  }

  @Builder
  private profileHeader() {
    Column({ space: 10 }) {
      this.identityCard()
      if (this.accountMode === 'seller') {
        this.sellerWorkbenchCard()
      }
      this.orderCard()
      this.featureCard()
      this.servicesCard()
      PromotionStrip({ promotionId: 'coupons', dismissKey: 'profilePromotionClosed', inset: false })
      Row({ space: 10 }) {
        ForEach(['为你推荐', '品质好物'], (label: string, index: number) => {
          Button({ type: ButtonType.Normal }) {
            Column({ space: 7 }) {
              Text(label).fontSize(this.careMode ? 21 : 18).fontWeight(this.recommendation === index ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.recommendation === index ? T.text : T.muted).maxLines(2).width('100%').textAlign(TextAlign.Center)
                .lineHeight(this.careMode ? 28 : 24).textOverflow({ overflow: TextOverflow.Ellipsis })
              Row().height(3).width(24).borderRadius(2).backgroundColor(this.recommendation === index ? T.accent : Color.Transparent)
            }.width('100%').padding({ top: 10, bottom: 10 }).alignItems(HorizontalAlign.Center)
          }.layoutWeight(1).constraintSize({ minHeight: this.careMode ? 60 : 52 })
            .padding(0).backgroundColor(Color.Transparent).borderRadius(8)
            .accessibilityText(label + (this.recommendation === index ? '，已选中' : ''))
            .onClick(() => this.recommendation = index)
        }, (label: string) => label)
        Button('换一批', { type: ButtonType.Normal }).height(this.careMode ? 52 : 44)
          .fontSize(this.careMode ? 17 : 12).fontColor(T.muted).backgroundColor(Color.Transparent).borderRadius(10)
          .padding({ left: 8, right: 8 }).accessibilityText('刷新推荐，换一批商品').onClick(() => this.refreshRequest += 1)
      }.width('100%')
    }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: 4 })
  }

  build() {
    Column() {
      this.profileToolbar()
      WaterFlowComponent({
        searchKeyword: $keyword, titleIndex: $category, channelIndex: this.recommendation,
        showHeader: true, personalize: true, scroller: this.scroller, refreshRequest: this.refreshRequest,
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
