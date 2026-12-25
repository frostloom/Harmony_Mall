import router from '@ohos.router';
import { clearUserData } from '../entryability/EntryAbility';
import { Theme as T } from '../common/constants/Theme';
import { ExperienceManager } from '../common/utils/ExperienceManager';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import { UserManager } from '../common/utils/UserManager';
import { ModeOptions, InterestOptions } from '../view/ExperienceOptions';
import { ExperienceSettings, normalizeExperience, sameExperiencePreferences, mergeExperienceDraft } from '../viewmodel/ExperienceSettings';

@Entry
@Component
struct ExperienceSettingsPage {
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State careMode: boolean = false;
  @State interests: number[] = [];
  @State personalized: boolean = true;
  @State showWelcomeOnLaunch: boolean = false;
  @State showLaunchPromotion: boolean = true;
  @State saving: boolean = false;
  @State opening: boolean = false;
  @State error: string = '';
  private loadedRevision: number = -1;
  private baseline: ExperienceSettings = new ExperienceSettings();

  private draft(): ExperienceSettings {
    const settings = normalizeExperience(this.baseline);
    settings.careMode = this.careMode;
    settings.interests = this.interests.slice();
    settings.personalized = this.personalized;
    settings.showWelcomeOnLaunch = this.showWelcomeOnLaunch;
    settings.showLaunchPromotion = this.showLaunchPromotion;
    return settings;
  }

  aboutToAppear(): void { this.load(); }
  onPageShow(): void {
    if (this.loadedRevision !== (AppStorage.get<number>('experienceRevision') || 0)) this.load();
  }
  private load(): void {
    const latest = ExperienceManager.snapshot();
    const settings = this.loadedRevision < 0 ? latest : mergeExperienceDraft(this.baseline, this.draft(), latest);
    this.baseline = latest;
    this.careMode = settings.careMode;
    this.interests = settings.interests;
    this.personalized = settings.personalized;
    this.showWelcomeOnLaunch = settings.showWelcomeOnLaunch;
    this.showLaunchPromotion = settings.showLaunchPromotion;
    this.loadedRevision = AppStorage.get<number>('experienceRevision') || 0;
  }

  private async save(): Promise<void> {
    if (this.saving || this.opening) return;
    this.saving = true;
    this.error = '';
    try {
      if (await ExperienceManager.save(this.draft())) {
        this.baseline = ExperienceManager.snapshot();
        this.getUIContext().getPromptAction().showToast({ message: '偏好已保存' });
        router.back();
      } else this.error = '保存失败，请重试。当前设置尚未生效。';
    } finally { this.saving = false; }
  }

  private confirmLogout(): void {
    if (this.saving || this.opening) return;
    this.getUIContext().showAlertDialog({
      title: '退出登录',
      message: '退出后可在登录页选择买家或商家账号重新登录。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '退出登录', fontColor: T.accent, action: () => { this.logout(); } }
    });
  }

  private async logout(): Promise<void> {
    this.error = '';
    try {
      await UserManager.logout();
      clearUserData();
      await AccountModeManager.setMode(AccountModeManager.CUSTOMER);
      AppStorage.setOrCreate('sessionExpiredNotice', false);
      router.clear();
      router.replaceUrl({ url: 'pages/LoginPage' });
    } catch (_) {
      this.error = '退出登录失败，请重试。';
    }
  }

  private leave(): void {
    if (this.saving || this.opening) return;
    if (sameExperiencePreferences(this.draft(), this.baseline)) { router.back(); return; }
    this.getUIContext().showAlertDialog({ title: '修改尚未保存', message: '返回后将保留原来的设置。',
      primaryButton: { value: '继续编辑', action: () => {} },
      secondaryButton: { value: '放弃修改', fontColor: T.accent, action: () => router.back() } });
  }

  private async preview(page: string): Promise<void> {
    if (this.opening || this.saving) return;
    this.opening = true;
    try { await router.pushUrl({ url: page, params: { review: true } }); }
    catch (_) { this.error = '预览暂未打开，请重试'; }
    finally { this.opening = false; }
  }

  onBackPress(): boolean { this.leave(); return true; }

