import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { MerchantApi, MerchantShop, ShopOverview, SeckillActivity, SeckillApi } from '../common/network/MarketApi';
import {
  SellerApi,
  SellerProduct,
  SellerProductForm,
  SellerSeckillGood,
  SellerSeckillPromotion,
  SellerSeckillForm,
  SellerVariant
} from '../common/network/SellerApi';
import { formatYuan } from '../common/utils/CatalogManager';
import { AccountModeManager } from '../common/utils/AccountModeManager';
import { UserManager } from '../common/utils/UserManager';
import { clearUserData } from '../entryability/EntryAbility';

class SellerColors {
  static readonly ink: string = '#3A1A0A';
  static readonly primary: string = '#FF5000';
  static readonly primaryDark: string = '#D93E00';
  static readonly soft: string = '#FFF1E8';
  static readonly bg: string = '#F7F7F7';
  static readonly text: string = '#222222';
  static readonly muted: string = '#888888';
  static readonly subtle: string = '#B0B0B0';
  static readonly border: string = '#F0F0F0';
  static readonly amber: string = '#FF8A00';
  static readonly amberSoft: string = '#FFF4E0';
}

class ProductFilterOption {
  value: string;
  label: string;

  constructor(value: string, label: string) {
    this.value = value;
    this.label = label;
  }
}

const PRODUCT_FILTERS: ProductFilterOption[] = [
  new ProductFilterOption('ALL', '全部'),
  new ProductFilterOption('PUBLISHED', '已发布'),
  new ProductFilterOption('DRAFT', '草稿'),
  new ProductFilterOption('PENDING_REVIEW', '审核中'),
  new ProductFilterOption('DELISTED', '已下架')
];

const SELLER_STYLES: string[] = ['简约', '活力', '轻奢', '科技', '国潮'];
const COVER_STYLES: string[] = ['暖橙', '清新', '深蓝', '黑白', '自然'];
const SELLER_CATEGORIES: string[] = ['时尚服饰', '数码家电', '居家生活', '美妆护肤', '鞋靴运动', '生鲜果蔬', '烘焙零食', '玩具亲子'];

@Component
export struct SellerWorkspace {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageProp('currentUsername') username: string = '';
  @State tab: string = 'dashboard';
  @State headerTitle: string = '商家工作台';
  @State headerSubtitle: string = '经营概览与快捷入口';
  @State loading: boolean = true;
  @State displayName: string = '';
  @State refreshing: boolean = false;
  @State busy: boolean = false;
  @State error: string = '';
  @State notice: string = '';
  @State shops: MerchantShop[] = [];
  @State shopId: number = 0;
  @State overview: ShopOverview = new ShopOverview();
  @State products: SellerProduct[] = [];
  @State activities: SeckillActivity[] = [];
  @State catalog: SellerSeckillGood[] = [];
  @State promotions: SellerSeckillPromotion[] = [];
  @State nowMs: number = Date.now();
  @State showPublish: boolean = false;
  @State productQuery: string = '';
  @State productFilter: string = 'ALL';
  @State pName: string = '';
  @State pSpec: string = '';
  @State pCategory: string = '时尚服饰';
  @State pPrice: string = '99';
  @State pStock: string = '20';
  @State pStyle: string = '简约';
  @State pCover: string = '暖橙';
  @State styleProductId: number = 0;
  @State styleVariantName: string = '';
  @State styleVariantPrice: string = '';
  @State seckillGoodsId: number = 0;
  @State seckillPrice: string = '';
  @State seckillQty: string = '5';
  @State seckillHours: number = 1;
  private ticker: number = -1;
  private seq: number = 0;

  aboutToAppear(): void {
    this.startTicker();
    this.loadAll();
  }

  onPageShow(): void {
    if (this.shopId > 0) this.loadAll();
  }

  aboutToDisappear(): void {
    this.seq += 1;
    this.stopTicker();
  }

  private startTicker(): void {
    if (this.ticker >= 0) return;
    this.nowMs = Date.now();
    this.ticker = setInterval(() => { this.nowMs = Date.now(); }, 1000);
  }

  private stopTicker(): void {
    if (this.ticker >= 0) {
      clearInterval(this.ticker);
      this.ticker = -1;
    }
  }

  private selectedShop(): MerchantShop | null {
    return this.shops.find((shop: MerchantShop) => shop.shopId === this.shopId) || null;
  }

  private selectedStyleProduct(): SellerProduct | null {
    return this.products.find((product: SellerProduct) => product.productId === this.styleProductId) || null;
  }

  private selectedSeckillGood(): SellerSeckillGood | null {
    return this.catalog.find((good: SellerSeckillGood) => good.id === this.seckillGoodsId) || null;
  }

  private async loadAll(): Promise<void> {
    const request = ++this.seq;
    if (this.products.length === 0) this.loading = true;
    else this.refreshing = true;
    this.error = '';
    UserManager.getCurrentUser().then((user) => {
      if (user) this.displayName = user.nickname || user.email || user.username || '';
    }).catch(() => {});
    try {
      const shops = await MerchantApi.myShops();
      if (request !== this.seq) return;
      this.shops = shops;
      if (shops.length > 0 && !shops.some((shop: MerchantShop) => shop.shopId === this.shopId)) {
        this.shopId = shops[0].shopId;
      }
      if (this.shopId > 0) {
        this.headerSubtitle = this.subtitleFor(this.tab);
        await this.loadWorkspaceData(request);
      } else {
        this.products = [];
        this.overview = new ShopOverview();
      }
    } catch (err) {
      if (request === this.seq) this.error = (err as Error).message || '商家工作台加载失败，请重试';
    } finally {
      if (request === this.seq) {
        this.loading = false;
        this.refreshing = false;
      }
    }
  }

  private async loadWorkspaceData(request: number): Promise<void> {
    if (this.shopId <= 0) return;
    const shopId = this.shopId;
    try {
      this.overview = await MerchantApi.overview(shopId);
    } catch (_) {}
    try {
      const products = await SellerApi.listProducts(shopId);
      if (request !== this.seq) return;
      this.products = products;
      if (this.styleProductId === 0 && products.length > 0) this.applyStyleSelection(products[0]);
      else if (this.styleProductId > 0 && !products.some((p: SellerProduct) => p.productId === this.styleProductId)) {
        if (products.length > 0) this.applyStyleSelection(products[0]);
      }
    } catch (err) {
      if (request === this.seq) this.error = (err as Error).message || '商品列表暂未加载';
    }
    try {
      const activities = await SeckillApi.activities();
      if (request === this.seq) this.activities = activities;
    } catch (_) {}
    await this.loadSeckillMeta(request);
  }

  private async loadSeckillMeta(request: number): Promise<void> {
    try {
      const raw = await SellerApi.seckillCatalog();
      const catalog = raw.filter((good: SellerSeckillGood) =>
        good.type !== 'subscription' && good.onSale && good.stock > 0);
      if (request === this.seq) {
        this.catalog = catalog;
        if (this.seckillGoodsId === 0 && catalog.length > 0) {
          this.selectGood(catalog[0]);
        } else if (this.seckillGoodsId > 0 && !catalog.some((good: SellerSeckillGood) => good.id === this.seckillGoodsId)) {
          if (catalog.length > 0) this.selectGood(catalog[0]);
          else this.seckillGoodsId = 0;
        }
      }
    } catch (_) {}
    try {
      const promotions = await SellerApi.seckillPromotions();
      if (request === this.seq) this.promotions = promotions;
    } catch (err) {
      if (request === this.seq && this.tab === 'seckill') {
        this.error = (err as Error).message || '秒杀活动暂未加载';
      }
    }
  }

  private async reloadProducts(): Promise<void> {
    if (this.shopId <= 0) return;
    try {
      const list = await SellerApi.listProducts(this.shopId);
      this.products = list;
      if (this.styleProductId > 0) {
        const current = list.find((p: SellerProduct) => p.productId === this.styleProductId);
        if (current) this.applyStyleSelection(current);
        else if (list.length > 0) this.applyStyleSelection(list[0]);
      } else if (list.length > 0) {
        this.applyStyleSelection(list[0]);
      }
    } catch (err) {
      this.error = (err as Error).message || '商品列表刷新失败';
    }
  }

  private async reloadSeckill(): Promise<void> {
    const request = ++this.seq;
    try {
      const activities = await SeckillApi.activities();
      if (request === this.seq) this.activities = activities;
    } catch (_) {}
    await this.loadSeckillMeta(request);
  }

  private titleFor(tab: string): string {
    if (tab === 'products') return '商品管理';
    if (tab === 'style') return '样式工坊';
    if (tab === 'seckill') return '秒杀管理';
    if (tab === 'account') return '我的';
    return '商家工作台';
  }

