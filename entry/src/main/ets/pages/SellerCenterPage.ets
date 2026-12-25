import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import {
  MerchantApi,
  MerchantShop,
  MerchantApplication,
  ShopOverview,
  ShopOrder,
  ShopOrderLine,
  StockRow,
  InventoryMovement,
  AfterSaleEntry,
  ReviewItem
} from '../common/network/MarketApi';
import { formatYuan } from '../common/utils/CatalogManager';

@Entry
@Component
struct SellerCenterPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State loading: boolean = true;
  @State error: string = '';
  @State notice: string = '';
  @State shops: MerchantShop[] = [];
  @State selectedShopId: number = 0;
  @State application: MerchantApplication | null = null;
  @State tab: string = 'overview';
  @State tabLoading: boolean = false;
  @State overview: ShopOverview = new ShopOverview();
  @State orders: ShopOrder[] = [];
  @State stock: StockRow[] = [];
  @State movements: InventoryMovement[] = [];
  @State afterSales: AfterSaleEntry[] = [];
  @State reviews: ReviewItem[] = [];
  @State shipRefs: Record<string, string> = {};
  @State replyRefs: Record<string, string> = {};
  @State selectedSkuId: number = 0;
  @State stockQty: string = '10';
  @State stockReason: string = '商家补货';
  @State busyKey: string = '';
  @State applyName: string = '';
  @State applyPhone: string = '';
  @State applying: boolean = false;
  private request: number = 0;

  aboutToAppear(): void { this.loadShops(); }
  onPageShow(): void { this.loadShops(); }
  aboutToDisappear(): void { this.request += 1; }

  private selectedShop(): MerchantShop | null {
    return this.shops.find((shop: MerchantShop) => shop.shopId === this.selectedShopId) || null;
  }

  private async loadShops(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const list = await MerchantApi.myShops();
      if (request !== this.request) return;
      this.shops = list;
      if (list.length > 0) {
        if (!list.some((shop: MerchantShop) => shop.shopId === this.selectedShopId)) {
          this.selectedShopId = list[0].shopId;
        }
        this.application = null;
        await this.loadTab(this.tab);
      } else {
        this.selectedShopId = 0;
        this.application = await MerchantApi.myApplication();
      }
    } catch (err) {
      if (request === this.request) this.error = (err as Error).message || '商家信息暂未加载，请重试';
    } finally {
      if (request === this.request) this.loading = false;
    }
  }

  private async loadTab(tab: string): Promise<void> {
    if (this.selectedShopId <= 0) return;
    this.tabLoading = true;
    this.error = '';
    const shopId = this.selectedShopId;
    try {
      if (tab === 'overview') {
        this.overview = await MerchantApi.overview(shopId);
      } else if (tab === 'orders') {
        this.orders = await MerchantApi.orders(shopId);
      } else if (tab === 'inventory') {
        this.stock = await MerchantApi.inventory(shopId);
        if (this.selectedSkuId > 0 && !this.stock.some((row: StockRow) => row.skuId === this.selectedSkuId)) {
          this.selectedSkuId = 0;
          this.movements = [];
        }
      } else if (tab === 'after-sales') {
        this.afterSales = await MerchantApi.afterSales(shopId);
      } else if (tab === 'reviews') {
        this.reviews = await MerchantApi.reviewQueue(shopId);
      }
    } catch (err) {
      this.error = (err as Error).message || '数据暂未加载，请重试';
    } finally {
      this.tabLoading = false;
    }
  }

  private switchTab(tab: string): void {
    this.tab = tab;
    this.notice = '';
    this.loadTab(tab);
  }

  private selectShop(shopId: number): void {
    if (this.selectedShopId === shopId) return;
    this.selectedShopId = shopId;
    this.notice = '';
    this.selectedSkuId = 0;
    this.movements = [];
    this.loadTab(this.tab);
  }

  private statusLabel(status: string): string {
    if (status === 'PAID') return '已支付';
    if (status === 'CREATED') return '待支付';
    if (status === 'CANCELLED') return '已取消';
    if (status === 'CLOSED') return '已关闭';
    if (status === 'PENDING') return '待审核';
    if (status === 'APPROVED') return '已通过';
    if (status === 'REQUESTED') return '待处理';
    if (status === 'REFUNDING') return '退款处理中';
    if (status === 'REFUNDED') return '已退款';
    if (status === 'SUCCEEDED') return '退款完成';
    if (status === 'REJECTED' || status === 'REJECTED_AFTER_SALE') return '已拒绝';
    if (status === 'READY') return '待发货';
    if (status === 'FAILED') return '发货失败';
    if (status === 'RESULT_UNKNOWN') return '结果待确认';
    if (status === 'SHIPPED') return '已发货';
    if (status === 'DELIVERED') return '已签收';
    if (status === 'EXECUTING') return '履约中';
    if (status === 'PENDING_REVIEW') return '待审核';
    if (status === 'PUBLISHED') return '已发布';
    if (status === 'HIDDEN') return '已隐藏';
    if (status === 'ACTIVE') return '正常';
    if (status === 'SELLING' || status === 'ON_SALE') return '在售';
    return status || '—';
  }

  private dateLabel(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return value;
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return month + '-' + day + ' ' + hour + ':' + minute;
  }

  private async submitApplication(): Promise<void> {
    const name = this.applyName.trim();
    const phone = this.applyPhone.trim();
    if (name.length === 0 || phone.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写店铺名称和联系电话' });
      return;
    }
    this.applying = true;
    try {
      await MerchantApi.apply(name, phone);
      this.getUIContext().getPromptAction().showToast({ message: '入驻申请已提交' });
      this.loadShops();
    } catch (err) {
      this.error = (err as Error).message || '申请提交失败，请重试';
    } finally {
      this.applying = false;
    }
  }

  private async ship(order: ShopOrder, line: ShopOrderLine): Promise<void> {
    const key = 'ship-' + line.lineId.toString();
    if (this.busyKey.length > 0) return;
    const tracking = (this.shipRefs[line.lineId.toString()] || '').trim();
    if (tracking.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写物流单号' });
      return;
    }
    this.busyKey = key;
    try {
      await MerchantApi.ship(order.shopId || this.selectedShopId, order.orderId, line.lineId, tracking, line.version);
      this.notice = '订单 #' + order.orderId.toString() + ' 已发货';
      this.loadTab('orders');
    } catch (err) {
      this.error = (err as Error).message || '发货失败，请重试';
    } finally {
      this.busyKey = '';
    }
  }

  private async selectSku(row: StockRow): Promise<void> {
    this.selectedSkuId = row.skuId;
    this.movements = [];
    try {
      this.movements = await MerchantApi.movements(this.selectedShopId, row.skuId, 20);
    } catch (err) {
      this.error = (err as Error).message || '库存流水暂未加载';
    }
  }

  private async doStockIn(): Promise<void> {
    if (this.selectedSkuId <= 0 || this.busyKey.length > 0) return;
    const qty = Number(this.stockQty);
    if (!Number.isInteger(qty) || qty <= 0) {
      this.getUIContext().getPromptAction().showToast({ message: '入库数量须为正整数' });
      return;
    }
    this.busyKey = 'stock-in';
    try {
      await MerchantApi.stockIn(this.selectedShopId, this.selectedSkuId, qty,
        this.stockReason.trim() || '商家补货');
      this.notice = 'SKU #' + this.selectedSkuId.toString() + ' 已入库 ' + qty.toString() + ' 件';
      await this.loadTab('inventory');
      const selected = this.selectedSkuId;
      const row = this.stock.find((item: StockRow) => item.skuId === selected);
      if (row) await this.selectSku(row);
    } catch (err) {
      this.error = (err as Error).message || '入库失败，请重试';
    } finally {
      this.busyKey = '';
    }
  }

  private async decide(item: AfterSaleEntry, decision: string): Promise<void> {
    if (this.busyKey.length > 0) return;
    this.busyKey = 'after-sale-' + item.requestId.toString();
    try {
      await MerchantApi.decideAfterSale(item.requestId, decision, item.version, this.selectedShopId);
      this.notice = '售后 #' + item.requestId.toString() + ' 已' + (decision === 'APPROVE' ? '同意' : '拒绝');
      this.loadTab('after-sales');
    } catch (err) {
      this.error = (err as Error).message || '售后处理失败，请重试';
    } finally {
      this.busyKey = '';
    }
  }

  private async reply(review: ReviewItem): Promise<void> {
    if (this.busyKey.length > 0) return;
    const text = (this.replyRefs[review.reviewId.toString()] || '').trim();
    if (text.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写回复内容' });
      return;
    }
    this.busyKey = 'reply-' + review.reviewId.toString();
    try {
      await MerchantApi.replyReview(review.reviewId, text, review.version);
      this.notice = '评价 #' + review.reviewId.toString() + ' 已回复';
      this.loadTab('reviews');
    } catch (err) {
      this.error = (err as Error).message || '回复保存失败，请重试';
    } finally {
      this.busyKey = '';
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('商家中心').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('店铺经营 · 订单履约 · 库存售后').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (this.shops.length > 0) {
        Button('刷新', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
          .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).padding({ left: 12, right: 12 })
          .onClick(() => this.loadTab(this.tab))
      }
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private onboarding() {
    Column({ space: 14 }) {
      Column({ space: 8 }) {
        Text('开启你的店铺').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(Color.White)
        Text('提交入驻申请，审核通过后即可管理商品、库存、订单与售后').fontSize(this.careMode ? 17 : 13)
          .fontColor('#FFE8DB')
      }.width('100%').padding(18).borderRadius(20).alignItems(HorizontalAlign.Start)
        .linearGradient({ angle: 135, colors: [['#CF461C', 0], ['#E8732D', 1]] })
      if (this.application !== null) {
        Column({ space: 10 }) {
          Row() {
            Text(this.application.shopName).fontSize(this.careMode ? 21 : 18).fontWeight(FontWeight.Bold).fontColor(T.text)
              .layoutWeight(1)
            Text(this.statusLabel(this.application.status)).fontSize(this.careMode ? 16 : 12).fontColor(T.accent)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor(T.accentSoft).borderRadius(10)
          }.width('100%')
          Text('联系电话：' + this.application.contactPhone).fontSize(this.careMode ? 17 : 14).fontColor(T.muted).width('100%')
          Text('申请编号 #' + this.application.applicationId.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.subtle).width('100%')
          if (this.application.status === 'PENDING') {
            Text('申请审核中，通过后重新进入商家中心即可开店').fontSize(this.careMode ? 16 : 13).fontColor(T.heroText)
              .padding(12).backgroundColor(T.hero).borderRadius(12).width('100%')
          } else if (this.application.status === 'REJECTED') {
            Text('本次申请未通过，可修改信息后重新提交').fontSize(this.careMode ? 16 : 13).fontColor(T.heroText)
              .padding(12).backgroundColor(T.hero).borderRadius(12).width('100%')
          }
        }.width('100%').padding(16).backgroundColor(T.white).borderRadius(18)
          .border({ width: 0.5, color: T.border })
      }
      if (this.application === null || this.application.status === 'REJECTED') {
        Column({ space: 12 }) {
          Text(this.application === null ? '填写入驻信息' : '重新提交申请').fontSize(this.careMode ? 20 : 16)
            .fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
          TextInput({ placeholder: '店铺名称', text: this.applyName }).height(48).fontSize(this.careMode ? 18 : 15)
            .backgroundColor(T.background).borderRadius(12).padding({ left: 14, right: 14 })
            .onChange((value: string) => { this.applyName = value; })
          TextInput({ placeholder: '联系电话', text: this.applyPhone }).height(48).fontSize(this.careMode ? 18 : 15)
            .type(InputType.PhoneNumber).backgroundColor(T.background).borderRadius(12).padding({ left: 14, right: 14 })
            .onChange((value: string) => { this.applyPhone = value; })
          Button(this.applying ? '提交中…' : '提交入驻申请', { type: ButtonType.Normal }).width('100%').height(48)
            .fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Medium).fontColor(T.white).backgroundColor(T.accent)
            .borderRadius(14).enabled(!this.applying).onClick(() => this.submitApplication())
        }.width('100%').padding(16).backgroundColor(T.white).borderRadius(18)
      }
    }.width('100%')
  }

  @Builder
  private shopSwitcher() {
    if (this.shops.length > 1) {
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.shops, (shop: MerchantShop) => {
            Button(shop.name, { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 17 : 13)
              .fontColor(this.selectedShopId === shop.shopId ? T.white : T.text)
              .backgroundColor(this.selectedShopId === shop.shopId ? T.accent : T.white)
              .borderRadius(12).padding({ left: 14, right: 14 })
              .onClick(() => this.selectShop(shop.shopId))
          }, (shop: MerchantShop) => shop.shopId.toString())
        }.padding({ left: 16, right: 16 })
      }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
    } else if (this.selectedShopId > 0) {
      Row({ space: 8 }) {
        Text('当前店铺').fontSize(this.careMode ? 16 : 12).fontColor(T.muted)
        Text((this.selectedShop()?.name) || '').fontSize(this.careMode ? 19 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
        Text((this.selectedShop()?.role) || '').fontSize(this.careMode ? 15 : 11).fontColor(T.accent)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
      }.width('100%').padding({ left: 16, right: 16 }).alignItems(VerticalAlign.Center)
    }
  }

  @Builder
  private tabButton(label: string, value: string) {
    Button(label, { type: ButtonType.Normal }).height(this.careMode ? 48 : 38).fontSize(this.careMode ? 18 : 13)
      .padding({ left: 13, right: 13 })
      .fontColor(this.tab === value ? T.accent : T.muted)
      .backgroundColor(this.tab === value ? T.accentSoft : T.white).borderRadius(12)
      .onClick(() => this.switchTab(value))
  }

  @Builder
  private tabs() {
    Scroll() {
      Row({ space: 8 }) {
        this.tabButton('概览', 'overview')
        this.tabButton('订单发货', 'orders')
        this.tabButton('库存入库', 'inventory')
        this.tabButton('售后处理', 'after-sales')
        this.tabButton('店铺评价', 'reviews')
      }.padding({ left: 16, right: 16 })
    }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
  }

  @Builder
  private metricCard(value: string, label: string) {
    Column({ space: 6 }) {
      Text(value).fontSize(this.careMode ? 27 : 22).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
      Text(label).fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%').maxLines(1)
    }.layoutWeight(1).padding(14).backgroundColor(T.white).borderRadius(16)
      .border({ width: 0.5, color: T.border }).alignItems(HorizontalAlign.Start)
  }

  @Builder
  private overviewView() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        this.metricCard(this.overview.paidOrderCount.toString(), '已支付订单')
        this.metricCard(formatYuan(this.overview.paidSalesCents), '已支付销售额')
      }.width('100%')
      Row({ space: 10 }) {
        this.metricCard(this.overview.pendingShipmentCount.toString(), '待发货任务')
        this.metricCard(this.overview.pendingAfterSaleDecisionCount.toString(), '待处理售后')
      }.width('100%')
      Row({ space: 10 }) {
        this.metricCard(this.overview.refundingAfterSaleCount.toString(), '退款处理中')
        Column().layoutWeight(1)
      }.width('100%')
      Column({ space: 6 }) {
        Text('经营小提示').fontSize(this.careMode ? 19 : 15).fontWeight(FontWeight.Bold).fontColor(T.heroText)
        Text('待发货订单请到「订单发货」填写物流单号；售后申请在「售后处理」中同意或拒绝。')
          .fontSize(this.careMode ? 16 : 13).fontColor(T.heroText).lineHeight(this.careMode ? 24 : 20)
      }.width('100%').padding(14).backgroundColor(T.hero).borderRadius(16)
    }.width('100%')
  }

  @Builder
  private orderCard(order: ShopOrder) {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 2 }) {
          Text('订单 #' + order.orderId.toString()).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text(this.dateLabel(order.createdAt)).fontSize(this.careMode ? 15 : 12).fontColor(T.muted)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text(this.statusLabel(order.status)).fontSize(this.careMode ? 16 : 12).fontColor(T.accent)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor(T.accentSoft).borderRadius(10)
      }.width('100%')
      ForEach(order.lines, (line: ShopOrderLine) => {
        Column({ space: 8 }) {
          Row({ space: 8 }) {
            Column({ space: 3 }) {
              Text(line.productName).fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Medium).fontColor(T.text)
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
              Text('数量 ' + line.quantity.toString() + ' · 分摊 ' + formatYuan(line.allocatedCents))
                .fontSize(this.careMode ? 15 : 12).fontColor(T.muted).width('100%')
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Text(this.statusLabel(line.fulfilmentState)).fontSize(this.careMode ? 15 : 11).fontColor(T.text)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor(T.background).borderRadius(8)
          }.width('100%')
          if (this.canShip(line)) {
            Row({ space: 8 }) {
              TextInput({ placeholder: '填写物流单号', text: this.shipRefs[line.lineId.toString()] || '' })
                .layoutWeight(1).height(42).fontSize(this.careMode ? 17 : 14).backgroundColor(T.background)
                .borderRadius(10).padding({ left: 12, right: 12 })
                .onChange((value: string) => {
                  const next: Record<string, string> = {};
                  const keys = Object.keys(this.shipRefs);
                  for (let i = 0; i < keys.length; i++) next[keys[i]] = this.shipRefs[keys[i]];
                  next[line.lineId.toString()] = value;
                  this.shipRefs = next;
                })
              Button(this.busyKey === 'ship-' + line.lineId.toString() ? '发货中…' : '发货', { type: ButtonType.Normal })
                .height(42).fontSize(this.careMode ? 17 : 14).fontColor(T.white).backgroundColor(T.accent)
                .borderRadius(10).padding({ left: 16, right: 16 }).enabled(this.busyKey.length === 0)
                .onClick(() => this.ship(order, line))
            }.width('100%')
          }
        }.width('100%').padding(12).backgroundColor(T.background).borderRadius(12)
      }, (line: ShopOrderLine) => line.lineId.toString() + line.version.toString() + line.fulfilmentState)
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18).border({ width: 0.5, color: T.border })
  }

  private canShip(line: ShopOrderLine): boolean {
    return line.fulfilmentState === 'READY' || line.fulfilmentState === 'FAILED' || line.fulfilmentState === 'RESULT_UNKNOWN';
  }

  @Builder
  private ordersView() {
    if (this.orders.length === 0) {
      this.emptyCard('暂无店铺订单', '买家下单后，店铺订单会出现在这里。')
    } else {
      Column({ space: 12 }) {
        ForEach(this.orders, (order: ShopOrder) => {
          this.orderCard(order)
        }, (order: ShopOrder) => order.orderId.toString() + order.status)
      }.width('100%')
    }
  }

  @Builder
  private stockCard(row: StockRow) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Column({ space: 3 }) {
          Text(row.name).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Medium).fontColor(T.text)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          Text('SKU #' + row.skuId.toString() + ' · ' + this.statusLabel(row.status)).fontSize(this.careMode ? 15 : 12)
            .fontColor(T.muted)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Button(this.selectedSkuId === row.skuId ? '已选择' : '入库/流水', { type: ButtonType.Normal }).height(38)
          .fontSize(this.careMode ? 16 : 13).fontColor(this.selectedSkuId === row.skuId ? T.white : T.accent)
          .backgroundColor(this.selectedSkuId === row.skuId ? T.accent : T.accentSoft).borderRadius(10)
          .padding({ left: 12, right: 12 }).onClick(() => this.selectSku(row))
      }.width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        Text('可售 ' + row.ordinaryAvailable.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.text).margin({ right: 12, bottom: 4 })
        Text('秒杀占用 ' + row.seckillAllocated.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).margin({ right: 12, bottom: 4 })
        Text('订单预占 ' + row.orderReserved.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).margin({ right: 12, bottom: 4 })
        Text('已售 ' + row.sold.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).margin({ right: 12, bottom: 4 })
        Text('退回 ' + row.returned.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).margin({ right: 12, bottom: 4 })
        Text('总量 ' + row.traceableTotal.toString()).fontSize(this.careMode ? 15 : 12).fontColor(T.muted)
      }.width('100%')
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
  }

  @Builder
  private inventoryView() {
    if (this.stock.length === 0) {
      this.emptyCard('暂无库存记录', '商品上架并入库后会显示库存。')
    } else {
      Column({ space: 12 }) {
        ForEach(this.stock, (row: StockRow) => {
          this.stockCard(row)
        }, (row: StockRow) => row.skuId.toString() + row.ordinaryAvailable.toString())
        if (this.selectedSkuId > 0) {
          Column({ space: 10 }) {
            Text('SKU #' + this.selectedSkuId.toString() + ' 入库').fontSize(this.careMode ? 19 : 16)
              .fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
            Row({ space: 8 }) {
              TextInput({ placeholder: '入库数量', text: this.stockQty }).width('32%').height(44)
                .fontSize(this.careMode ? 17 : 14).type(InputType.Number).backgroundColor(T.background).borderRadius(10)
                .onChange((value: string) => { this.stockQty = value; })
              TextInput({ placeholder: '备注', text: this.stockReason }).layoutWeight(1).height(44)
                .fontSize(this.careMode ? 17 : 14).backgroundColor(T.background).borderRadius(10)
                .onChange((value: string) => { this.stockReason = value; })
            }.width('100%')
            Button(this.busyKey === 'stock-in' ? '入库中…' : '确认入库', { type: ButtonType.Normal }).width('100%').height(44)
              .fontSize(this.careMode ? 18 : 15).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
              .enabled(this.busyKey.length === 0).onClick(() => this.doStockIn())
            Text('最近入库流水').fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
            if (this.movements.length === 0) {
              Text('暂无入库流水').fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
            } else {
              ForEach(this.movements, (movement: InventoryMovement) => {
                Row({ space: 8 }) {
                  Text(movement.kind).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).width(80)
                  Text('+' + movement.quantity.toString()).fontSize(this.careMode ? 16 : 13).fontColor(T.accent).width(56)
                  Text(this.dateLabel(movement.occurredAt)).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).layoutWeight(1)
                }.width('100%').alignItems(VerticalAlign.Center)
              }, (movement: InventoryMovement) => movement.id.toString())
            }
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
        }
      }.width('100%')
    }
  }

  @Builder
  private afterSalesView() {
    if (this.afterSales.length === 0) {
      this.emptyCard('暂无售后申请', '买家提交售后后会出现在这里。')
    } else {
      Column({ space: 12 }) {
        ForEach(this.afterSales, (item: AfterSaleEntry) => {
          Column({ space: 8 }) {
            Row() {
              Text('售后 #' + item.requestId.toString()).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.text)
                .layoutWeight(1)
              Text(this.statusLabel(item.status)).fontSize(this.careMode ? 15 : 12).fontColor(T.accent)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor(T.accentSoft).borderRadius(10)
            }.width('100%')
            Text(item.productName + ' × ' + item.quantity.toString()).fontSize(this.careMode ? 17 : 14).fontColor(T.text).width('100%')
            Text('退款 ' + formatYuan(item.refundCents) + ' · ' + item.reason).fontSize(this.careMode ? 16 : 13)
              .fontColor(T.muted).width('100%')
            if (item.status === 'REQUESTED') {
              Row({ space: 10 }) {
                Button(this.busyKey === 'after-sale-' + item.requestId.toString() ? '处理中…' : '同意', { type: ButtonType.Normal })
                  .layoutWeight(1).height(42).fontSize(this.careMode ? 17 : 14).fontColor(T.white).backgroundColor(T.accent)
                  .borderRadius(10).enabled(this.busyKey.length === 0).onClick(() => this.decide(item, 'APPROVE'))
                Button('拒绝', { type: ButtonType.Normal }).layoutWeight(1).height(42).fontSize(this.careMode ? 17 : 14)
                  .fontColor(T.text).backgroundColor(T.background).borderRadius(10).enabled(this.busyKey.length === 0)
                  .onClick(() => this.decide(item, 'REJECT'))
              }.width('100%')
            }
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
        }, (item: AfterSaleEntry) => item.requestId.toString() + item.status)
      }.width('100%')
    }
  }

  @Builder
  private reviewsView() {
    if (this.reviews.length === 0) {
      this.emptyCard('暂无店铺评价', '买家评价后会出现在这里，可及时回复。')
    } else {
      Column({ space: 12 }) {
        ForEach(this.reviews, (review: ReviewItem) => {
          Column({ space: 8 }) {
            Row() {
              Text('评价 #' + review.reviewId.toString() + ' · ' + review.rating.toString() + ' 星')
                .fontSize(this.careMode ? 17 : 14).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
              Text(this.statusLabel(review.status)).fontSize(this.careMode ? 15 : 12).fontColor(T.muted)
            }.width('100%')
            if (review.text.length > 0) {
              Text(review.text).fontSize(this.careMode ? 17 : 14).fontColor(T.text).width('100%').lineHeight(this.careMode ? 25 : 20)
            }
            if (review.merchantReply.length > 0) {
              Text('商家回复：' + review.merchantReply).fontSize(this.careMode ? 16 : 13).fontColor(T.heroText)
                .padding(10).backgroundColor(T.hero).borderRadius(10).width('100%')
            }
            Row({ space: 8 }) {
              TextInput({ placeholder: '回复买家评价', text: this.replyRefs[review.reviewId.toString()] || '' })
                .layoutWeight(1).height(42).fontSize(this.careMode ? 17 : 14).backgroundColor(T.background)
                .borderRadius(10).padding({ left: 12, right: 12 })
                .onChange((value: string) => {
                  const next: Record<string, string> = {};
                  const keys = Object.keys(this.replyRefs);
                  for (let i = 0; i < keys.length; i++) next[keys[i]] = this.replyRefs[keys[i]];
                  next[review.reviewId.toString()] = value;
                  this.replyRefs = next;
                })
              Button(this.busyKey === 'reply-' + review.reviewId.toString() ? '保存中…' : '保存回复', { type: ButtonType.Normal })
                .height(42).fontSize(this.careMode ? 16 : 13).fontColor(T.white).backgroundColor(T.accent).borderRadius(10)
                .padding({ left: 12, right: 12 }).enabled(this.busyKey.length === 0).onClick(() => this.reply(review))
            }.width('100%')
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
        }, (review: ReviewItem) => review.reviewId.toString() + review.version.toString())
      }.width('100%')
    }
  }

  @Builder
  private emptyCard(title: string, hint: string) {
    Column({ space: 8 }) {
      Image($r('app.media.orange_ui_package')).width(56).height(56).opacity(0.6)
      Text(title).fontSize(this.careMode ? 20 : 16).fontColor(T.text)
      Text(hint).fontSize(this.careMode ? 16 : 13).fontColor(T.muted).textAlign(TextAlign.Center)
    }.width('100%').padding({ top: 36, bottom: 36, left: 20, right: 20 }).backgroundColor(T.white).borderRadius(18)
      .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载商家中心…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.error.length > 0) {
              Text(this.error).fontSize(this.careMode ? 17 : 13).fontColor(T.accent).width('100%')
                .padding(12).backgroundColor(T.accentSoft).borderRadius(12)
            }
            if (this.notice.length > 0) {
              Text(this.notice).fontSize(this.careMode ? 17 : 13).fontColor(T.heroText).width('100%')
                .padding(12).backgroundColor(T.hero).borderRadius(12)
            }
            if (this.shops.length === 0) {
              this.onboarding()
            } else {
              this.shopSwitcher()
              this.tabs()
              if (this.tabLoading) {
                Column({ space: 10 }) {
                  LoadingProgress().width(32).height(32).color(T.accent)
                  Text('正在加载…').fontSize(this.careMode ? 17 : 13).fontColor(T.muted)
                }.width('100%').padding(30)
              } else if (this.tab === 'overview') {
                this.overviewView()
              } else if (this.tab === 'orders') {
                this.ordersView()
              } else if (this.tab === 'inventory') {
                this.inventoryView()
              } else if (this.tab === 'after-sales') {
                this.afterSalesView()
              } else {
                this.reviewsView()
              }
            }
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 20 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
