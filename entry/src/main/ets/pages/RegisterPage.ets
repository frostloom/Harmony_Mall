import { Theme as T } from '../common/constants/Theme';
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

/**
 * Registration entry; the actual form is hosted by Keycloak for the shared account.
 * Buyers and sellers get tailored copy and land in the matching mode after sign-up.
 */
@Entry
@Component
struct RegisterPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State role: string = 'customer';

  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  private isSeller(): boolean {
    return this.role === 'seller';
  }

  private startRegister(): void {
    router.replaceUrl({ url: 'pages/OidcAuthPage', params: { register: true, role: this.role } });
  }

  @Builder
  private roleCard(value: string, title: string, hint: string) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 6 }) {
        Row({ space: 6 }) {
          Text(title).fontSize(this.careMode ? 20 : 17).fontWeight(FontWeight.Bold)
            .fontColor(this.role === value ? T.accent : T.text)
          Blank()
          Text(this.role === value ? '已选择' : '选择').fontSize(this.careMode ? 15 : 11)
            .fontColor(this.role === value ? T.white : T.accent)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.role === value ? T.accent : T.accentSoft).borderRadius(8)
        }.width('100%').alignItems(VerticalAlign.Center)
        Text(hint).fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%')
          .textAlign(TextAlign.Start).lineHeight(this.careMode ? 24 : 18)
      }.width('100%').padding(14).alignItems(HorizontalAlign.Start)
    }.layoutWeight(1).height(this.careMode ? 116 : 98).padding(0)
      .backgroundColor(this.role === value ? T.header : T.white).borderRadius(16)
      .border({ width: this.role === value ? 1.5 : 0.5, color: this.role === value ? T.accent : T.border })
      .accessibilityText(title + (this.role === value ? '，已选中' : ''))
      .onClick(() => { this.role = value; })
  }

  build() {
    Column() {
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          Text('←').fontSize(T.font(24, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
            .width(40).height(this.careMode ? 48 : 40).textAlign(TextAlign.Center)
            .onClick(() => router.back()).margin({ left: 8 })
          Text('注册账号').fontSize(T.font(20, this.careMode)).fontWeight(FontWeight.Bold)
            .fontColor(T.text).margin({ left: 8 })
          Blank()
        }.width(Const.FULL_WIDTH).height(this.careMode ? 56 : 48).alignItems(VerticalAlign.Center)
          .padding({ bottom: 12 })
      }
      .width(Const.FULL_WIDTH)
      .linearGradient({ angle: 135, colors: [[T.header, 0], [T.header, 1]] })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      Scroll() {
        Column({ space: 18 }) {
          Image($r('app.media.haowu_brand_mark')).width(88).height(88).borderRadius(20)
          Text(this.isSeller() ? '注册商家账号' : '注册买家账号')
            .fontSize(T.font(22, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text(this.isSeller()
            ? '使用统一账号完成注册后进入商家中心，填写店铺名称与联系电话即可提交入驻。'
            : '在统一注册页填写邮箱和密码后，用同一账号登录 App 与网页商城选购好物。')
            .fontSize(T.font(14, this.careMode)).fontColor(T.muted).textAlign(TextAlign.Center).lineHeight(22)
          Row({ space: 10 }) {
            this.roleCard('customer', '买家注册', '选好物、领福利、下单与售后')
            this.roleCard('seller', '商家注册', '开店铺、管库存、发货与售后')
          }.width(Const.FULL_WIDTH)
          Column({ space: 8 }) {
            Text(this.isSeller() ? '商家注册说明' : '买家注册说明')
              .fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
            Text(this.isSeller()
              ? '· 注册完成后自动进入商家工作台与商家中心\n· 提交店铺资料后即可管理订单发货、库存与评价\n· 退出登录后可用买家账号登录商城'
              : '· 注册完成后进入好物商城首页\n· 订单、购物车、收藏与优惠券在 App 与网页端同步\n· 退出登录后可用商家账号登录商家工作台')
              .fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%').lineHeight(this.careMode ? 26 : 20)
          }.width(Const.FULL_WIDTH).padding(14).backgroundColor(T.white).borderRadius(14)
          Button(this.isSeller() ? '前往注册商家账号' : '前往注册买家账号')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 52)
            .fontSize(T.font(18, this.careMode)).fontColor(Color.White)
            .backgroundColor(T.accent).borderRadius(26)
            .onClick(() => this.startRegister())
          Button('已有账号，去登录')
            .width(Const.FULL_WIDTH).height(this.careMode ? 54 : 48)
            .fontSize(T.font(15, this.careMode)).fontColor(T.accent)
            .backgroundColor(T.accentSoft).borderRadius(24)
            .onClick(() => router.replaceUrl({ url: 'pages/OidcAuthPage', params: { role: this.role } }))
        }.width(Const.FULL_WIDTH).padding({ left: 24, right: 24, top: 32, bottom: 32 })
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
    }.width(Const.FULL_WIDTH).height(Const.FULL_HEIGHT).backgroundColor(T.background)
  }
}
