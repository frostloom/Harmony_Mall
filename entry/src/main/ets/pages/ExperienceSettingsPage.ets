import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ExperienceManager } from '../common/utils/ExperienceManager';
import { ModeOptions, InterestOptions } from '../view/ExperienceOptions';

@Entry
@Component
struct ExperienceSettingsPage {
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State careMode: boolean = false;
  @State interests: number[] = [];
  @State personalized: boolean = true;
  @State saving: boolean = false;
  @State error: string = '';
  private loadedRevision: number = -1;

  aboutToAppear(): void { this.load(); }
  onPageShow(): void {
    if (this.loadedRevision !== (AppStorage.get<number>('experienceRevision') || 0)) this.load();
  }
  private load(): void {
    const settings = ExperienceManager.snapshot();
    this.careMode = settings.careMode;
    this.interests = settings.interests;
    this.personalized = settings.personalized;
    this.loadedRevision = AppStorage.get<number>('experienceRevision') || 0;
  }

  private async save(): Promise<void> {
    if (this.saving) return;
    this.saving = true;
    this.error = '';
    const settings = ExperienceManager.snapshot();
    settings.careMode = this.careMode;
    settings.interests = this.interests.slice();
    settings.personalized = this.personalized;
    if (await ExperienceManager.save(settings)) {
      this.getUIContext().getPromptAction().showToast({ message: '偏好已保存' });
      router.back();
    } else this.error = '保存失败，请重试。当前设置尚未生效。';
    this.saving = false;
  }

  onBackPress(): boolean { return this.saving; }

  build() {
    Column() {
      Row() {
        Button('‹', { type: ButtonType.Normal }).width(48).height(48).fontSize(32).fontColor(T.text)
          .backgroundColor(Color.Transparent).accessibilityText('返回，不保存修改').enabled(!this.saving).onClick(() => router.back())
        Text('我的浏览偏好').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
      }.width('100%').padding({ top: this.getUIContext().px2vp(this.topInset) })
      Scroll() {
        Column({ space: 16 }) {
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
          Button('重新查看欢迎介绍  →', { type: ButtonType.Normal }).width('100%').height(this.careMode ? 58 : 48)
            .fontSize(this.careMode ? 19 : 15).fontColor(T.text).backgroundColor(T.white).borderRadius(14)
            .onClick(() => router.pushUrl({ url: 'pages/OnboardingPage', params: { review: true } }))
          Text('偏好仅保存在本机，保存后生效。').fontSize(this.careMode ? 17 : 13).fontColor(T.muted).width('100%')
        }.width('100%').padding({ left: 20, right: 20, top: 14, bottom: 24 })
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off).enabled(!this.saving)
      if (this.error) { Text(this.error).fontSize(16).fontColor(T.accent).padding(12) }
      Button(this.saving ? '正在保存…' : '保存偏好').height(52).width('90%').fontSize(this.careMode ? 21 : 17)
        .fontColor(T.white).backgroundColor(T.accent).enabled(!this.saving).onClick(() => this.save())
        .margin({ top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
