import router from '@ohos.router';
import { preferences } from '@kit.ArkData';
import { Theme as T } from '../common/constants/Theme';
import { SeckillActivity, SavedSeckillVoucher, SeckillApi } from '../common/network/MarketApi';
import { formatYuan } from '../common/utils/CatalogManager';

@Component
export struct SeckillView {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop embedded: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State activities: SeckillActivity[] = [];
  @State loading: boolean = true;
  @State error: string = '';
  @State filter: string = 'ongoing';
  @State buyingId: number = 0;
  @State checking: boolean = false;
  @State vouchers: SavedSeckillVoucher[] = [];
  @State notice: string = '';
  @State nowMs: number = Date.now();
  private request: number = 0;
  private ticker: number = -1;
  private boundaryReloadAt: number = 0;
  private prefs: preferences.Preferences | null = null;

  aboutToAppear(): void {
    this.loadVouchers();
    this.load();
    this.startTicker();
  }

  onPageShow(): void {
    this.load();
    this.startTicker();
  }
  aboutToDisappear(): void {
    this.request += 1;
    this.stopTicker();
  }

  private startTicker(): void {
    if (this.ticker >= 0) return;
    this.nowMs = Date.now();
    this.ticker = setInterval(() => {
      this.nowMs = Date.now();
      this.checkBoundary();
    }, 1000);
  }

  private stopTicker(): void {
    if (this.ticker >= 0) {
      clearInterval(this.ticker);
      this.ticker = -1;
    }
  }

  /** Reload once when a window opens or expires so filters and stock stay current. */
  private checkBoundary(): void {
    if (this.loading) return;
    let changed = false;
    for (let i = 0; i < this.activities.length; i++) {
      if (this.liveStatus(this.activities[i]) !== this.activities[i].status) {
        changed = true;
        break;
      }
    }
    if (!changed) return;
    const now = Date.now();
    if (now - this.boundaryReloadAt < 3000) return;
    this.boundaryReloadAt = now;
    this.load();
  }

  private timeMs(value: string): number {
    if (!value) return 0;
    const parsed = new Date(value).getTime();
    return Number.isNaN(parsed) ? 0 : parsed;
  }

  /** Status derived from the wall clock makes the countdown flip live. */
  private liveStatus(item: SeckillActivity): string {
    if (item.status === 'ended') return 'ended';
    const start = this.timeMs(item.startAt);
    const end = this.timeMs(item.endAt);
    if (end > 0 && this.nowMs >= end) return 'ended';
    if (start > 0 && this.nowMs < start) return 'upcoming';
    return 'ongoing';
  }

  private remainingLabel(targetMs: number): string {
    const seconds = Math.max(0, Math.floor((targetMs - this.nowMs) / 1000));
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor((seconds % 3600) / 60);
    const secs = seconds % 60;
    return hours.toString().padStart(2, '0') + ':' + minutes.toString().padStart(2, '0') + ':' +
      secs.toString().padStart(2, '0');
  }

  private countdownLabel(item: SeckillActivity): string {
    const status = this.liveStatus(item);
    if (status === 'ongoing') return '距结束 ' + this.remainingLabel(this.timeMs(item.endAt));
    if (status === 'upcoming') return '距开始 ' + this.remainingLabel(this.timeMs(item.startAt));
    return '已结束';
  }

  private heroCountdown(): string {
    for (let i = 0; i < this.activities.length; i++) {
      if (this.liveStatus(this.activities[i]) === 'ongoing') {
        return '限时 1 小时抢购 · 距结束 ' + this.remainingLabel(this.timeMs(this.activities[i].endAt));
      }
    }
    for (let i = 0; i < this.activities.length; i++) {
      if (this.liveStatus(this.activities[i]) === 'upcoming') {
        return '下一场即将开始 · 距开始 ' + this.remainingLabel(this.timeMs(this.activities[i].startAt));
      }
    }
    return '本场已结束，敬请期待下一场';
  }

