import { Theme as T } from '../common/constants/Theme';
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

/**
 * Registration entry; the actual form is hosted by Keycloak for the shared account.
 */
@Entry
@Component
struct RegisterPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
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

      Column({ space: 18 }) {
        Image($r('app.media.haowu_brand_mark')).width(88).height(88).borderRadius(20)
        Text('注册好物商城账号').fontSize(T.font(22, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
        Text('在统一注册页填写邮箱和密码后，即可用同一账号登录 App 与网页商城。')
          .fontSize(T.font(14, this.careMode)).fontColor(T.muted).textAlign(TextAlign.Center).lineHeight(22)
        Button('前往注册')
          .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 52)
          .fontSize(T.font(18, this.careMode)).fontColor(Color.White)
          .backgroundColor(T.accent).borderRadius(26)
          .onClick(() => router.replaceUrl({ url: 'pages/OidcAuthPage', params: { register: true } }))
        Button('已有账号，去登录')
          .width(Const.FULL_WIDTH).height(this.careMode ? 54 : 48)
          .fontSize(T.font(15, this.careMode)).fontColor(T.accent)
          .backgroundColor(T.accentSoft).borderRadius(24)
          .onClick(() => router.replaceUrl({ url: 'pages/OidcAuthPage' }))
      }.width(Const.FULL_WIDTH).padding({ left: 32, right: 32, top: 48 })
    }.width(Const.FULL_WIDTH).height(Const.FULL_HEIGHT).backgroundColor(T.background)
  }
}
