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
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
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
          Column({ space: 8 }) {
            Text('账号与网页端互通').fontSize(T.font(16, this.careMode)).fontWeight(FontWeight.Medium)
              .fontColor(T.text).width('100%')
            Text('登录由统一身份认证完成，订单、购物车、收藏和评价在所有端同步。')
              .fontSize(T.font(13, this.careMode)).fontColor(T.muted).width('100%').lineHeight(22)
          }.width('100%').padding(16).backgroundColor(Color.White).borderRadius(14)

          Button('登录好物商城账号')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 52)
            .fontSize(T.font(18, this.careMode)).fontColor(Color.White)
            .backgroundColor(T.accent).borderRadius(26)
            .onClick(() => router.pushUrl({ url: 'pages/OidcAuthPage' }))

          Button('注册新账号')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode)).fontColor(T.accent)
            .backgroundColor(T.accentSoft).borderRadius(25)
            .onClick(() => router.pushUrl({ url: 'pages/OidcAuthPage', params: { register: true } }))

          Text('登录后在“我的”页面可查看订单、优惠券与浏览足迹。')
            .fontSize(T.font(12, this.careMode)).fontColor(T.muted).margin({ top: 8 }).textAlign(TextAlign.Center)
        }.width(Const.FULL_WIDTH).padding({ left: 32, right: 32 }).margin({ top: 40 })
      }
      .width(Const.FULL_WIDTH).padding({ bottom: 32 }).backgroundColor(T.background)
    }.width('100%').height('100%').scrollBar(BarState.Off).backgroundColor(T.background)
  }
}