  private subtitleFor(tab: string): string {
    if (tab === 'products') return '发布商品 · 审核上架 · 风格配置';
    if (tab === 'style') return '商品风格 · 封面主题 · 风格款';
    if (tab === 'seckill') return '限时 1 小时秒杀 · 实时倒计时';
    if (tab === 'account') return '店铺 · 模式 · 账号设置';
    return (this.selectedShop()?.name) || '经营概览与快捷入口';
  }

  private switchTab(tab: string): void {
    this.tab = tab;
    this.headerTitle = this.titleFor(tab);
    this.headerSubtitle = this.subtitleFor(tab);
    this.notice = '';
    this.error = '';
    if (tab === 'products') this.reloadProducts();
    if (tab === 'seckill') this.reloadSeckill();
    if (tab === 'dashboard') this.loadAll();
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  // ---------- Product helpers ----------

  private statusLabel(status: string): string {
    if (status === 'DRAFT') return '草稿';
    if (status === 'PENDING_REVIEW') return '审核中';
    if (status === 'PUBLISHED') return '已发布';
    if (status === 'DELISTED') return '已下架';
    return status || '—';
  }

  private statusColor(status: string): string {
    if (status === 'PUBLISHED') return SellerColors.primary;
    if (status === 'DRAFT') return SellerColors.amber;
    return SellerColors.muted;
  }

  private statusBg(status: string): string {
    if (status === 'PUBLISHED') return SellerColors.soft;
    if (status === 'DRAFT') return SellerColors.amberSoft;
    return T.background;
  }

  private previewImage(name: string, category: string, cover: string): Resource {
    const text = name + ' ' + category;
    if (text.includes('AI Token') || text.includes('AI 月卡') || category.includes('AI 服务')) {
      return $r('app.media.haowu_brand_mark');
    }
    if (cover === '清新') return $r('app.media.orange_plant');
    if (cover === '深蓝') return $r('app.media.orange_speaker');
    if (cover === '黑白') return $r('app.media.orange_headphones');
    if (cover === '自然') return $r('app.media.orange_apple');
    if (text.includes('手表') || text.includes('穿戴')) return $r('app.media.orange_watch');
    if (text.includes('耳机') || text.includes('headphone')) return $r('app.media.orange_headphones');
    if (text.includes('音箱') || text.includes('充电') || text.includes('手机') || text.includes('数码')) return $r('app.media.orange_speaker');
    if (text.includes('包') || text.includes('卫衣') || text.includes('服饰') || text.includes('t恤')) return $r('app.media.orange_backpack');
    if (text.includes('鞋')) return $r('app.media.orange_sneaker');
    if (text.includes('沙发') || text.includes('家具')) return $r('app.media.orange_sofa');
    if (text.includes('咖啡') || text.includes('杯') || text.includes('家居') || text.includes('植物')) return $r('app.media.orange_plant');
    if (text.includes('美妆') || text.includes('护手') || text.includes('香水')) return $r('app.media.orange_perfume');
    if (text.includes('食品') || text.includes('坚果') || text.includes('水果') || text.includes('苹果')) return $r('app.media.orange_apple');
    return $r('app.media.orange_ball');
  }

  private productImage(product: SellerProduct): Resource {
    return this.previewImage(product.name, product.category, product.coverLabel());
  }

  private applyStyleSelection(product: SellerProduct): void {
    this.styleProductId = product.productId;
    this.pStyle = product.styleLabel();
    this.pCover = product.coverLabel();
    this.styleVariantName = product.styleLabel() + '款';
    this.styleVariantPrice = (product.priceCents / 100).toString();
  }

  private selectStyleProduct(product: SellerProduct): void {
    this.applyStyleSelection(product);
    this.notice = '';
    this.error = '';
  }

  private beginPublish(): void {
    this.showPublish = !this.showPublish;
    this.notice = '';
    this.error = '';
  }

  private async publishProduct(): Promise<void> {
    if (this.busy) return;
    const name = this.pName.trim();
    if (name.length === 0) { this.toast('请填写商品名称'); return; }
    const priceValue = Number(this.pPrice);
    if (!Number.isFinite(priceValue) || priceValue <= 0) { this.toast('请填写正确的价格'); return; }
    const stockValue = Number(this.pStock);
    if (!Number.isFinite(stockValue) || stockValue < 0 || !Number.isInteger(stockValue)) {
      this.toast('库存须为非负整数');
      return;
    }
    const form = new SellerProductForm();
    form.name = name;
    form.spec = this.pSpec.trim();
    form.priceCents = Math.round(priceValue * 100);
    form.category = this.pCategory;
    form.style = this.pStyle;
    form.cover = this.pCover;
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      let product = await SellerApi.createProduct(this.shopId, form);
      let message = '商品草稿已创建';
      try {
        product = await SellerApi.submitProduct(product.productId, product.version);
        message = '已提交平台审核';
      } catch (_) {}
      if (product.status === 'PENDING_REVIEW') {
        try {
          product = await SellerApi.approveProduct(product.productId, product.version);
          message = '商品已发布上架';
        } catch (_) {
          message = '已提交审核，等待平台审核';
        }
      }
      if (product.status === 'PUBLISHED' && stockValue > 0) {
        try { await MerchantApi.stockIn(this.shopId, product.productId, stockValue, '新商品上架入库'); } catch (_) {}
      }
      this.notice = message + '：' + product.name;
      this.toast(message);
      this.pName = '';
      this.pSpec = '';
      this.showPublish = false;
      await this.reloadProducts();
    } catch (err) {
      this.error = (err as Error).message || '商品发布失败，请重试';
    } finally {
      this.busy = false;
    }
  }

