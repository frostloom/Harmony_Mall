import { Theme as T } from '../common/constants/Theme';
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

/**
 * Entry to the shared my-market Keycloak account (used by both web and app).
 */
@Entry
@Component
struct LoginPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('sessionExpiredNotice') sessionExpiredNotice: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State role: string = 'customer';

  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  @Builder
  private roleCard(value: string, title: string, hint: string) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 4 }) {
        Row() {
          Text(title).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold)
            .fontColor(this.role === value ? T.accent : T.text)
          Blank()
          Text(this.role === value ? '已选择' : '选择').fontSize(this.careMode ? 14 : 11)
            .fontColor(this.role === value ? T.white : T.accent)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.role === value ? T.accent : T.accentSoft).borderRadius(8)
        }.width('100%').alignItems(VerticalAlign.Center)
        Text(hint).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).width('100%')
          .textAlign(TextAlign.Start).lineHeight(this.careMode ? 22 : 18)
      }.width('100%').padding(12).alignItems(HorizontalAlign.Start)
    }.layoutWeight(1).height(this.careMode ? 104 : 88).padding(0)
      .backgroundColor(this.role === value ? T.header : Color.White).borderRadius(16)
      .border({ width: this.role === value ? 1.5 : 0.5, color: this.role === value ? T.accent : T.border })
      .accessibilityText(title + (this.role === value ? '，已选中' : ''))
      .onClick(() => { this.role = value; })
  }

  build() {
    Scroll() {
      Column() {
        Column() {
          Blank().height(this.getSafeTop())
        }
        .width('100%')
        .linearGradient({ angle: 135, colors: [[T.header, 0], [T.header, 1]] })
        .borderRadius({ bottomLeft: 24, bottomRight: 24 })

        Column() {
          Image($r('app.media.haowu_brand_mark'))
            .width(100).height(100).margin({ top: 40, bottom: 20 }).borderRadius(20)
          Text('好物商城')
            .fontSize(T.font(28, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text).margin({ bottom: 10 })
          Text('使用好物商城统一账号登录')
            .fontSize(T.font(16, this.careMode)).fontColor(T.muted)
        }

        Column({ space: 18 }) {
          if (this.sessionExpiredNotice) {
            Text('登录已过期，请重新登录后继续使用商城服务')
              .fontSize(T.font(14, this.careMode)).fontColor(T.accent).width('100%')
              .padding(12).backgroundColor(T.accentSoft).borderRadius(12)
          }
          Column({ space: 8 }) {
            Text('选择登录身份').fontSize(T.font(16, this.careMode)).fontWeight(FontWeight.Medium)
              .fontColor(T.text).width('100%')
            Text('买家账号进入好物商城，商家账号进入商家工作台；订单、购物车与评价在所有端同步。')
              .fontSize(T.font(13, this.careMode)).fontColor(T.muted).width('100%').lineHeight(22)
          }.width('100%').padding(16).backgroundColor(Color.White).borderRadius(14)

          Row({ space: 10 }) {
            this.roleCard('customer', '买家登录', '逛好物、领福利、下单与售后')
            this.roleCard('seller', '商家登录', '发布商品、设置秒杀与样式')
          }.width(Const.FULL_WIDTH)

          Button(this.role === 'seller' ? '登录商家账号' : '登录买家账号')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 52)
            .fontSize(T.font(18, this.careMode)).fontColor(Color.White)
            .backgroundColor(T.accent).borderRadius(26)
            .onClick(() => {
              AppStorage.setOrCreate('sessionExpiredNotice', false);
              router.pushUrl({ url: 'pages/OidcAuthPage', params: { role: this.role } });
            })

          Button('注册新账号')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode)).fontColor(T.accent)
            .backgroundColor(T.accentSoft).borderRadius(25)
            .onClick(() => router.pushUrl({ url: 'pages/RegisterPage' }))

          Text('登录后在“我的”页面可查看订单、优惠券与浏览足迹。')
            .fontSize(T.font(12, this.careMode)).fontColor(T.muted).margin({ top: 8 }).textAlign(TextAlign.Center)
        }.width(Const.FULL_WIDTH).padding({ left: 32, right: 32 }).margin({ top: 40 })
      }
      .width(Const.FULL_WIDTH).padding({ bottom: 32 }).backgroundColor(T.background)
    }.width('100%').height('100%').scrollBar(BarState.Off).backgroundColor(T.background)
  }
}