  build() {
    Column() {
      Row() {
        Button('‹', { type: ButtonType.Normal }).width(48).height(48).padding(0).fontSize(32).fontColor(T.text)
          .backgroundColor(Color.Transparent).accessibilityText('返回').enabled(!this.saving && !this.opening).onClick(() => this.leave())
        Text('设置').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
      }.width('100%').padding({ top: this.getUIContext().px2vp(this.topInset) })
      Scroll() {
        Column({ space: 16 }) {
          Column({ space: 12 }) {
            Row({ space: 12 }) {
              Text('开屏活动').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
              Button('预览动画', { type: ButtonType.Normal }).height(44).fontSize(this.careMode ? 18 : 14)
                .padding({ left: 12, right: 12 }).fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12)
                .enabled(!this.opening).onClick(() => this.preview('pages/SplashPage'))
            }.width('100%')
            Row({ space: 12 }) {
              Column({ space: 5 }) {
                Text('启动时展示开屏活动').fontSize(this.careMode ? 19 : 15).fontColor(T.text).width('100%')
                Text('约4秒，可随时跳过').fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%')
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.showLaunchPromotion }).selectedColor(T.accent)
                .accessibilityText('启动时展示开屏活动').onChange((value: boolean) => this.showLaunchPromotion = value)
            }.width('100%').alignItems(VerticalAlign.Center)
          }.width('100%').padding(16).backgroundColor(T.white).borderRadius(16)
          Column({ space: 12 }) {
            Row({ space: 12 }) {
              Text('欢迎介绍').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
              Button('立即重看', { type: ButtonType.Normal }).height(44).fontSize(this.careMode ? 18 : 14)
                .padding({ left: 12, right: 12 }).fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12)
                .enabled(!this.opening).onClick(() => this.preview('pages/OnboardingPage'))
            }.width('100%').alignItems(VerticalAlign.Center)
            Divider().color(T.border)
            Row({ space: 12 }) {
              Column({ space: 5 }) {
                Text('每次启动显示欢迎介绍').fontSize(this.careMode ? 19 : 15).fontColor(T.text).width('100%')
                Text('保存后，下次启动从第一页开始').fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%')
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.showWelcomeOnLaunch }).selectedColor(T.accent)
                .accessibilityText('每次启动显示欢迎介绍').onChange((value: boolean) => this.showWelcomeOnLaunch = value)
            }.width('100%').alignItems(VerticalAlign.Center)
          }.width('100%').padding(16).backgroundColor(T.white).borderRadius(16)
          Text('看得舒服，逛得顺手').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
          Text('选择适合自己的文字与商品布局。').fontSize(this.careMode ? 18 : 14).fontColor(T.muted).width('100%')
          ModeOptions({ careMode: $careMode })
          Text('感兴趣的品类').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
            .width('100%').margin({ top: 14 })
          Text('可多选；不选也能浏览全部好物。').fontSize(this.careMode ? 18 : 14).fontColor(T.muted).width('100%')
          InterestOptions({ interests: $interests, careMode: this.careMode })
          Row({ space: 12 }) {
            Column({ space: 6 }) {
              Text('按兴趣推荐').fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Medium).fontColor(T.text)
              Text('优先展示喜欢的品类').fontSize(this.careMode ? 17 : 13).fontColor(T.muted)
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Toggle({ type: ToggleType.Switch, isOn: this.personalized }).selectedColor(T.accent).accessibilityText('按兴趣推荐')
              .onChange((value: boolean) => this.personalized = value)
          }.width('100%').padding(16).backgroundColor(T.white).borderRadius(16)
          Text('偏好仅保存在本机，保存后生效。').fontSize(this.careMode ? 17 : 13).fontColor(T.muted).width('100%')
          Button('退出登录').width('100%').height(50).margin({ top: 14 }).fontSize(this.careMode ? 19 : 15)
            .fontWeight(FontWeight.Medium).fontColor(T.accent).backgroundColor(T.white).borderRadius(14)
            .border({ width: 0.5, color: T.border }).enabled(!this.saving && !this.opening)
            .accessibilityText('退出登录').onClick(() => this.confirmLogout())
        }.width('100%').padding({ left: 20, right: 20, top: 14, bottom: 24 })
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off).enabled(!this.saving)
      if (this.error) { Text(this.error).fontSize(16).fontColor(T.accent).padding(12) }
      Button(this.saving ? '正在保存…' : '保存偏好').height(52).width('90%').fontSize(this.careMode ? 21 : 17)
        .fontColor(T.white).backgroundColor(T.accent).enabled(!this.saving && !this.opening).onClick(() => this.save())
        .margin({ top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
