/**
 * Keycloak OIDC login / registration hosted in ArkWeb.
 * Intercepts harmonymall://callback, exchanges the code+PKCE for tokens, then
 * loads the my-market catalog and enters the app.
 */
import router from '@ohos.router';
import { webview } from '@kit.ArkWeb';
import { Theme as T } from '../common/constants/Theme';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { OidcAuth } from '../common/utils/OidcAuth';
import { UserManager } from '../common/utils/UserManager';
import { CatalogManager } from '../common/utils/CatalogManager';
import { loadUserData } from '../entryability/EntryAbility';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import Logger from '../common/utils/Logger';

@Entry
@Component
struct OidcAuthPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topRectHeight: number = 0;
  @State authUrl: string = '';
  @State loading: boolean = true;
  @State exchanging: boolean = false;
  @State error: string = '';
  private registerMode: boolean = false;
  private signupRole: string = 'customer';
  private handling: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, Object>;
    this.registerMode = params !== undefined && params['register'] === true;
    this.signupRole = params !== undefined && params['role'] === 'seller' ? 'seller' : 'customer';
    this.prepare();
  }

  private async prepare(): Promise<void> {
    this.error = '';
    this.loading = true;
    try {
      this.authUrl = await OidcAuth.startAuthorization(this.registerMode);
    } catch (err) {
      this.error = '无法打开统一登录页，请检查网络';
      this.loading = false;
    }
  }

  private async handleCallback(url: string): Promise<void> {
    if (this.handling) return;
    this.handling = true;
    this.exchanging = true;
    this.error = '';
    try {
      await OidcAuth.handleCallback(url);
      const user = await UserManager.completeOidcLogin();
      if (!user) throw new Error('无法读取登录用户');
      await CatalogManager.syncCatalog();
      await loadUserData(user.username);
      const seller = this.signupRole === 'seller';
      await AccountModeManager.setMode(seller ? AccountModeManager.SELLER : AccountModeManager.CUSTOMER);
      AppStorage.setOrCreate('sessionExpiredNotice', false);
      this.exchanging = false;
      await router.replaceUrl({ url: 'pages/MainPage' });
    } catch (err) {
      const error = err as Error;
      Logger.error('OidcAuthPage', `Login failed: ${JSON.stringify(err)}`);
      this.error = error.message && error.message.length > 0 ? error.message : '登录失败，请重试';
      this.exchanging = false;
      this.handling = false;
    }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('‹', { type: ButtonType.Normal }).width(44).height(44).padding(0).fontSize(32)
          .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回')
          .onClick(() => router.back())
        Text(this.registerMode ? (this.signupRole === 'seller' ? '注册商家账号' : '注册买家账号')
          : (this.signupRole === 'seller' ? '商家账号登录' : '买家账号登录'))
          .fontSize(T.font(18, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
      }.width('100%').padding({
        left: 8, right: 16, top: this.getUIContext().px2vp(this.topRectHeight) + 4, bottom: 8
      }).backgroundColor(T.header)

      if (this.authUrl.length > 0 && !this.exchanging) {
        Web({ src: this.authUrl, controller: this.controller })
          .width('100%').layoutWeight(1)
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .onLoadIntercept((event: OnLoadInterceptEvent): boolean => {
            const url = event.data.getRequestUrl();
            if (url.startsWith('harmonymall://callback')) {
              this.handleCallback(url);
              return true;
            }
            return false;
          })
          .onPageEnd(() => { this.loading = false; })
      } else {
        Column({ space: 14 }).width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
          .padding({ left: 24, right: 24 })
        if (this.exchanging) {
          LoadingProgress().width(44).height(44).color(T.accent)
          Text('正在完成登录并同步商城数据…').fontSize(15).fontColor(T.muted)
        } else if (this.error.length > 0) {
          Text(this.error).fontSize(15).fontColor(T.text).textAlign(TextAlign.Center)
          Button('重新登录').height(48).padding({ left: 24, right: 24 }).fontColor(T.white)
            .backgroundColor(T.accent).borderRadius(24).onClick(() => this.prepare())
        }
      }
      if (this.error.length > 0 && this.authUrl.length > 0 && !this.exchanging) {
        Row({ space: 10 }) {
          Text(this.error).fontSize(13).fontColor(T.text).layoutWeight(1).maxLines(2)
          Button('重试').height(40).fontSize(14).fontColor(T.white).backgroundColor(T.accent)
            .onClick(() => this.prepare())
        }.width('100%').padding(12).backgroundColor(T.accentSoft)
      }
    }.width(Const.FULL_WIDTH).height(Const.FULL_HEIGHT).backgroundColor(T.background)
  }
}
