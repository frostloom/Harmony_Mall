import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ExperienceManager } from '../common/utils/ExperienceManager';
import { UserManager } from '../common/utils/UserManager';
import { ExperienceSettings } from '../viewmodel/ExperienceSettings';
import { ModeOptions, InterestOptions, interestCategories } from '../view/ExperienceOptions';
import { CategoryItem } from '../viewmodel/CategoryItem';

@Entry
@Component
struct OnboardingPage {
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State step: number = 0;
  @State careMode: boolean = false;
  @State interests: number[] = [];
  @State personalized: boolean = true;
  @State saving: boolean = false;
  @State error: string = '';
  private reviewing: boolean = false;
  private swiper: SwiperController = new SwiperController();

  aboutToAppear(): void {
    const saved = ExperienceManager.snapshot();
    const params = router.getParams() as Record<string, boolean>;
    this.reviewing = params?.review === true;
    this.step = this.reviewing ? 0 : saved.step;
    this.careMode = saved.careMode;
    this.interests = saved.interests;
    this.personalized = saved.personalized;
  }

  private draft(nextStep: number, completed: boolean): ExperienceSettings {
    const settings = new ExperienceSettings();
    settings.step = nextStep;
    settings.completed = completed;
    settings.careMode = this.careMode;
    settings.interests = this.interests.slice();
    settings.personalized = this.personalized;
    return settings;
  }

  private async move(nextStep: number): Promise<void> {
    if (this.saving) return;
    this.saving = true;
    this.error = '';
    const saved = this.reviewing || await ExperienceManager.save(this.draft(nextStep, false));
    this.saving = false;
    if (!saved) {
      this.error = '设置暂未保存，请重试';
      this.swiper.changeIndex(this.step, false);
      return;
    }
    this.step = nextStep;
    this.swiper.changeIndex(nextStep, false);
  }

  private async start(): Promise<void> {
    if (this.saving) return;
    this.saving = true;
    this.error = '';
    if (!await ExperienceManager.save(this.draft(3, true))) {
      this.error = '保存失败，请再试一次';
      this.saving = false;
      return;
    }
    try {
      if (this.reviewing) { router.back(); return; }
      const loggedIn = await UserManager.isLoggedIn();
      await router.replaceUrl({ url: loggedIn ? 'pages/MainPage' : 'pages/LoginPage' });
    } catch (_) { this.error = '页面打开失败，请重试'; }
    finally { this.saving = false; }
  }

  onBackPress(): boolean {
    if (this.saving) return true;
    if (this.step > 0) { this.move(this.step - 1); return true; }
    return false;
  }

  @Builder
  private heading(kicker: string, title: string, subtitle: string) {
    Column({ space: 12 }) {
      Text(kicker).fontSize(this.careMode ? 16 : 12).letterSpacing(2).fontWeight(FontWeight.Medium).fontColor(T.accent)
      Text(title).fontSize(this.careMode ? 32 : 30).fontWeight(FontWeight.Bold).fontColor(T.text).lineHeight(this.careMode ? 43 : 40)
      Text(subtitle).fontSize(this.careMode ? 19 : 15).fontColor(T.muted).lineHeight(this.careMode ? 29 : 23)
    }.width('100%').alignItems(HorizontalAlign.Start).padding({ top: 16, bottom: 24 })
  }

