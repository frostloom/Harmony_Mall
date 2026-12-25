import { Theme as T } from '../common/constants/Theme';
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { OidcAuth } from '../common/utils/OidcAuth';
import { UserManager } from '../common/utils/UserManager';
import { CatalogManager } from '../common/utils/CatalogManager';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import { loadUserData } from '../entryability/EntryAbility';
import Logger from '../common/utils/Logger';

/**
 * Native Harmony_Mall sign-in form backed by the shared my-market Keycloak account.
 * Buyer or seller workspace is chosen from the account roles after login.
 */
@Entry
@Component
struct LoginPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('sessionExpiredNotice') sessionExpiredNotice: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State username: string = '';
  @State password: string = '';
  @State otp: string = '';
  @State needsOtp: boolean = false;
  @State isLoading: boolean = false;
  @State error: string = '';

  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  private async handleLogin(): Promise<void> {
    if (this.isLoading) return;
    const username = this.username.trim();
    if (username.length === 0 || this.password.length === 0) {
      this.error = '请输入账号和密码';
      return;
    }
    this.isLoading = true;
    this.error = '';
    try {
      const result = await OidcAuth.loginWithPassword(username, this.password, this.otp.trim());
      if (!result.success) {
        this.error = result.message;
        if (result.needsOtp) this.needsOtp = true;
        return;
      }
      const user = await UserManager.completeOidcLogin();
      if (!user) throw new Error('无法读取登录用户');
      await CatalogManager.syncCatalog();
      await loadUserData(user.username);
      const roles = OidcAuth.getClaims().roles;
      const seller = roles.indexOf('merchant-user') >= 0
        || roles.indexOf('platform-operator') >= 0
        || roles.indexOf('admin') >= 0;
      await AccountModeManager.setMode(seller ? AccountModeManager.SELLER : AccountModeManager.CUSTOMER);
      AppStorage.setOrCreate('sessionExpiredNotice', false);
      router.clear();
      await router.replaceUrl({ url: 'pages/MainPage' });
    } catch (err) {
      Logger.error('LoginPage', `Login failed: ${JSON.stringify(err)}`);
      this.error = (err as Error).message || '登录失败，请重试';
    } finally {
      this.isLoading = false;
    }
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
          Text('欢迎使用')
            .fontSize(T.font(16, this.careMode)).fontColor(T.muted)
        }

        Column() {
          if (this.sessionExpiredNotice) {
            Text('登录已过期，请重新登录后继续使用商城服务')
              .fontSize(T.font(14, this.careMode)).fontColor(T.accent).width('100%')
              .padding(12).backgroundColor(T.accentSoft).borderRadius(12).margin({ bottom: 16 })
          }

          TextInput({ placeholder: '请输入账号 / 邮箱', text: this.username })
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode))
            .backgroundColor(Color.White).borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: 16 })
            .onChange((value: string) => {
              this.username = value;
              this.error = '';
            })

          TextInput({ placeholder: '请输入密码', text: this.password })
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
            .fontSize(T.font(16, this.careMode))
            .type(InputType.Password)
            .backgroundColor(Color.White).borderRadius(8)
            .padding({ left: 16, right: 16 })
            .margin({ bottom: this.needsOtp ? 16 : 32 })
            .onChange((value: string) => {
              this.password = value;
              this.error = '';
            })

          if (this.needsOtp) {
            TextInput({ placeholder: '动态验证码（6 位）', text: this.otp })
              .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
              .fontSize(T.font(16, this.careMode))
              .type(InputType.Number).maxLength(6)
              .backgroundColor(Color.White).borderRadius(8)
              .padding({ left: 16, right: 16 })
              .margin({ bottom: 32 })
              .onChange((value: string) => {
                this.otp = value;
                this.error = '';
              })
          }

          if (this.error.length > 0) {
            Text(this.error)
              .fontSize(T.font(13, this.careMode)).fontColor(T.accent).width('100%')
              .padding({ left: 12, right: 12, top: 10, bottom: 10 })
              .backgroundColor(T.accentSoft).borderRadius(10).margin({ bottom: 16 })
          }

          Button(this.isLoading ? '登录中...' : '登录')
            .width(Const.FULL_WIDTH).height(this.careMode ? 58 : 50)
            .fontSize(T.font(18, this.careMode)).fontColor(Color.White)
            .backgroundColor(T.accent).borderRadius(25)
            .enabled(!this.isLoading)
            .opacity(this.isLoading ? 0.6 : 1)
            .onClick(() => {
              this.handleLogin();
            })

          Row() {
            Text('还没有账号？')
              .fontSize(T.font(14, this.careMode)).fontColor(T.subtle)
            Text('立即注册')
              .fontSize(T.font(14, this.careMode)).fontColor(T.accent).fontWeight(FontWeight.Medium)
              .margin({ left: 4 })
              .onClick(() => {
                router.pushUrl({ url: 'pages/RegisterPage' });
              })
          }
          .margin({ top: 24 })
          .justifyContent(FlexAlign.Center)

          Text('使用好物商城统一账号，买家与商家入口自动识别')
            .fontSize(T.font(12, this.careMode)).fontColor(T.muted)
            .margin({ top: 40 }).textAlign(TextAlign.Center)
        }
        .width(Const.FULL_WIDTH).padding({ left: 32, right: 32 }).margin({ top: 40 })
      }
      .width(Const.FULL_WIDTH).padding({ bottom: 32 }).backgroundColor(T.background)
    }.width('100%').height('100%').scrollBar(BarState.Off).backgroundColor(T.background)
  }
}