  private async loadVouchers(): Promise<void> {
    try {
      const hostContext = this.getUIContext().getHostContext() as Context;
      this.prefs = await preferences.getPreferences(hostContext, 'seckill_vouchers');
      const raw = await this.prefs.get('items', '[]') as string;
      const parsed = JSON.parse(raw) as Object[];
      const list: SavedSeckillVoucher[] = [];
      if (Array.isArray(parsed)) {
        for (let i = 0; i < parsed.length; i++) {
          const row = parsed[i] as Record<string, Object>;
          const item = new SavedSeckillVoucher();
          item.activityId = (row['activityId'] as number) || 0;
          item.name = (row['name'] as string) || '秒杀好物';
          item.voucher = (row['voucher'] as string) || '';
          item.status = (row['status'] as string) || '';
          list.push(item);
        }
      }
      this.vouchers = list;
    } catch (_) {}
  }

  private async saveVouchers(): Promise<void> {
    if (!this.prefs) return;
    try {
      await this.prefs.put('items', JSON.stringify(this.vouchers));
      await this.prefs.flush();
    } catch (_) {}
  }

  private async load(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const list = await SeckillApi.activities();
      if (request !== this.request) return;
      this.nowMs = Date.now();
      this.activities = list;
      const ongoing = list.filter((item: SeckillActivity) => item.status === 'ongoing').length;
      const upcoming = list.filter((item: SeckillActivity) => item.status === 'upcoming').length;
      if (this.filter === 'ongoing' && ongoing === 0 && upcoming > 0) this.filter = 'upcoming';
      if (this.filter === 'upcoming' && upcoming === 0 && ongoing > 0) this.filter = 'ongoing';
    } catch (err) {
      if (request === this.request) this.error = (err as Error).message || '秒杀活动暂未加载，请重试';
    } finally {
      if (request === this.request) this.loading = false;
    }
  }

  private count(status: string): number {
    return this.activities.filter((item: SeckillActivity) => this.liveStatus(item) === status).length;
  }

  private visible(): SeckillActivity[] {
    return this.activities.filter((item: SeckillActivity) => this.liveStatus(item) === this.filter);
  }

  private statusLabel(status: string): string {
    if (status === 'ongoing') return '抢购中';
    if (status === 'upcoming') return '即将开始';
    if (status === 'ended') return '已结束';
    return status;
  }

  private voucherLabel(status: string): string {
    if (status === 'queued') return '排队中';
    if (status === 'pending_payment') return '待支付';
    if (status === 'paid') return '已支付';
    if (status === 'fulfilled') return '已履约';
    if (status === 'timeout') return '支付超时';
    if (status === 'cancelled') return '已取消';
    if (status === 'sold_out') return '已抢完';
    return status || '排队中';
  }

  private timeLabel(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return value;
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return month + '-' + day + ' ' + hour + ':' + minute;
  }

  private imageFor(name: string): Resource {
    const text = name;
    if (text.includes('手表') || text.includes('穿戴')) return $r('app.media.orange_watch');
    if (text.includes('耳机')) return $r('app.media.orange_headphones');
    if (text.includes('音箱') || text.includes('手机') || text.includes('数码')) return $r('app.media.orange_speaker');
    if (text.includes('恤') || text.includes('衣') || text.includes('羽绒') || text.includes('冲锋') || text.includes('牛仔') || text.includes('裤')) return $r('app.media.orange_backpack');
    if (text.includes('包') || text.includes('服饰')) return $r('app.media.orange_backpack');
    if (text.includes('鞋')) return $r('app.media.orange_sneaker');
    if (text.includes('沙发') || text.includes('家具')) return $r('app.media.orange_sofa');
    if (text.includes('咖啡') || text.includes('杯') || text.includes('家居')) return $r('app.media.orange_plant');
    if (text.includes('美妆') || text.includes('护手') || text.includes('香水')) return $r('app.media.orange_perfume');
    if (text.includes('食品') || text.includes('坚果') || text.includes('水果') || text.includes('苹果')) return $r('app.media.orange_apple');
    return $r('app.media.orange_ball');
  }

  private async buy(item: SeckillActivity): Promise<void> {
    if (this.buyingId !== 0) return;
    this.buyingId = item.id;
    this.notice = '';
    try {
      const result = await SeckillApi.buy(item.id);
      const saved = new SavedSeckillVoucher();
      saved.activityId = item.id;
      saved.name = item.name;
      saved.voucher = result.voucher;
      saved.status = result.status || 'queued';
      const existing = this.vouchers.filter((v: SavedSeckillVoucher) => v.voucher !== saved.voucher);
      this.vouchers = [saved].concat(existing).slice(0, 10);
      await this.saveVouchers();
      this.notice = '抢购成功，凭证 ' + saved.voucher + ' · ' + this.voucherLabel(saved.status);
      this.getUIContext().getPromptAction().showToast({ message: '已抢到资格，正在生成订单' });
      this.load();
      setTimeout(() => { this.checkVoucher(saved); }, 1500);
    } catch (err) {
      this.notice = (err as Error).message || '抢购失败，请稍后再试';
      this.getUIContext().getPromptAction().showToast({ message: this.notice });
    } finally {
      this.buyingId = 0;
    }
  }

  private async checkVoucher(item: SavedSeckillVoucher): Promise<void> {
    try {
      const view = await SeckillApi.voucher(item.voucher);
      let updated = false;
      const next: SavedSeckillVoucher[] = [];
      for (let i = 0; i < this.vouchers.length; i++) {
        const current = this.vouchers[i];
        if (current.voucher === item.voucher) {
          current.status = view.status || current.status;
          updated = true;
        }
        next.push(current);
      }
      if (updated) {
        this.vouchers = next;
        await this.saveVouchers();
        this.notice = '抢购进度已更新：' + this.voucherLabel(view.status);
      }
    } catch (_) {}
  }

  private async recover(): Promise<void> {
    if (this.checking || this.activities.length === 0) return;
    this.checking = true;
    try {
      let latest = '';
      for (let i = 0; i < this.activities.length; i++) {
        const item = this.activities[i];
        try {
          const view = await SeckillApi.reservation(item.id);
          if (!view.voucher) continue;
          const saved = new SavedSeckillVoucher();
          saved.activityId = item.id;
          saved.name = item.name;
          saved.voucher = view.voucher;
          saved.status = view.status || 'queued';
          const exists = this.vouchers.some((v: SavedSeckillVoucher) => v.voucher === saved.voucher);
          if (!exists) this.vouchers = [saved].concat(this.vouchers).slice(0, 10);
          latest = saved.voucher;
        } catch (_) {}
      }
      await this.saveVouchers();
      if (latest.length > 0) {
        this.notice = '已找回最近的秒杀凭证 ' + latest;
      } else {
        this.notice = '暂无进行中的秒杀资格，选一件好物试试手气';
      }
    } finally {
      this.checking = false;
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('限时秒杀').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('好价限量 · 整点开抢').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('我的订单', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).padding({ left: 12, right: 12 })
        .onClick(() => router.pushUrl({ url: 'pages/OrderListPage', params: { filter: 'all' } }))
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private hero() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Column({ space: 4 }) {
          Text('今日限量好价').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(Color.White)
          Text(this.heroCountdown()).fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Bold)
            .fontColor('#FFF2B0').maxLines(2)
          Text('抢到资格后自动生成订单，请在订单页完成支付').fontSize(this.careMode ? 16 : 12)
            .fontColor('#FFE8DB').maxLines(2)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text('秒').fontSize(this.careMode ? 44 : 38).fontWeight(FontWeight.Bold).fontColor(Color.White)
          .padding({ left: 14, right: 14, top: 8, bottom: 8 }).backgroundColor('#33FFFFFF').borderRadius(14)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 8 }) {
        Button('刷新活动', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
          .fontColor(T.accent).backgroundColor(Color.White).borderRadius(12).padding({ left: 14, right: 14 })
          .enabled(!this.loading).onClick(() => this.load())
        Button(this.checking ? '查询中…' : '找回我的抢购资格', { type: ButtonType.Normal }).height(40)
          .fontSize(this.careMode ? 17 : 13).fontColor(T.accent).backgroundColor(Color.White).borderRadius(12)
          .padding({ left: 14, right: 14 }).enabled(!this.checking).onClick(() => this.recover())
      }.width('100%')
    }.width('100%').padding(16).borderRadius(20)
      .linearGradient({ angle: 135, colors: [['#CF461C', 0], ['#E8732D', 1]] })
      .shadow({ color: '#22000000', radius: 16, offsetY: 6 })
  }

  @Builder
  private voucherList() {
    if (this.vouchers.length > 0) {
      Column({ space: 8 }) {
        Row() {
          Text('我的抢购').fontSize(this.careMode ? 20 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
          Blank()
          Text('点击查询最新进度').fontSize(this.careMode ? 15 : 11).fontColor(T.subtle)
        }.width('100%')
        ForEach(this.vouchers, (item: SavedSeckillVoucher) => {
          Row({ space: 10 }) {
            Column({ space: 3 }) {
              Text(item.name).fontSize(this.careMode ? 18 : 14).fontWeight(FontWeight.Medium).fontColor(T.text)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
              Text('凭证 ' + item.voucher).fontSize(this.careMode ? 15 : 11).fontColor(T.muted)
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Text(this.voucherLabel(item.status)).fontSize(this.careMode ? 16 : 12).fontColor(T.accent)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor(T.accentSoft).borderRadius(10)
            Button('查询', { type: ButtonType.Normal }).height(36).fontSize(this.careMode ? 15 : 12)
              .fontColor(T.text).backgroundColor(T.background).borderRadius(10)
              .onClick(() => { this.checkVoucher(item); })
          }.width('100%').padding(12).backgroundColor(T.white).borderRadius(14)
            .border({ width: 0.5, color: T.border })
        }, (item: SavedSeckillVoucher) => item.voucher)
      }.width('100%')
    }
  }

  @Builder
  private filterTab(label: string, value: string) {
    Button(label + ' ' + this.count(value), { type: ButtonType.Normal }).layoutWeight(1)
      .height(this.careMode ? 50 : 42).fontSize(this.careMode ? 18 : 14)
      .fontColor(this.filter === value ? T.accent : T.muted)
      .backgroundColor(this.filter === value ? T.accentSoft : T.white).borderRadius(12)
      .accessibilityText(label + (this.filter === value ? '，已选中' : ''))
      .onClick(() => this.filter = value)
  }

  @Builder
  private activityCard(item: SeckillActivity) {
    Column({ space: 12 }) {
      Row({ space: 14 }) {
        Image(this.imageFor(item.name)).width(this.careMode ? 104 : 92).height(this.careMode ? 104 : 92)
          .objectFit(ImageFit.Cover).borderRadius(16).backgroundColor(T.photo)
        Column({ space: 6 }) {
          Row({ space: 6 }) {
            Text(this.statusLabel(this.liveStatus(item))).fontSize(this.careMode ? 15 : 11).fontColor(T.accent)
              .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
            if (item.spec.length > 0) {
              Text(item.spec).fontSize(this.careMode ? 15 : 11).fontColor(T.muted).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            }
          }.width('100%')
          Text(item.name).fontSize(this.careMode ? 20 : 17).fontWeight(FontWeight.Bold).fontColor(T.text)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          if (item.subtitle.length > 0) {
            Text(item.subtitle).fontSize(this.careMode ? 16 : 12).fontColor(T.muted).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          }
          Row({ space: 6 }) {
            Text(formatYuan(item.seckillPriceCent)).fontSize(this.careMode ? 28 : 24)
              .fontWeight(FontWeight.Bold).fontColor(T.accent)
            if (item.originalPriceCent > item.seckillPriceCent) {
              Text(formatYuan(item.originalPriceCent)).fontSize(this.careMode ? 16 : 12).fontColor(T.subtle)
                .decoration({ type: TextDecorationType.LineThrough, color: T.subtle })
            }
            Blank()
            Text('仅剩 ' + item.remain + ' 件').fontSize(this.careMode ? 16 : 12)
              .fontColor(item.remain > 0 ? T.text : T.subtle)
          }.width('100%').alignItems(VerticalAlign.Bottom)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Top)
      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Text(this.timeLabel(item.startAt) + ' - ' + this.timeLabel(item.endAt))
            .fontSize(this.careMode ? 15 : 11).fontColor(T.muted).width('100%')
          Text(this.countdownLabel(item)).fontSize(this.careMode ? 18 : 13).fontWeight(FontWeight.Bold)
            .fontColor(this.liveStatus(item) === 'ended' ? T.subtle : T.accent).width('100%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Button(this.buttonLabel(item), { type: ButtonType.Normal }).height(this.careMode ? 46 : 40)
          .fontSize(this.careMode ? 18 : 14).fontWeight(FontWeight.Medium)
          .fontColor(this.canBuy(item) ? T.white : T.subtle)
          .backgroundColor(this.canBuy(item) ? T.accent : T.border).borderRadius(12)
          .padding({ left: 18, right: 18 })
          .enabled(this.canBuy(item) && this.buyingId === 0)
          .onClick(() => { this.buy(item); })
      }.width('100%').alignItems(VerticalAlign.Center)
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18)
      .border({ width: 0.5, color: this.liveStatus(item) === 'ongoing' ? '#F0D5C1' : T.border })
  }

  private canBuy(item: SeckillActivity): boolean {
    return this.liveStatus(item) === 'ongoing' && item.remain > 0;
  }

  private buttonLabel(item: SeckillActivity): string {
    if (this.buyingId === item.id) return '抢购中…';
    if (this.liveStatus(item) === 'upcoming') return '即将开始';
    if (this.liveStatus(item) === 'ended') return '已结束';
    if (item.remain <= 0) return '已抢完';
    return '立即抢购';
  }

  build() {
    Column() {
      if (!this.embedded) {
        this.pageToolbar()
      }
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载秒杀活动…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.error.length > 0) {
        Column({ space: 16 }) {
          Text(this.error).fontColor(T.muted).fontSize(this.careMode ? 18 : 15).textAlign(TextAlign.Center)
          Button('重试').height(44).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
            .onClick(() => this.load())
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).padding({ left: 24, right: 24 })
      } else {
        List({ space: 12 }) {
          ListItem() { this.hero() }
          if (this.notice.length > 0) {
            ListItem() {
              Text(this.notice).fontSize(this.careMode ? 17 : 13).fontColor(T.heroText).width('100%')
                .padding(12).backgroundColor(T.hero).borderRadius(12)
            }
          }
          if (this.vouchers.length > 0) {
            ListItem() { this.voucherList() }
          }
          ListItem() {
            Row({ space: 8 }) {
              this.filterTab('抢购中', 'ongoing')
              this.filterTab('即将开始', 'upcoming')
              this.filterTab('已结束', 'ended')
            }.width('100%')
          }
          if (this.visible().length === 0) {
            ListItem() {
              Column({ space: 12 }) {
                Image($r('app.media.orange_ball')).width(64).height(64).opacity(0.6)
                Text(this.filter === 'ongoing' ? '当前没有进行中的秒杀' : (this.filter === 'upcoming' ? '暂无即将开始的秒杀' : '暂无已结束的秒杀'))
                  .fontSize(this.careMode ? 20 : 16).fontColor(T.muted)
              }.width('100%').padding({ top: 40, bottom: 40 }).justifyContent(FlexAlign.Center)
            }
          }
          ForEach(this.visible(), (item: SeckillActivity) => {
            ListItem() { this.activityCard(item) }
          }, (item: SeckillActivity) => item.id.toString() + item.status + item.remain.toString() + this.liveStatus(item))
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 8, bottom: 16 })
          .scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.embedded ? 0 : this.getUIContext().px2vp(this.bottomInset) })
  }
}

@Entry
@Component
struct SeckillPage {
  build() { Column() { SeckillView() }.width('100%').height('100%') }
}
