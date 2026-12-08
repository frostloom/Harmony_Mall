import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { ExperienceManager } from '../common/utils/ExperienceManager';
import { UserManager } from '../common/utils/UserManager';
import { initialExperiencePage } from '../viewmodel/ExperienceSettings';
import { promotionById, promotionProduct, SplashCountdown } from '../viewmodel/PromotionModel';

@Entry
@Component
struct SplashPage {
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  @State seconds: number = 4;
  @State entered: boolean = false;
  @State navigating: boolean = false;
  @State error: string = '';
  private reviewing: boolean = false;
  private countdown: SplashCountdown = new SplashCountdown();
  private tickTimer: number = -1;
  private entranceTimer: number = -1;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, boolean>;
    this.reviewing = params?.review === true;
  }

  onPageShow(): void {
    if (this.navigating || this.error) return;
    this.stopTiming();
    this.countdown.resume(Date.now());
    this.seconds = this.countdown.seconds(Date.now());
    this.tickTimer = setInterval(() => {
      this.seconds = this.countdown.seconds(Date.now());
      if (this.seconds === 0) this.finish(false);
    }, 250);
    this.entranceTimer = setTimeout(() => {
      this.getUIContext().animateTo({ duration: this.careMode ? 0 : 680, curve: Curve.EaseOut }, () => {
        this.entered = true;
      });
    }, 60);
  }

  onPageHide(): void { this.stopTiming(); }
  aboutToDisappear(): void { this.stopTiming(); }
  onBackPress(): boolean { this.finish(false); return true; }

  private stopTiming(): void {
    if (this.tickTimer >= 0) clearInterval(this.tickTimer);
    if (this.entranceTimer >= 0) clearTimeout(this.entranceTimer);
    this.tickTimer = -1;
    this.entranceTimer = -1;
    this.countdown.pause(Date.now());
  }

  private async finish(openActivity: boolean): Promise<void> {
    if (!this.countdown.tryLeave()) return;
    this.navigating = true;
    this.stopTiming();
    try {
      if (this.reviewing) {
        if (openActivity) {
          const activity = promotionById('new-arrivals');
          await router.replaceUrl({ url: activity.page, params: { keyword: '', sort: activity.sort } });
        } else router.back();
      } else {
        const loggedIn = await UserManager.isLoggedIn();
        if (openActivity) AppStorage.setOrCreate('pendingPromotionId', 'new-arrivals');
        await router.replaceUrl({ url: initialExperiencePage(ExperienceManager.snapshot(), loggedIn) });
      }
    } catch (_) {
      if (openActivity) AppStorage.setOrCreate('pendingPromotionId', '');
      this.error = '页面暂未打开，请重试';
      this.entered = true;
      this.navigating = false;
      this.countdown.navigationFailed();
    }
  }

  @Builder
  private productStage() {
    Stack({ alignContent: Alignment.Center }) {
      Circle().width(248).height(248).fill('#FFF9F0')
      Circle().width(208).height(208).fill('#FFDCB2').opacity(0.55)
      Image(promotionProduct('orange_backpack').image_url).width('57%').height(242).padding(10)
        .objectFit(ImageFit.Contain).backgroundColor(T.white).borderRadius(28)
        .rotate({ angle: this.entered ? -7 : -1 }).translate({ x: -27, y: 8 })
        .shadow({ radius: 22, color: '#18A34A22', offsetY: 10 })
      Image(promotionProduct('orange_headphones').image_url).width(98).height(130).padding(8)
        .objectFit(ImageFit.Contain).backgroundColor('#FFFDF8').borderRadius(24)
        .rotate({ angle: this.entered ? 9 : 0 }).translate({ x: 82, y: -38 })
        .shadow({ radius: 18, color: '#14964A24', offsetY: 8 })
      Text('新品上架').fontSize(13).fontWeight(FontWeight.Bold).fontColor('#77371C')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 }).backgroundColor('#FFE49D').borderRadius(10)
        .rotate({ angle: -8 }).translate({ x: 76, y: 90 })
    }.width('100%').height(290).opacity(this.entered ? 1 : 0)
      .scale({ x: this.entered ? 1 : 0.88, y: this.entered ? 1 : 0.88 })
      .translate({ y: this.entered ? 0 : 28 })
  }

  build() {
    Column() {
      Row() {
        Text('广告').fontSize(11).fontColor('#946C55').padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .border({ width: 0.5, color: '#CFB39D' }).borderRadius(5)
        Blank()
        Button(this.error ? '重试进入' : '跳过 ' + this.seconds + 's', { type: ButtonType.Normal })
          .height(44).width(this.careMode ? 106 : 92).fontSize(this.careMode ? 18 : 14)
          .padding(0).fontColor(T.text).backgroundColor('#E6FFFFFF').borderRadius(22)
          .accessibilityText('跳过开屏活动').enabled(!this.navigating).onClick(() => this.finish(false))
      }.width('100%').padding({ left: 24, right: 20, top: this.getUIContext().px2vp(this.topInset) + 6, bottom: 10 })
      Scroll() {
        Column({ space: 14 }) {
          Text('好物焕新季').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Medium).fontColor('#9D3A19')
            .letterSpacing(4).margin({ top: 10 })
          Text('好物上新\n生活加点新').fontSize(this.careMode ? 39 : 43).lineHeight(this.careMode ? 50 : 54)
            .fontWeight(FontWeight.Bold).fontColor('#552918').textAlign(TextAlign.Center)
          Text('给喜欢的日常，添一份刚刚好的心动').fontSize(this.careMode ? 18 : 13)
            .fontColor('#92634B').textAlign(TextAlign.Center)
          this.productStage()
          Row({ space: 10 }) {
            Text(promotionProduct('orange_backpack').name).fontSize(this.careMode ? 18 : 14).fontColor('#75452D')
              .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(promotionProduct('orange_backpack').price).fontSize(this.careMode ? 30 : 27)
              .fontWeight(FontWeight.Bold).fontColor(T.accent)
          }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .backgroundColor('#BFFFFFFF').borderRadius(16)
        }.width('100%').padding({ left: 24, right: 24, bottom: 16 })
      }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      Column({ space: 14 }) {
        if (this.error) { Text(this.error).fontSize(14).fontColor(T.accent) }
        Button('立即逛好物  ›').width('100%').height(this.careMode ? 60 : 54).fontSize(this.careMode ? 22 : 18)
          .fontWeight(FontWeight.Bold).fontColor(T.white).backgroundColor(T.accent).borderRadius(28)
          .enabled(!this.navigating).onClick(() => this.finish(true))
        Row({ space: 10 }) {
          Image($r('app.media.haowu_brand_mark')).width(38).height(38).objectFit(ImageFit.Contain)
          Column({ space: 2 }) {
            Text('好物商城').fontSize(19).fontWeight(FontWeight.Bold).fontColor(T.text)
            Text('好物好价，刚刚好').fontSize(11).fontColor(T.muted)
          }.alignItems(HorizontalAlign.Start)
        }.justifyContent(FlexAlign.Center).width('100%')
      }.width('100%').padding({ left: 26, right: 26, top: 10, bottom: this.getUIContext().px2vp(this.bottomInset) + 18 })
    }.width('100%').height('100%')
      .linearGradient({ angle: 155, colors: [['#FFF4E4', 0], ['#FFDDC4', 0.5], ['#FFFAF4', 1]] })
  }
}