  @Builder
  private welcome() {
    Column() {
      this.heading('HELLO, 橙白', '把喜欢，装进日常。', '从一件心动好物开始，\n发现更合你心意的生活。')
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(270).height(270).fill(T.hero)
        Row({ space: 10 }) {
          Column({ space: 8 }) {
            Image($r('app.media.orange_backpack')).width('100%').height(165).objectFit(ImageFit.Contain)
              .backgroundColor('#F3E9DD').borderRadius(14)
            Text('轻装出发').fontSize(15).fontWeight(FontWeight.Medium).fontColor(T.text)
            Text('把日常背在身上').fontSize(11).fontColor(T.muted)
          }.width('46%').padding(9).backgroundColor(T.white).borderRadius(20)
            .rotate({ angle: -7 }).margin({ bottom: 24 })
          Column({ space: 8 }) {
            Image($r('app.media.orange_speaker')).width('100%').height(125).objectFit(ImageFit.Contain)
              .backgroundColor('#EEEDE4').borderRadius(14)
            Text('听见好心情').fontSize(15).fontWeight(FontWeight.Medium).fontColor(T.text)
            Text('让喜欢触手可及').fontSize(11).fontColor(T.muted)
          }.width('44%').padding(9).backgroundColor(T.white).borderRadius(20)
            .rotate({ angle: 7 }).margin({ top: 45 })
        }.width('100%').justifyContent(FlexAlign.Center)
      }.width('100%').height(280).accessibilityText('通勤背包和便携音箱，发现日常好物')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(['精选好物', '按喜好发现', '大字更轻松'], (label: string) => {
          Text(label).fontSize(this.careMode ? 16 : 12).fontColor(T.heroText).padding({ left: 9, right: 9, top: 8, bottom: 8 })
            .backgroundColor(T.header).borderRadius(20).margin(4)
        }, (label: string) => label)
      }.width('100%').margin({ top: 18, bottom: 12 })
    }.width('100%')
  }

  @Builder
  private modePage() {
    Column() {
      this.heading('01 · 看得舒服', '选一种舒服的看法', '为自己选，也可以帮家人选。\n之后随时都能调整。')
      ModeOptions({ careMode: $careMode })
      Column({ space: 12 }) {
        Text('预览 · 你看到的商品').fontSize(this.careMode ? 17 : 12).fontColor(T.muted).width('100%')
        Row({ space: 14 }) {
          Image($r('app.media.orange_apple')).width(78).height(88).objectFit(ImageFit.Contain)
            .backgroundColor('#F4F5E9').borderRadius(12)
          Column({ space: 8 }) {
            Text('新鲜红富士苹果').fontSize(this.careMode ? 22 : 15).fontWeight(FontWeight.Medium).fontColor(T.text)
            Text('6个装 · 脆甜多汁').fontSize(this.careMode ? 18 : 12).fontColor(T.muted)
            Text('¥49.9').fontSize(this.careMode ? 30 : 24).fontWeight(FontWeight.Bold).fontColor(T.accent)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
        Text(this.careMode ? '关怀版将商品改为单列，主要按钮更好点。' : '标准版保留交错双列，轻松浏览更多好物。')
          .fontSize(this.careMode ? 17 : 13).fontColor(T.muted).lineHeight(this.careMode ? 26 : 20).width('100%')
      }.width('100%').padding(18).backgroundColor(T.white).borderRadius(18).margin({ top: 20, bottom: 12 })
    }.width('100%')
  }

  @Builder
  private interestsPage() {
    Column() {
      this.heading('02 · 更懂你一点', '你对哪些好物感兴趣？', '可以多选，也可以直接下一步。\n喜欢的品类会优先出现在首页。')
      InterestOptions({ interests: $interests, careMode: this.careMode })
      Row({ space: 12 }) {
        Column({ space: 5 }) {
          Text('按兴趣推荐').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Medium).fontColor(T.text)
          Text('关闭后按默认顺序展示').fontSize(this.careMode ? 16 : 12).fontColor(T.muted)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Toggle({ type: ToggleType.Switch, isOn: this.personalized }).selectedColor(T.accent)
          .accessibilityText('按兴趣推荐').onChange((value: boolean) => this.personalized = value)
      }.width('100%').padding(16).backgroundColor(T.white).borderRadius(16)
      Text('这些偏好只保存在本机；所有品类仍可查看。').fontSize(this.careMode ? 16 : 12)
        .fontColor(T.muted).lineHeight(this.careMode ? 25 : 20).width('100%').margin({ top: 16, bottom: 12 })
    }.width('100%')
  }

  @Builder
  private readyPage() {
    Column({ space: 16 }) {
      Stack() {
        Circle().width(116).height(116).fill(T.accentSoft)
        Image($r('app.media.orange_brand_mark')).width(72).height(72).objectFit(ImageFit.Contain)
      }.margin({ top: 32, bottom: 4 })
      Text('准备好，遇见喜欢。').fontSize(this.careMode ? 30 : 27).fontWeight(FontWeight.Bold).fontColor(T.text)
      Text('你的商城，已经准备好了。').fontSize(this.careMode ? 19 : 15).fontColor(T.muted)
      Column({ space: 20 }) {
        this.summaryRow('浏览方式', this.careMode ? '大字关怀版' : '标准版')
        Divider().color(T.border)
        this.summaryRow('兴趣品类', this.interests.length > 0 ? interestCategories.filter((item: CategoryItem) =>
          this.interests.includes(item.id)).map((item: CategoryItem) => item.name).join('、') : '先看看全部好物')
        Divider().color(T.border)
        this.summaryRow('首页推荐', this.personalized && this.interests.length > 0 ? '喜欢的优先，更多的也不错过' : '默认精选顺序')
      }.padding(22).width('100%').backgroundColor(T.white).borderRadius(20).margin({ top: 12 })
      Text('以后在首页「偏好」或「我的 → 设置」里修改。')
        .fontSize(this.careMode ? 17 : 13).fontColor(T.muted).lineHeight(this.careMode ? 26 : 21)
        .textAlign(TextAlign.Center).padding({ left: 12, right: 12, bottom: 12 })
    }.width('100%')
  }

  @Builder
  private summaryRow(label: string, value: string) {
    Column({ space: 7 }) {
      Text(label).fontSize(this.careMode ? 16 : 12).fontColor(T.muted)
      Text(value).fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Medium).fontColor(T.text).lineHeight(this.careMode ? 30 : 25)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Image($r('app.media.orange_brand_mark')).width(27).height(27)
        Text('橙白').fontSize(19).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Button(this.careMode ? '标准字' : '大字', { type: ButtonType.Normal }).height(44).fontSize(16)
          .fontColor(T.accent).backgroundColor(Color.Transparent).borderRadius(12).enabled(!this.saving)
          .accessibilityText(this.careMode ? '切换标准版' : '切换大字关怀版').onClick(() => this.careMode = !this.careMode)
        if (this.reviewing) {
          Button('关闭').height(44).fontSize(15).fontColor(T.muted).backgroundColor(Color.Transparent).enabled(!this.saving)
            .onClick(() => router.back())
        } else if (this.step === 0) {
          Button('跳过介绍').height(44).fontSize(14).fontColor(T.muted).backgroundColor(Color.Transparent).enabled(!this.saving)
            .onClick(() => this.move(1))
        }
      }.width('100%').padding({ left: 24, right: 16, top: this.getUIContext().px2vp(this.topInset) + 6 })
      Swiper(this.swiper) {
        Scroll() { this.welcome() }.scrollBar(BarState.Off).width('100%').height('100%').padding({ left: 24, right: 24 })
        Scroll() { this.modePage() }.scrollBar(BarState.Off).width('100%').height('100%').padding({ left: 24, right: 24 })
        Scroll() { this.interestsPage() }.scrollBar(BarState.Off).width('100%').height('100%').padding({ left: 24, right: 24 })
        Scroll() { this.readyPage() }.scrollBar(BarState.Off).width('100%').height('100%').padding({ left: 24, right: 24 })
      }.index(this.step).loop(false).indicator(false).autoPlay(false).duration(this.careMode ? 0 : 240)
        .layoutWeight(1).width('100%').disableSwipe(this.saving).enabled(!this.saving)
        .onChange((index: number) => { if (index !== this.step) this.move(index); })
      Column({ space: 14 }) {
        Row({ space: 6 }) {
          ForEach([0, 1, 2, 3], (index: number) => {
            Row().height(5).width(this.step === index ? 24 : 6).borderRadius(3)
              .backgroundColor(this.step === index ? T.accent : '#E6DAD0')
          }, (index: number) => index.toString())
          Text((this.step + 1) + ' / 4').fontSize(this.careMode ? 16 : 12).fontColor(T.muted).margin({ left: 8 })
        }.justifyContent(FlexAlign.Center).width('100%').accessibilityText('引导第' + (this.step + 1) + '页，共4页')
        if (this.error) { Text(this.error).fontSize(16).fontColor(T.accent).width('100%').textAlign(TextAlign.Center) }
        Row({ space: 12 }) {
          if (this.step > 0) {
            Button('上一步').width(this.careMode ? 100 : 88).height(52).fontSize(this.careMode ? 19 : 16)
              .fontColor(T.text).backgroundColor(T.white).border({ width: 1, color: T.border }).enabled(!this.saving)
              .onClick(() => this.move(this.step - 1))
          }
          Button(this.saving ? '正在保存…' : (this.step === 3 ? '开始体验' : '下一步'))
            .layoutWeight(1).height(52).fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Medium)
            .backgroundColor(T.accent).fontColor(T.white).enabled(!this.saving)
            .onClick(() => { if (this.step === 3) this.start(); else this.move(this.step + 1); })
        }.width('100%')
      }.width('100%').padding({ left: 24, right: 24, top: 14, bottom: this.getUIContext().px2vp(this.bottomInset) + 18 })
    }.width('100%').height('100%').linearGradient({ angle: 180, colors: [[T.header, 0], [T.background, 0.85]] })
  }
}