  private async advanceProduct(product: SellerProduct): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      let current = product;
      if (current.status === 'DRAFT') {
        current = await SellerApi.submitProduct(current.productId, current.version);
      }
      if (current.status === 'PENDING_REVIEW') {
        try {
          current = await SellerApi.approveProduct(current.productId, current.version);
          this.notice = '商品已发布上架：' + current.name;
        } catch (_) {
          this.notice = '已提交平台审核：' + current.name;
        }
      }
      await this.reloadProducts();
    } catch (err) {
      this.error = (err as Error).message || '商品状态更新失败';
    } finally {
      this.busy = false;
    }
  }

  private async saveStyle(): Promise<void> {
    if (this.busy) return;
    const product = this.selectedStyleProduct();
    if (!product) { this.toast('请先选择商品'); return; }
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      if (product.status === 'DRAFT') {
        await SellerApi.updateStyle(product, this.pStyle, this.pCover);
        this.notice = '样式已保存：' + product.name + ' · ' + this.pStyle + ' / ' + this.pCover;
        this.toast('样式已保存');
      } else if (product.status === 'PUBLISHED' || product.status === 'PENDING_REVIEW') {
        const variantName = this.styleVariantName.trim();
        if (variantName.length === 0) { this.toast('请填写风格款名称'); this.busy = false; return; }
        const priceValue = Number(this.styleVariantPrice);
        if (!Number.isFinite(priceValue) || priceValue <= 0) { this.toast('请填写正确的风格款价格'); this.busy = false; return; }
        await SellerApi.addStyleVariant(product, this.pStyle, this.pCover, variantName, Math.round(priceValue * 100));
        this.notice = '已为 ' + product.name + ' 添加风格款：' + variantName;
        this.toast('风格款已添加');
      } else {
        this.error = '已下架商品暂不支持调整样式';
      }
      await this.reloadProducts();
    } catch (err) {
      this.error = (err as Error).message || '样式保存失败，请重试';
    } finally {
      this.busy = false;
    }
  }

  // ---------- Seckill helpers ----------

  private selectGood(good: SellerSeckillGood): void {
    this.seckillGoodsId = good.id;
    const half = Math.max(1, Math.floor(good.priceCent / 2 / 100));
    this.seckillPrice = half.toString();
  }

  private activityTimeMs(value: string): number {
    if (!value) return 0;
    const parsed = new Date(value).getTime();
    return Number.isNaN(parsed) ? 0 : parsed;
  }

  private activityStatus(activity: SeckillActivity): string {
    if (activity.status === 'ended') return 'ended';
    const start = this.activityTimeMs(activity.startAt);
    const end = this.activityTimeMs(activity.endAt);
    if (end > 0 && this.nowMs >= end) return 'ended';
    if (start > 0 && this.nowMs < start) return 'upcoming';
    return 'ongoing';
  }

  private remainingText(targetMs: number): string {
    const seconds = Math.max(0, Math.floor((targetMs - this.nowMs) / 1000));
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor((seconds % 3600) / 60);
    const secs = seconds % 60;
    return hours.toString().padStart(2, '0') + ':' + minutes.toString().padStart(2, '0') + ':' +
      secs.toString().padStart(2, '0');
  }

  private activityCountdown(activity: SeckillActivity): string {
    const status = this.activityStatus(activity);
    if (status === 'ongoing') return '距结束 ' + this.remainingText(this.activityTimeMs(activity.endAt));
    if (status === 'upcoming') return '距开始 ' + this.remainingText(this.activityTimeMs(activity.startAt));
    return '已结束';
  }

  private promotionCountdown(promotion: SellerSeckillPromotion): string {
    if (promotion.promotionState === 'preparing') return '活动准备中';
    if (promotion.promotionState === 'stopped') return '已停止';
    if (this.nowMs >= promotion.endAtMs) return '已结束';
    if (this.nowMs < promotion.startAtMs) return '距开始 ' + this.remainingText(promotion.startAtMs);
    return '距结束 ' + this.remainingText(promotion.endAtMs);
  }

  private promotionFor(activityId: number): SellerSeckillPromotion | null {
    return this.promotions.find((p: SellerSeckillPromotion) => p.activityId === activityId) || null;
  }

  private preparingPromotions(): SellerSeckillPromotion[] {
    const result: SellerSeckillPromotion[] = [];
    for (let i = 0; i < this.promotions.length; i++) {
      const p = this.promotions[i];
      if (p.promotionState !== 'stopped' && !this.activities.some((a: SeckillActivity) => a.id === p.activityId)) {
        result.push(p);
      }
    }
    return result;
  }

  private liveActivities(): SeckillActivity[] {
    const result: SeckillActivity[] = [];
    for (let i = 0; i < this.activities.length; i++) {
      const status = this.activityStatus(this.activities[i]);
      if (status === 'ongoing' || status === 'upcoming') result.push(this.activities[i]);
    }
    return result;
  }

  private liveActivityCount(): number {
    return this.liveActivities().length;
  }

  private async createSeckill(): Promise<void> {
    if (this.busy) return;
    const good = this.selectedSeckillGood();
    if (!good) { this.toast('请先选择秒杀商品'); return; }
    const priceValue = Number(this.seckillPrice);
    if (!Number.isFinite(priceValue) || priceValue <= 0) { this.toast('请填写正确的秒杀价'); return; }
    const priceCents = Math.round(priceValue * 100);
    if (priceCents > good.priceCent) { this.toast('秒杀价不能高于普通价 ' + formatYuan(good.priceCent)); return; }
    const qty = Number(this.seckillQty);
    if (!Number.isFinite(qty) || qty <= 0 || !Number.isInteger(qty)) { this.toast('秒杀数量须为正整数'); return; }
    const startMs = Date.now();
    const endMs = startMs + this.seckillHours * 3600000;
    const form = new SellerSeckillForm();
    form.goodsId = good.id;
    form.expectedSaleModeVersion = good.saleModeVersion;
    form.seckillPriceCent = priceCents;
    form.quantity = qty;
    form.startAtMs = startMs;
    form.endAtMs = endMs;
    this.busy = true;
    this.error = '';
    this.notice = '';
    try {
      const created = await SellerApi.configureSeckill(form);
      this.notice = '已创建 ' + this.seckillHours.toString() + ' 小时限时秒杀：' + good.name + ' · ' + formatYuan(priceCents);
      this.toast('限时秒杀已设置');
      await this.reloadSeckill();
      setTimeout(() => { this.reloadSeckill(); }, 1600);
      if (created.activityId > 0) {
        this.notice = this.notice + '（活动 #' + created.activityId.toString() + '）';
      }
    } catch (err) {
      this.error = (err as Error).message || '秒杀设置失败，请重试';
    } finally {
      this.busy = false;
    }
  }

  private async stopPromotion(promotion: SellerSeckillPromotion): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    this.error = '';
    try {
      await SellerApi.stopSeckill(promotion.activityId, promotion.promotionVersion);
      this.notice = '秒杀活动 #' + promotion.activityId.toString() + ' 已停止';
      await this.reloadSeckill();
    } catch (err) {
      this.error = (err as Error).message || '秒杀停止失败，请重试';
    } finally {
      this.busy = false;
    }
  }

  private async stopActivity(activity: SeckillActivity): Promise<void> {
    const promotion = this.promotionFor(activity.id);
    if (promotion) await this.stopPromotion(promotion);
    else this.toast('该活动由平台配置，可在「管理后台」处理');
  }

  private openPage(url: string): void {
    router.pushUrl({ url: url }).catch(() => {});
  }

  private confirmLogout(): void {
    this.getUIContext().showAlertDialog({
      title: '退出登录',
      message: '退出后可在登录页重新登录买家或商家账号。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '退出登录', fontColor: SellerColors.primary, action: () => { this.logout(); } }
    });
  }

  private async logout(): Promise<void> {
    try {
      await UserManager.logout();
      clearUserData();
      await AccountModeManager.setMode(AccountModeManager.CUSTOMER);
      AppStorage.setOrCreate('sessionExpiredNotice', false);
      router.clear();
      router.replaceUrl({ url: 'pages/LoginPage' });
    } catch (_) {
      this.toast('退出登录失败，请重试');
    }
  }

  // ---------- Builders ----------

  @Builder
  private header() {
    Row({ space: 10 }) {
      Image($r('app.media.haowu_brand_mark')).width(36).height(36).objectFit(ImageFit.Contain)
        .backgroundColor(T.white).borderRadius(18).padding(2)
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(this.headerTitle).fontSize(this.careMode ? 25 : 21).fontWeight(FontWeight.Bold).fontColor(T.white)
          Text('商家版').fontSize(this.careMode ? 14 : 10).fontWeight(FontWeight.Medium).fontColor(SellerColors.primary)
            .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(T.white).borderRadius(9)
        }
        Text(this.headerSubtitle).fontSize(this.careMode ? 15 : 11).fontColor('#FFE6D6').maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button(this.busy || this.refreshing ? '刷新中' : '刷新', { type: ButtonType.Normal }).height(34)
        .fontSize(this.careMode ? 16 : 12).fontWeight(FontWeight.Medium).fontColor(SellerColors.primary)
        .backgroundColor(T.white).borderRadius(17).padding({ left: 14, right: 14 })
        .onClick(() => { this.loadAll(); })
    }.width('100%').padding({
      left: 16, right: 14, top: this.getUIContext().px2vp(this.topInset) + 8, bottom: 14
    }).alignItems(VerticalAlign.Center)
      .linearGradient({ angle: 180, colors: [['#FFA35C', 0], ['#FF6A00', 0.55], ['#FF4D00', 1]] })
      .borderRadius({ bottomLeft: 22, bottomRight: 22 })
  }

  @Builder
  private banners() {
    if (this.error.length > 0) {
      Text(this.error).fontSize(this.careMode ? 17 : 13).fontColor('#9A3412').width('100%')
        .padding(12).backgroundColor('#FFEDD5').borderRadius(12)
    }
    if (this.notice.length > 0) {
      Text(this.notice).fontSize(this.careMode ? 17 : 13).fontColor(SellerColors.primaryDark).width('100%')
        .padding(12).backgroundColor(SellerColors.soft).borderRadius(12)
    }
  }

  @Builder
  private chip(label: string, selected: boolean, action: () => void) {
    Button(label, { type: ButtonType.Normal }).height(this.careMode ? 44 : 36)
      .fontSize(this.careMode ? 17 : 12).fontWeight(selected ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(selected ? T.white : SellerColors.text)
      .backgroundColor(selected ? SellerColors.primary : SellerColors.soft)
      .borderRadius(10).padding({ left: 9, right: 9 })
      .accessibilityText(label + (selected ? '，已选中' : ''))
      .onClick(action)
  }

  @Builder
  private heroStat(value: string, label: string) {
    Column({ space: 3 }) {
      Text(value).fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text).maxLines(1)
      Text(label).fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.muted).maxLines(1)
    }.layoutWeight(1).alignItems(HorizontalAlign.Center)
  }

  @Builder
  private quickAction(label: string, icon: Resource, tint: string, action: () => void) {
    Column({ space: 5 }) {
      Image(icon).width(this.careMode ? 42 : 38).height(this.careMode ? 42 : 38).objectFit(ImageFit.Contain)
        .padding(this.careMode ? 10 : 9).backgroundColor(tint).borderRadius(19)
      Text(label).fontSize(this.careMode ? 16 : 12).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
        .maxLines(1)
    }.layoutWeight(1).padding({ top: 12, bottom: 12 }).alignItems(HorizontalAlign.Center)
      .accessibilityText(label)
      .onClick(action)
  }

  @Builder
  private recentProductCard(product: SellerProduct) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(this.productImage(product)).width('100%').height(this.careMode ? 150 : 118)
          .objectFit(ImageFit.Cover).borderRadius(12).backgroundColor(T.photo)
        Text(this.statusLabel(product.status)).fontSize(this.careMode ? 14 : 10)
          .fontColor(this.statusColor(product.status)).padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .backgroundColor(this.statusBg(product.status)).borderRadius(8).margin({ top: 6, right: 6 })
      }.width('100%')
      Text(product.name).fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Medium).fontColor(SellerColors.text)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      Row({ space: 5 }) {
        Text(formatYuan(product.priceCents)).fontSize(this.careMode ? 21 : 16).fontWeight(FontWeight.Bold)
          .fontColor(SellerColors.primary)
        Text(product.styleLabel() + ' · ' + product.coverLabel()).fontSize(this.careMode ? 14 : 10)
          .fontColor(SellerColors.muted).layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').alignItems(VerticalAlign.Bottom)
    }.width('48.3%').margin({ bottom: 10 }).padding(8).backgroundColor(T.white).borderRadius(14)
      .border({ width: 0.5, color: SellerColors.border })
      .accessibilityText(product.name + '，' + formatYuan(product.priceCents))
      .onClick(() => {
        this.applyStyleSelection(product);
        this.switchTab('style');
      })
  }

  private shopStatusLabel(status: string): string {
    if (status === 'ACTIVE' || status === 'OPEN') return '营业中';
    if (status === 'SUSPENDED') return '已停业';
    if (status === 'PENDING') return '审核中';
    if (status === 'CLOSED') return '已关闭';
    return '营业中';
  }

  private shopRoleLabel(role: string): string {
    if (role === 'OWNER') return '店主';
    if (role === 'MANAGER') return '店长';
    if (role === 'STAFF' || role === 'OPERATOR') return '店员';
    return '店主';
  }

  private pendingAfterSaleCount(): number {
    return this.overview.pendingAfterSaleDecisionCount + this.overview.refundingAfterSaleCount;
  }

  private statusCount(status: string): number {
    if (status === 'ALL') return this.products.length;
    let count = 0;
    for (let i = 0; i < this.products.length; i++) {
      if (this.products[i].status === status) count += 1;
    }
    return count;
  }

  private pendingProductCount(): number {
    return this.statusCount('DRAFT') + this.statusCount('PENDING_REVIEW');
  }

  private filteredProducts(): SellerProduct[] {
    const query = this.productQuery.trim().toLowerCase();
    const result: SellerProduct[] = [];
    for (let i = 0; i < this.products.length; i++) {
      const product = this.products[i];
      if (this.productFilter !== 'ALL' && product.status !== this.productFilter) continue;
      if (query.length > 0) {
        const text = (product.name + ' ' + product.category + ' ' + product.spec + ' ' +
          product.styleLabel() + ' ' + product.coverLabel()).toLowerCase();
        if (text.indexOf(query) < 0) continue;
      }
      result.push(product);
    }
    return result;
  }

  private statusPercent(status: string): string {
    if (this.products.length === 0) return '0%';
    const percent = Math.round(this.statusCount(status) * 100 / this.products.length);
    return percent.toString() + '%';
  }

  private statusBarColor(status: string): string {
    if (status === 'PUBLISHED') return SellerColors.primary;
    if (status === 'DRAFT') return SellerColors.amber;
    if (status === 'PENDING_REVIEW') return SellerColors.subtle;
    return '#D8D0C8';
  }

  private openPendingProducts(): void {
    this.switchTab('products');
    this.productFilter = this.statusCount('DRAFT') > 0 ? 'DRAFT' : 'PENDING_REVIEW';
  }

  @Builder
  private todoRow(label: string, hint: string, value: string, active: boolean, action: () => void) {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(label).fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Medium).fontColor(SellerColors.text)
        Text(hint).fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.muted).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Text(value).fontSize(this.careMode ? 16 : 13).fontWeight(FontWeight.Bold)
        .fontColor(active ? T.white : SellerColors.muted)
        .padding({ left: 9, right: 9, top: 3, bottom: 3 })
        .backgroundColor(active ? SellerColors.primary : SellerColors.bg).borderRadius(10)
      Text('›').fontSize(20).fontColor(SellerColors.subtle)
    }.width('100%').padding({ top: 10, bottom: 10 }).alignItems(VerticalAlign.Center)
      .accessibilityText(label + ' ' + value + '，' + hint)
      .onClick(action)
  }

  @Builder
  private statusLegend(label: string, status: string) {
    Row({ space: 5 }) {
      Row().width(7).height(7).borderRadius(4).backgroundColor(this.statusBarColor(status))
      Text(label + ' ' + this.statusCount(status).toString()).fontSize(this.careMode ? 15 : 11)
        .fontColor(SellerColors.muted)
    }.margin({ right: 12, bottom: 6 })
  }

  @Builder
  private dashboardTab() {
    Scroll() {
      Column({ space: 14 }) {
        this.banners()
        if (this.shops.length === 0 && !this.loading) {
          Column({ space: 12 }) {
            Text('还没有店铺').fontSize(this.careMode ? 22 : 18).fontWeight(FontWeight.Bold).fontColor(T.text)
            Text('前往商家中心提交入驻申请，审核通过后即可在这里发布商品、设置秒杀和样式。')
              .fontSize(this.careMode ? 17 : 13).fontColor(SellerColors.muted).lineHeight(this.careMode ? 25 : 20)
            Button('前往商家中心', { type: ButtonType.Normal }).width('100%').height(46)
              .fontSize(this.careMode ? 18 : 15).fontColor(T.white).backgroundColor(SellerColors.primary)
              .borderRadius(23).onClick(() => this.openPage('pages/SellerCenterPage'))
          }.width('100%').padding(16).backgroundColor(T.white).borderRadius(18)
            .border({ width: 0.5, color: SellerColors.border })
        } else {
          // 店铺经营总览
          Column({ space: 12 }) {
            Row({ space: 10 }) {
              Image($r('app.media.haowu_brand_mark')).width(46).height(46).objectFit(ImageFit.Contain)
                .padding(4).backgroundColor(T.white).borderRadius(23)
                .border({ width: 1, color: '#FFE3D1' })
              Column({ space: 5 }) {
                Text((this.selectedShop()?.name) || '商家店铺').fontSize(this.careMode ? 24 : 19)
                  .fontWeight(FontWeight.Bold).fontColor(SellerColors.text).maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Row({ space: 8 }) {
                  Text(this.shopStatusLabel((this.selectedShop()?.status) || 'ACTIVE'))
                    .fontSize(this.careMode ? 14 : 10).fontWeight(FontWeight.Medium).fontColor('#00A870')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor('#E8FBF3').borderRadius(8)
                  Text('店铺 ID ' + this.shopId.toString() + ' · ' +
                    this.shopRoleLabel((this.selectedShop()?.role) || 'OWNER'))
                    .fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.muted)
                }.alignItems(VerticalAlign.Center)
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.width('100%').alignItems(VerticalAlign.Center)
            Column({ space: 2 }) {
              Text('已支付销售额').fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.muted).width('100%')
              Row({ space: 6 }) {
                Text(formatYuan(this.overview.paidSalesCents)).fontSize(this.careMode ? 38 : 32)
                  .fontWeight(FontWeight.Bold).fontColor(SellerColors.primary).maxLines(1)
                Text('累计经营').fontSize(this.careMode ? 14 : 10).fontColor(SellerColors.primary)
                  .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(SellerColors.soft).borderRadius(8)
                  .margin({ bottom: 4 })
              }.width('100%').alignItems(VerticalAlign.Bottom)
            }.width('100%').alignItems(HorizontalAlign.Start)
            Row({ space: 0 }) {
              this.heroStat(this.overview.paidOrderCount.toString(), '已支付订单')
              Row().width(0.5).height(26).backgroundColor('#F2DED2')
              this.heroStat(this.overview.pendingShipmentCount.toString(), '待发货')
              Row().width(0.5).height(26).backgroundColor('#F2DED2')
              this.heroStat(this.pendingAfterSaleCount().toString(), '待处理售后')
            }.width('100%').padding({ top: 10 })
          }.width('100%').padding(16).borderRadius(20)
            .linearGradient({ angle: 140, colors: [['#FFF7F1', 0], ['#FFFFFF', 1]] })
            .border({ width: 1, color: '#FFE3D1' })
            .shadow({ color: '#16FF5000', radius: 16, offsetY: 6 })

          // 常用操作：一条工具栏，避免多张重复卡片
          Row({ space: 0 }) {
            this.quickAction('发布商品', $r('app.media.orange_ui_package'), '#FFF1E8', () => {
              this.switchTab('products');
              this.showPublish = true;
            })
            Row().width(0.5).height(32).backgroundColor(SellerColors.border)
            this.quickAction('设置秒杀', $r('app.media.orange_ic_coupon'), '#FFECEF', () => this.switchTab('seckill'))
            Row().width(0.5).height(32).backgroundColor(SellerColors.border)
            this.quickAction('样式工坊', $r('app.media.orange_ic_fashion'), '#EDF4FF', () => this.switchTab('style'))
            Row().width(0.5).height(32).backgroundColor(SellerColors.border)
            this.quickAction('店铺履约', $r('app.media.orange_ui_order'), '#EAFBF3', () => this.openPage('pages/SellerCenterPage'))
          }.width('100%').padding({ top: 4, bottom: 4 }).backgroundColor(T.white).borderRadius(18)
            .border({ width: 0.5, color: SellerColors.border })
            .shadow({ color: '#0AFF5000', radius: 14, offsetY: 4 })

          // 经营中心：待办列表 + 商品状态堆叠条
          Column({ space: 0 }) {
            Row() {
              Text('经营中心').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
              Blank()
              Text(this.overview.pendingShipmentCount + this.pendingAfterSaleCount() + this.pendingProductCount() > 0
                ? '有 ' + (this.overview.pendingShipmentCount + this.pendingAfterSaleCount() + this.pendingProductCount()).toString() + ' 项待处理'
                : '今日已清空')
                .fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.muted)
            }.width('100%').alignItems(VerticalAlign.Center)
            this.todoRow('待发货订单', '前往商家中心处理发货', this.overview.pendingShipmentCount.toString(),
              this.overview.pendingShipmentCount > 0, () => this.openPage('pages/SellerCenterPage'))
            Row().width('100%').height(0.5).backgroundColor(SellerColors.border)
            this.todoRow('待处理售后', '退款与售后申请处理', this.pendingAfterSaleCount().toString(),
              this.pendingAfterSaleCount() > 0, () => this.openPage('pages/SellerCenterPage'))
            Row().width('100%').height(0.5).backgroundColor(SellerColors.border)
            this.todoRow('待上架商品', '草稿与审核中商品', this.pendingProductCount().toString(),
              this.pendingProductCount() > 0, () => this.openPendingProducts())
            Row().width('100%').height(0.5).backgroundColor(SellerColors.border)
              .margin({ top: 4, bottom: 12 })
            Row() {
              Text('商品状态').fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Medium).fontColor(SellerColors.text)
              Blank()
              Text('共 ' + this.products.length.toString() + ' 件').fontSize(this.careMode ? 14 : 11)
                .fontColor(SellerColors.muted)
            }.width('100%').alignItems(VerticalAlign.Center)
            if (this.products.length === 0) {
              Text('发布商品后展示状态分布').fontSize(this.careMode ? 16 : 13).fontColor(SellerColors.muted)
                .width('100%').margin({ top: 8 })
            } else {
              Row() {
                Row().width(this.statusPercent('PUBLISHED')).height(10).backgroundColor(this.statusBarColor('PUBLISHED'))
                Row().width(this.statusPercent('DRAFT')).height(10).backgroundColor(this.statusBarColor('DRAFT'))
                Row().width(this.statusPercent('PENDING_REVIEW')).height(10)
                  .backgroundColor(this.statusBarColor('PENDING_REVIEW'))
                Row().width(this.statusPercent('DELISTED')).height(10).backgroundColor(this.statusBarColor('DELISTED'))
              }.width('100%').height(10).borderRadius(5).clip(true).backgroundColor('#F2F2F2')
                .margin({ top: 10 })
              Flex({ wrap: FlexWrap.Wrap }) {
                this.statusLegend('已发布', 'PUBLISHED')
                this.statusLegend('草稿', 'DRAFT')
                this.statusLegend('审核中', 'PENDING_REVIEW')
                this.statusLegend('已下架', 'DELISTED')
              }.width('100%').margin({ top: 10 })
            }
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18)
            .border({ width: 0.5, color: SellerColors.border })
            .shadow({ color: '#08000000', radius: 10, offsetY: 3 })

          // 最近商品：双列卡片
          Column({ space: 10 }) {
            Row() {
              Text('最近商品').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
              Blank()
              Button('管理全部 ›', { type: ButtonType.Normal }).height(32)
                .fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.primary).backgroundColor(SellerColors.soft)
                .borderRadius(16).padding({ left: 12, right: 12 }).onClick(() => this.switchTab('products'))
            }.width('100%').alignItems(VerticalAlign.Center)
            if (this.products.length === 0) {
              Text('暂无商品，点击「发布商品」开始上架').fontSize(this.careMode ? 16 : 13).fontColor(SellerColors.muted)
                .width('100%')
            } else {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                ForEach(this.products.slice(0, 4), (product: SellerProduct) => {
                  this.recentProductCard(product)
                }, (product: SellerProduct) => product.productId.toString() + product.version.toString())
              }.width('100%')
            }
          }.width('100%').padding({ left: 14, right: 14, top: 14, bottom: 4 }).backgroundColor(T.white)
            .borderRadius(18).border({ width: 0.5, color: SellerColors.border })
            .shadow({ color: '#08000000', radius: 10, offsetY: 3 })

          // 秒杀活动：无活动时收成一条提示入口
          if (this.liveActivities().length === 0) {
            Row({ space: 10 }) {
              Image($r('app.media.orange_ic_coupon')).width(38).height(38).objectFit(ImageFit.Contain)
                .padding(9).backgroundColor(T.white).borderRadius(19)
              Column({ space: 2 }) {
                Text('限时秒杀').fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Bold).fontColor(T.white)
                Text('暂无活动，设置后展示在买家福利页')
                  .fontSize(this.careMode ? 14 : 11).fontColor('#FFE6D6').maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Button('去设置', { type: ButtonType.Normal }).height(30)
                .fontSize(this.careMode ? 15 : 12).fontWeight(FontWeight.Bold).fontColor(SellerColors.primary)
                .backgroundColor(T.white).borderRadius(15).padding({ left: 12, right: 12 })
            }.width('100%').padding(14).borderRadius(18).alignItems(VerticalAlign.Center)
              .linearGradient({ angle: 120, colors: [['#FF8A1F', 0], ['#FF3D00', 1]] })
              .shadow({ color: '#22FF5000', radius: 14, offsetY: 4 })
              .onClick(() => this.switchTab('seckill'))
          } else {
            Column({ space: 0 }) {
              Row() {
                Text('限时秒杀').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
                Blank()
                Button('秒杀管理 ›', { type: ButtonType.Normal }).height(32)
                  .fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.primary).backgroundColor(SellerColors.soft)
                  .borderRadius(16).padding({ left: 12, right: 12 }).onClick(() => this.switchTab('seckill'))
              }.width('100%').alignItems(VerticalAlign.Center)
              ForEach(this.liveActivities().slice(0, 3), (item: SeckillActivity) => {
                Row({ space: 10 }) {
                  Column({ space: 2 }) {
                    Text(item.name).fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Medium)
                      .fontColor(SellerColors.text).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                    Text(formatYuan(item.seckillPriceCent) + ' · ' + this.activityCountdown(item))
                      .fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.primary).width('100%')
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Text('进行中').fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.primary)
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(SellerColors.soft).borderRadius(8)
                }.width('100%').padding({ top: 12, bottom: 12 }).alignItems(VerticalAlign.Center)
                  .border({ width: { bottom: 0.5 }, color: SellerColors.border })
              }, (item: SeckillActivity) => item.id.toString() + this.activityStatus(item))
            }.width('100%').padding({ left: 14, right: 14, top: 14, bottom: 4 }).backgroundColor(T.white)
              .borderRadius(18).border({ width: 0.5, color: SellerColors.border })
              .shadow({ color: '#08000000', radius: 10, offsetY: 3 })
          }
        }
      }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 20 }).alignItems(HorizontalAlign.Start)
    }.width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
  }

  @Builder
  private publishForm() {
    Column({ space: 10 }) {
      Text('发布新商品').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
        .width('100%')
      TextInput({ placeholder: '商品名称', text: this.pName }).height(44).fontSize(this.careMode ? 17 : 14)
        .backgroundColor(SellerColors.bg).borderRadius(10).padding({ left: 12, right: 12 })
        .onChange((value: string) => { this.pName = value; })
      TextInput({ placeholder: '规格副标题（如 奶油白 · 大容量）', text: this.pSpec }).height(44)
        .fontSize(this.careMode ? 17 : 14).backgroundColor(SellerColors.bg).borderRadius(10)
        .padding({ left: 12, right: 12 }).onChange((value: string) => { this.pSpec = value; })
      Row({ space: 8 }) {
        TextInput({ placeholder: '售价（元）', text: this.pPrice }).layoutWeight(1).height(44)
          .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(SellerColors.bg)
          .borderRadius(10).padding({ left: 12, right: 12 }).onChange((value: string) => { this.pPrice = value; })
        TextInput({ placeholder: '初始库存', text: this.pStock }).layoutWeight(1).height(44)
          .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(SellerColors.bg)
          .borderRadius(10).padding({ left: 12, right: 12 }).onChange((value: string) => { this.pStock = value; })
      }.width('100%')
      Text('商品分类').fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.muted).width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(SELLER_CATEGORIES, (item: string) => {
          Row() { this.chip(item, this.pCategory === item, () => { this.pCategory = item; }) }
            .margin({ right: 6, bottom: 6 })
        }, (item: string) => item + (this.pCategory === item ? '-1' : '-0'))
      }.width('100%')
      Text('商品风格').fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.muted).width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(SELLER_STYLES, (item: string) => {
          Row() { this.chip(item, this.pStyle === item, () => { this.pStyle = item; }) }
            .margin({ right: 6, bottom: 6 })
        }, (item: string) => item + (this.pStyle === item ? '-1' : '-0'))
      }.width('100%')
      Text('封面风格').fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.muted).width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(COVER_STYLES, (item: string) => {
          Row() { this.chip(item, this.pCover === item, () => { this.pCover = item; }) }
            .margin({ right: 6, bottom: 6 })
        }, (item: string) => item + (this.pCover === item ? '-1' : '-0'))
      }.width('100%')
      Button(this.busy ? '发布中…' : '发布并上架', { type: ButtonType.Normal }).width('100%').height(46)
        .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.white)
        .backgroundColor(SellerColors.primary).borderRadius(12).enabled(!this.busy)
        .onClick(() => this.publishProduct())
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
      .border({ width: 1, color: SellerColors.primary })
  }

  @Builder
  private productCard(product: SellerProduct) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Image(this.productImage(product)).width(60).height(60).objectFit(ImageFit.Cover)
          .borderRadius(12).backgroundColor(T.photo)
        Column({ space: 4 }) {
          Row({ space: 6 }) {
            Text(product.name).fontSize(this.careMode ? 19 : 15).fontWeight(FontWeight.Bold)
              .fontColor(SellerColors.text).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            Text(this.statusLabel(product.status)).fontSize(this.careMode ? 14 : 11)
              .fontColor(this.statusColor(product.status)).padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor(this.statusBg(product.status)).borderRadius(8)
          }.width('100%')
          Text(product.spec.length > 0 ? product.spec : '默认规格').fontSize(this.careMode ? 15 : 12)
            .fontColor(SellerColors.muted).width('100%').maxLines(1)
          Row({ space: 8 }) {
            Text(formatYuan(product.priceCents)).fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Bold)
              .fontColor(SellerColors.primary)
            Text(product.category + ' · ' + product.styleLabel() + ' / ' + product.coverLabel())
              .fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.muted).layoutWeight(1).maxLines(1)
          }.width('100%').alignItems(VerticalAlign.Center)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Top)
      Row({ space: 8 }) {
        Text(product.variants.length > 1 ? ('可选规格 ' + product.variants.length.toString() + ' 个') : '单规格')
          .fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.muted).layoutWeight(1)
        if (product.status === 'DRAFT' || product.status === 'PENDING_REVIEW') {
          Button(this.busy ? '处理中…' : (product.status === 'DRAFT' ? '提交发布' : '通过审核'), { type: ButtonType.Normal })
            .height(38).fontSize(this.careMode ? 16 : 13).fontColor(T.white).backgroundColor(SellerColors.primary)
            .borderRadius(10).padding({ left: 12, right: 12 }).enabled(!this.busy)
            .onClick(() => this.advanceProduct(product))
        }
        Button('设置样式', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 13)
          .fontColor(SellerColors.primary).backgroundColor(SellerColors.soft).borderRadius(10)
          .padding({ left: 12, right: 12 }).onClick(() => {
            this.applyStyleSelection(product);
            this.switchTab('style');
          })
      }.width('100%').alignItems(VerticalAlign.Center)
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
      .border({ width: 0.5, color: SellerColors.border })
  }

  @Builder
  private productsTab() {
    Scroll() {
      Column({ space: 12 }) {
        this.banners()
        Row({ space: 8 }) {
          Text('共 ' + this.products.length.toString() + ' 件商品').fontSize(this.careMode ? 17 : 13)
            .fontColor(SellerColors.muted).layoutWeight(1)
          Button(this.showPublish ? '收起发布' : '发布新商品', { type: ButtonType.Normal })
            .height(40).fontSize(this.careMode ? 17 : 13).fontColor(T.white)
            .backgroundColor(SellerColors.primary).borderRadius(20).padding({ left: 14, right: 14 })
            .onClick(() => this.beginPublish())
        }.width('100%').alignItems(VerticalAlign.Center)
        if (this.showPublish) {
          this.publishForm()
        }
        Row({ space: 8 }) {
          TextInput({ placeholder: '搜索商品名称 / 分类 / 风格', text: this.productQuery })
            .layoutWeight(1).height(this.careMode ? 50 : 42).fontSize(this.careMode ? 17 : 14)
            .backgroundColor(T.white).borderRadius(14).padding({ left: 14, right: 14 })
            .border({ width: 0.5, color: SellerColors.border })
            .onChange((value: string) => { this.productQuery = value; })
          if (this.productQuery.length > 0 || this.productFilter !== 'ALL') {
            Button('重置', { type: ButtonType.Normal }).height(this.careMode ? 50 : 42)
              .fontSize(this.careMode ? 16 : 13).fontColor(SellerColors.primary).backgroundColor(SellerColors.soft)
              .borderRadius(14).padding({ left: 12, right: 12 }).onClick(() => {
                this.productQuery = '';
                this.productFilter = 'ALL';
              })
          }
        }.width('100%').alignItems(VerticalAlign.Center)
        Scroll() {
          Row({ space: 6 }) {
            ForEach(PRODUCT_FILTERS, (item: ProductFilterOption) => {
              Row() {
                this.chip(item.label + ' ' + this.statusCount(item.value).toString(),
                  this.productFilter === item.value,
                  () => { this.productFilter = item.value; })
              }
            }, (item: ProductFilterOption) => item.value + '-' + this.statusCount(item.value).toString() + '-' +
              (this.productFilter === item.value ? '1' : '0'))
          }.padding({ right: 4 })
        }.width('100%').scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off)
        if (this.loading) {
          Column({ space: 10 }) {
            LoadingProgress().width(34).height(34).color(SellerColors.primary)
            Text('正在加载商品…').fontSize(this.careMode ? 17 : 13).fontColor(SellerColors.muted)
          }.width('100%').padding(30)
        } else if (this.products.length === 0) {
          Column({ space: 10 }) {
            Image($r('app.media.orange_ui_package')).width(56).height(56).opacity(0.6)
            Text('还没有商品').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
            Text('点击「发布新商品」填写名称、价格和风格，即可上架到商城。').fontSize(this.careMode ? 16 : 13)
              .fontColor(SellerColors.muted).textAlign(TextAlign.Center)
          }.width('100%').padding(30).backgroundColor(T.white).borderRadius(16)
        } else if (this.filteredProducts().length === 0) {
          Column({ space: 10 }) {
            Image($r('app.media.orange_ui_package')).width(48).height(48).opacity(0.5)
            Text('没有符合条件的商品').fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold)
              .fontColor(SellerColors.text)
            Text('换个关键词或状态筛选试试').fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.muted)
            Button('查看全部商品', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 13)
              .fontColor(SellerColors.primary).backgroundColor(SellerColors.soft).borderRadius(19)
              .padding({ left: 16, right: 16 }).onClick(() => {
                this.productQuery = '';
                this.productFilter = 'ALL';
              })
          }.width('100%').padding(26).backgroundColor(T.white).borderRadius(16)
        } else {
          ForEach(this.filteredProducts(), (product: SellerProduct) => {
            this.productCard(product)
          }, (product: SellerProduct) => product.productId.toString() + product.version.toString() + product.status)
        }
      }.width('100%').padding({ left: 14, right: 14, top: 8, bottom: 16 })
    }.width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
  }

  @Builder
  private stylePreviewCard() {
    if (this.selectedStyleProduct()) {
      Column({ space: 10 }) {
        Row({ space: 12 }) {
          Image(this.previewImage((this.selectedStyleProduct() as SellerProduct).name, (this.selectedStyleProduct() as SellerProduct).category, this.pCover))
            .width(84).height(84).objectFit(ImageFit.Cover).borderRadius(16).backgroundColor(T.photo)
          Column({ space: 5 }) {
            Text((this.selectedStyleProduct() as SellerProduct).name).fontSize(this.careMode ? 19 : 16)
              .fontWeight(FontWeight.Bold).fontColor(SellerColors.text).maxLines(2).width('100%')
            Text((this.selectedStyleProduct() as SellerProduct).spec.length > 0 ?
              (this.selectedStyleProduct() as SellerProduct).spec : '默认规格')
              .fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.muted).width('100%')
            Row({ space: 6 }) {
              Text(this.pStyle).fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.primary)
                .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(SellerColors.soft).borderRadius(8)
              Text(this.pCover).fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.amber)
                .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(SellerColors.amberSoft).borderRadius(8)
            }
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%').alignItems(VerticalAlign.Top)
        Text('买家看到的封面会随「封面风格」变化，风格标签会展示在商品详情中。')
          .fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.muted).width('100%').lineHeight(this.careMode ? 23 : 17)
      }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
        .border({ width: 1, color: SellerColors.primary })
    }
  }

  @Builder
  private styleTab() {
    Scroll() {
      Column({ space: 12 }) {
        this.banners()
        if (this.products.length === 0) {
          Column({ space: 10 }) {
            Text('先发布一件商品').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
            Text('发布商品后即可在这里调整商品风格、封面主题和风格款规格。').fontSize(this.careMode ? 16 : 13)
              .fontColor(SellerColors.muted).textAlign(TextAlign.Center)
            Button('去发布商品', { type: ButtonType.Normal }).height(42).fontSize(this.careMode ? 17 : 14)
              .fontColor(T.white).backgroundColor(SellerColors.primary).borderRadius(12).padding({ left: 16, right: 16 })
              .onClick(() => { this.switchTab('products'); this.showPublish = true; })
          }.width('100%').padding(24).backgroundColor(T.white).borderRadius(16)
        } else {
          Text('选择商品').fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Bold).fontColor(SellerColors.text).width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.products, (product: SellerProduct) => {
              Row() {
                this.chip(product.name, this.styleProductId === product.productId, () => this.selectStyleProduct(product))
              }.margin({ right: 6, bottom: 6 })
            }, (product: SellerProduct) => product.productId.toString() + this.styleProductId.toString())
          }.width('100%')
          this.stylePreviewCard()
          Column({ space: 10 }) {
            Text('商品风格').fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Bold).fontColor(SellerColors.text).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(SELLER_STYLES, (item: string) => {
                Row() { this.chip(item, this.pStyle === item, () => { this.pStyle = item; }) }
                  .margin({ right: 6, bottom: 6 })
              }, (item: string) => item + (this.pStyle === item ? '-1' : '-0'))
            }.width('100%')
            Text('封面风格').fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Bold).fontColor(SellerColors.text).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(COVER_STYLES, (item: string) => {
                Row() { this.chip(item, this.pCover === item, () => { this.pCover = item; }) }
                  .margin({ right: 6, bottom: 6 })
              }, (item: string) => item + (this.pCover === item ? '-1' : '-0'))
            }.width('100%')
            if (this.selectedStyleProduct() && (this.selectedStyleProduct() as SellerProduct).status === 'DRAFT') {
              Text('该商品为草稿，保存后会更新商品属性和封面风格。').fontSize(this.careMode ? 15 : 12)
                .fontColor(SellerColors.muted).width('100%')
              Button(this.busy ? '保存中…' : '保存样式', { type: ButtonType.Normal }).width('100%').height(46)
                .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.white)
                .backgroundColor(SellerColors.primary).borderRadius(12).enabled(!this.busy)
                .onClick(() => this.saveStyle())
            } else if (this.selectedStyleProduct()) {
              Text('已发布商品保持原审核信息不变，可新增一个风格款规格。').fontSize(this.careMode ? 15 : 12)
                .fontColor(SellerColors.muted).width('100%')
              TextInput({ placeholder: '风格款名称（如 轻奢款）', text: this.styleVariantName }).height(44)
                .fontSize(this.careMode ? 17 : 14).backgroundColor(SellerColors.bg).borderRadius(10)
                .padding({ left: 12, right: 12 }).onChange((value: string) => { this.styleVariantName = value; })
              TextInput({ placeholder: '风格款价格（元）', text: this.styleVariantPrice }).height(44)
                .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(SellerColors.bg)
                .borderRadius(10).padding({ left: 12, right: 12 })
                .onChange((value: string) => { this.styleVariantPrice = value; })
              Button(this.busy ? '添加中…' : '添加风格款', { type: ButtonType.Normal }).width('100%').height(46)
                .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.white)
                .backgroundColor(SellerColors.primary).borderRadius(12).enabled(!this.busy)
                .onClick(() => this.saveStyle())
            }
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
            .border({ width: 0.5, color: SellerColors.border })
        }
      }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 16 })
    }.width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
  }

  @Builder
  private seckillGoodCard(good: SellerSeckillGood) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 3 }) {
        Text(good.name).fontSize(this.careMode ? 16 : 13).fontWeight(this.seckillGoodsId === good.id ?
          FontWeight.Bold : FontWeight.Normal).fontColor(this.seckillGoodsId === good.id ? T.white : SellerColors.text)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Text(formatYuan(good.priceCent) + ' · 库存 ' + good.stock.toString())
          .fontSize(this.careMode ? 14 : 11).fontColor(this.seckillGoodsId === good.id ? '#FFE3D4' : SellerColors.muted)
          .width('100%')
      }.width(138).padding(10).alignItems(HorizontalAlign.Start)
    }.padding(0).height(this.careMode ? 68 : 58).backgroundColor(this.seckillGoodsId === good.id ?
      SellerColors.primary : SellerColors.soft).borderRadius(12).margin({ right: 8 })
      .onClick(() => this.selectGood(good))
  }

  @Builder
  private seckillFormCard() {
    Column({ space: 10 }) {
      Row() {
        Text('设置限时秒杀').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
        Blank()
        Text('默认 1 小时').fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.primary)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(SellerColors.soft).borderRadius(8)
      }.width('100%').alignItems(VerticalAlign.Center)
      Text('选择商城商品').fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.muted).width('100%')
      if (this.catalog.length === 0) {
        Text('暂无可配置的商城商品').fontSize(this.careMode ? 16 : 13).fontColor(SellerColors.muted).width('100%')
      } else {
        Scroll() {
          Row() {
            ForEach(this.catalog, (good: SellerSeckillGood) => {
              this.seckillGoodCard(good)
            }, (good: SellerSeckillGood) => good.id.toString() + good.saleModeVersion.toString() + (this.seckillGoodsId === good.id ? '-1' : '-0'))
          }
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%').height(this.careMode ? 68 : 58)
      }
      if (this.selectedSeckillGood()) {
        Text('已选：' + (this.selectedSeckillGood() as SellerSeckillGood).name + ' · 普通价 ' +
          formatYuan((this.selectedSeckillGood() as SellerSeckillGood).priceCent))
          .fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.text).width('100%')
      }
      Row({ space: 8 }) {
        TextInput({ placeholder: '秒杀价（元）', text: this.seckillPrice }).layoutWeight(1).height(44)
          .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(SellerColors.bg)
          .borderRadius(10).padding({ left: 12, right: 12 })
          .onChange((value: string) => { this.seckillPrice = value; })
        TextInput({ placeholder: '秒杀数量', text: this.seckillQty }).layoutWeight(1).height(44)
          .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(SellerColors.bg)
          .borderRadius(10).padding({ left: 12, right: 12 })
          .onChange((value: string) => { this.seckillQty = value; })
      }.width('100%')
      Row({ space: 8 }) {
        Text('时长').fontSize(this.careMode ? 16 : 13).fontColor(SellerColors.muted)
        ForEach([1, 2, 3], (hours: number) => {
          this.chip(hours.toString() + ' 小时', this.seckillHours === hours, () => { this.seckillHours = hours; })
        }, (hours: number) => hours.toString() + (this.seckillHours === hours ? '-1' : '-0'))
      }.width('100%').alignItems(VerticalAlign.Center)
      Button(this.busy ? '设置中…' : '发布限时秒杀', { type: ButtonType.Normal }).width('100%').height(46)
        .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.white)
        .backgroundColor(SellerColors.primary).borderRadius(12).enabled(!this.busy)
        .onClick(() => this.createSeckill())
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
      .border({ width: 1, color: SellerColors.primary })
  }

  @Builder
  private activityCard(item: SeckillActivity) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Column({ space: 3 }) {
          Text(item.name).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          Row({ space: 6 }) {
            Text(formatYuan(item.seckillPriceCent)).fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold)
              .fontColor(SellerColors.primary)
            Text(formatYuan(item.originalPriceCent)).fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.subtle)
              .decoration({ type: TextDecorationType.LineThrough, color: SellerColors.subtle })
            Text('剩 ' + item.remain.toString()).fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.muted)
          }.alignItems(VerticalAlign.Bottom)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Column({ space: 3 }) {
          Text(this.activityStatus(item) === 'ongoing' ? '进行中' :
            (this.activityStatus(item) === 'upcoming' ? '即将开始' : '已结束'))
            .fontSize(this.careMode ? 14 : 11).fontColor(this.activityStatus(item) === 'ongoing' ?
              SellerColors.primary : SellerColors.muted)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.activityStatus(item) === 'ongoing' ? SellerColors.soft : SellerColors.bg).borderRadius(8)
        }.alignItems(HorizontalAlign.End)
      }.width('100%')
      Row({ space: 8 }) {
        Text(this.activityCountdown(item)).fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Bold)
          .fontColor(this.activityStatus(item) === 'ended' ? SellerColors.subtle : SellerColors.amber).layoutWeight(1)
        if (this.activityStatus(item) !== 'ended' && this.promotionFor(item.id)) {
          Button('停止', { type: ButtonType.Normal }).height(36).fontSize(this.careMode ? 15 : 12)
            .fontColor(SellerColors.primary).backgroundColor(SellerColors.soft).borderRadius(10)
            .padding({ left: 12, right: 12 }).enabled(!this.busy).onClick(() => this.stopActivity(item))
        }
      }.width('100%').alignItems(VerticalAlign.Center)
    }.width('100%').padding(12).backgroundColor(T.white).borderRadius(14)
      .border({ width: 0.5, color: this.activityStatus(item) === 'ongoing' ? SellerColors.primary : SellerColors.border })
  }

  @Builder
  private preparingCard(promotion: SellerSeckillPromotion) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text('活动 #' + promotion.activityId.toString() + ' · 商品 ' + promotion.goodsId.toString())
          .fontSize(this.careMode ? 17 : 13).fontWeight(FontWeight.Medium).fontColor(SellerColors.text).width('100%')
        Text(formatYuan(promotion.seckillPriceCent) + ' · 数量 ' + promotion.quantity.toString() + ' · ' +
          this.promotionCountdown(promotion)).fontSize(this.careMode ? 15 : 11).fontColor(SellerColors.muted).width('100%')
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (promotion.promotionState === 'preparing') {
        Button('停止', { type: ButtonType.Normal }).height(34).fontSize(this.careMode ? 15 : 12)
          .fontColor(SellerColors.primary).backgroundColor(SellerColors.soft).borderRadius(10)
          .padding({ left: 10, right: 10 }).enabled(!this.busy).onClick(() => this.stopPromotion(promotion))
      }
    }.width('100%').padding(12).backgroundColor(SellerColors.soft).borderRadius(12)
  }

  @Builder
  private seckillTab() {
    Scroll() {
      Column({ space: 12 }) {
        this.banners()
        this.seckillFormCard()
        Column({ space: 10 }) {
          Row() {
            Text('商城秒杀活动').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(SellerColors.text)
            Blank()
            Text('实时倒计时').fontSize(this.careMode ? 14 : 11).fontColor(SellerColors.primary)
          }.width('100%').alignItems(VerticalAlign.Center)
          ForEach(this.preparingPromotions(), (promotion: SellerSeckillPromotion) => {
            this.preparingCard(promotion)
          }, (promotion: SellerSeckillPromotion) => promotion.activityId.toString() + promotion.promotionState)
          if (this.liveActivities().length === 0) {
            Text('暂无进行中的秒杀活动，设置后会自动出现在买家秒杀页。').fontSize(this.careMode ? 16 : 13)
              .fontColor(SellerColors.muted).width('100%')
          } else {
            ForEach(this.liveActivities(), (item: SeckillActivity) => {
              this.activityCard(item)
            }, (item: SeckillActivity) => item.id.toString() + this.activityStatus(item) + item.remain.toString())
          }
        }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
          .border({ width: 0.5, color: SellerColors.border })
      }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 16 })
    }.width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
  }

  @Builder
  private accountRow(label: string, hint: string, action: () => void) {
    Row({ space: 10 }) {
      Column({ space: 3 }) {
        Text(label).fontSize(this.careMode ? 19 : 15).fontWeight(FontWeight.Medium).fontColor(SellerColors.text)
        Text(hint).fontSize(this.careMode ? 15 : 12).fontColor(SellerColors.muted).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Text('›').fontSize(24).fontColor(SellerColors.subtle)
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
      .border({ width: 0.5, color: SellerColors.border })
      .alignItems(VerticalAlign.Center)
      .accessibilityText(label + '，' + hint)
      .onClick(action)
  }

  @Builder
  private accountTab() {
    Scroll() {
      Column({ space: 12 }) {
        this.banners()
        Column({ space: 12 }) {
          Row({ space: 12 }) {
            Image($r('app.media.haowu_brand_mark')).width(58).height(58).objectFit(ImageFit.Contain)
              .backgroundColor(T.white).borderRadius(29).padding(4)
              .border({ width: 0.5, color: SellerColors.border })
            Column({ space: 4 }) {
              Text(this.displayName.length > 0 ? this.displayName : '商家账号').fontSize(this.careMode ? 22 : 18)
                .fontWeight(FontWeight.Bold).fontColor(T.text).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text('商家模式 · ' + ((this.selectedShop()?.name) || '未开店')).fontSize(this.careMode ? 16 : 12)
                .fontColor(SellerColors.muted).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').alignItems(VerticalAlign.Center)
          Text('当前登录商家账号，可发布商品、设置秒杀和样式；退出后可换用买家账号登录商城。')
            .fontSize(this.careMode ? 16 : 12).fontColor(SellerColors.muted).width('100%').lineHeight(this.careMode ? 24 : 19)
          Button('退出登录', { type: ButtonType.Normal }).width('100%').height(46)
            .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(SellerColors.primary)
            .backgroundColor(T.white).borderRadius(23).shadow({ color: '#12000000', radius: 8, offsetY: 2 })
            .onClick(() => this.confirmLogout())
        }.width('100%').padding(16).borderRadius(20)
          .linearGradient({ angle: 140, colors: [['#FFF7F1', 0], ['#FFFFFF', 1]] })
          .border({ width: 1, color: '#FFE3D1' })
          .shadow({ color: '#16FF5000', radius: 16, offsetY: 6 })

        this.accountRow('店铺履约中心', '订单发货 · 库存入库 · 售后处理 · 评价回复', () => this.openPage('pages/SellerCenterPage'))
        this.accountRow('账号与安全', '个人资料 · 地址', () => this.openPage('pages/AccountSettingsPage'))
        this.accountRow('体验设置', '长辈模式 · 开屏与欢迎页', () => this.openPage('pages/ExperienceSettingsPage'))
      }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 16 })
    }.width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
  }

  @Builder
  private navItem(key: string, label: string, icon: Resource) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 2 }) {
        Image(icon).width(this.careMode ? 26 : 22).height(this.careMode ? 26 : 22).objectFit(ImageFit.Contain)
          .opacity(this.tab === key ? 1 : 0.55)
        Text(label).fontSize(this.careMode ? 17 : 11).lineHeight(this.careMode ? 22 : 15)
          .fontWeight(this.tab === key ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.tab === key ? SellerColors.primary : SellerColors.muted).maxLines(1)
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor(this.tab === key ? SellerColors.soft : Color.Transparent).borderRadius(12)
    }.layoutWeight(1).height(this.careMode ? 62 : 50).padding(0).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + (this.tab === key ? '，已选中' : ''))
      .onClick(() => this.switchTab(key))
  }

  private tabTitle(): string {
    if (this.tab === 'products') return '商品管理';
    if (this.tab === 'style') return '样式工坊';
    if (this.tab === 'seckill') return '秒杀管理';
    if (this.tab === 'account') return '我的';
    return '商家工作台';
  }

  private tabSubtitle(): string {
    if (this.tab === 'products') return '发布商品 · 审核上架 · 风格配置';
    if (this.tab === 'style') return '商品风格 · 封面主题 · 风格款';
    if (this.tab === 'seckill') return '限时 1 小时秒杀 · 实时倒计时';
    if (this.tab === 'account') return '店铺 · 模式 · 账号设置';
    return (this.selectedShop()?.name) || '经营概览与快捷入口';
  }

  build() {
    Column() {
      this.header()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(SellerColors.primary)
          Text('正在加载商家工作台…').fontSize(this.careMode ? 18 : 14).fontColor(SellerColors.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.tab === 'products') {
        this.productsTab()
      } else if (this.tab === 'style') {
        this.styleTab()
      } else if (this.tab === 'seckill') {
        this.seckillTab()
      } else if (this.tab === 'account') {
        this.accountTab()
      } else {
        this.dashboardTab()
      }
      Row({ space: 2 }) {
        this.navItem('dashboard', '工作台', $r('app.media.orange_ic_home'))
        this.navItem('products', '商品', $r('app.media.orange_ui_package'))
        this.navItem('style', '样式', $r('app.media.orange_ic_fashion'))
        this.navItem('seckill', '秒杀', $r('app.media.orange_ic_coupon'))
        this.navItem('account', '我的', $r('app.media.orange_ui_account'))
      }.width('100%').padding({ left: 8, right: 8, top: 4, bottom: this.getUIContext().px2vp(this.bottomInset) + 4 })
        .backgroundColor(T.white).border({ width: { top: 0.5 }, color: SellerColors.border })
    }.width('100%').height('100%').backgroundColor(SellerColors.bg)
  }
}
