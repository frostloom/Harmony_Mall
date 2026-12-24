import { Theme as T } from '../common/constants/Theme';
import { getCatalogueImage } from '../common/utils/ProductResources';
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams, OrderManager, PaymentChannel } from '../common/utils/OrderManager';
import { findBestCoupon, useCoupon, restoreCoupon, ICoupon } from '../common/utils/CouponManager';
import { cartOptionLabel, checkoutTotals, couponDiscountFor } from '../viewmodel/CheckoutSummary';

// 产品ID到图片资源的映射
function getProductImage(productId: string | undefined): Resource {
  return getCatalogueImage(productId);
}

@Entry
@Component
struct PaymentPage {
  @StorageProp('careMode') careMode: boolean = false;
  @State items: IOrderItem[] = [];
  @State baseTotal: number = 0;
  @State couponAmount: number = 0;
  @State useCoupon: boolean = false;
  @State paymentMethod: PaymentChannel = 'wechat';
  @State fromCart: boolean = false;
  @State selectedCoupon: ICoupon | null = null; // 选中的优惠券
  @State cartIds: number[] = [];
  @State isProcessing: boolean = false; // 防止重复点击
  @State loading: boolean = true;
  @State orderCreated: boolean = false;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear() {
    try {
      const params = router.getParams() as IPaymentPageParams;
      if (params) {
        this.items = params.items || [];
        this.baseTotal = checkoutTotals(this.items).subtotal;

        const method: PaymentChannel = params.paymentMethod === 'alipay' ? 'alipay' : 'wechat';
        this.paymentMethod = method;
        this.fromCart = params.fromCart === true;
        this.cartIds = params.cartIds || [];

        // 查找最佳可用优惠券
        const bestCoupon = await findBestCoupon(this.items);
        if (bestCoupon) {
          this.selectedCoupon = bestCoupon;
          this.couponAmount = couponDiscountFor(bestCoupon, this.items);
          this.useCoupon = this.fromCart ? (params.appliedDiscount || 0) > 0 : true;
        } else {
          this.couponAmount = 0;
          this.useCoupon = false;
        }
      }
    } catch (_) {
      promptAction.showToast({ message: '优惠券暂未加载，可返回后重试' });
    } finally { this.loading = false; }
  }

  onBackPress(): boolean { return this.isProcessing; }

  private async openOrders(): Promise<void> {
    try { await router.replaceUrl({ url: 'pages/OrderListPage' }); }
    catch (_) { promptAction.showToast({ message: '订单已生成，请点击“查看订单”重试' }); }
  }

  private formatPrice(value: number): string {
    return `¥${value.toFixed(2)}`;
  }

  private getFinalTotal(): number {
    return checkoutTotals(this.items, this.useCoupon ? this.couponAmount : 0).payable;
  }

  private async handleSimulatedPayment() {
    // 防止重复点击
    if (this.isProcessing || this.loading) {
      console.info('PaymentPage: Payment already in progress, ignoring click');
      return;
    }
    if (this.orderCreated) {
      this.isProcessing = true;
      try { await this.openOrders(); } finally { this.isProcessing = false; }
      return;
    }
    
    if (this.items.length === 0) {
      promptAction.showToast({ message: '没有需要支付的商品' });
      return;
    }

    // 开始处理，锁定按钮
    this.isProcessing = true;
    
    let usedCouponId: number | undefined = undefined;
    try {
      // 如果使用了优惠券，标记优惠券为已使用
      if (this.useCoupon && this.selectedCoupon) {
        console.info('PaymentPage: Using coupon id=' + this.selectedCoupon.id);
        const couponUsed = await useCoupon(this.selectedCoupon.id);
        console.info('PaymentPage: Coupon use result=' + couponUsed);
        if (!couponUsed) {
          promptAction.showToast({ message: '优惠券使用失败，请重试' });
          this.isProcessing = false;
          return;
        }
        usedCouponId = this.selectedCoupon.id;
      }

      const order = await OrderManager.createOrder({
        items: this.items,
        baseTotal: this.baseTotal,
        couponUsed: this.useCoupon && this.couponAmount > 0,
        couponAmount: this.useCoupon ? this.couponAmount : 0,
        usedCouponId: usedCouponId,
        paymentMethod: this.paymentMethod,
        fromCart: this.fromCart
      });

      if (!order) {
        throw new Error('Order was not saved');
      }
      this.orderCreated = true;

      // 如果来自购物车，支付成功后移除已选中商品
      let cartUpdated = true;
      if (this.fromCart && this.cartIds.length > 0) {
        const removed = await CartManager.removeSelectedItems(this.cartIds);
        cartUpdated = removed;
      }

      promptAction.showToast({ message: cartUpdated ? '模拟支付完成，已生成订单' : '订单已生成，购物车未更新，请手动移除已购商品' });
      await this.openOrders();
    } catch (err) {
      console.error('PaymentPage: Payment error', err);
      let restored = true;
      if (!this.orderCreated && usedCouponId !== undefined) {
        try { restored = await restoreCoupon(usedCouponId); } catch (_) { restored = false; }
        if (!restored) { this.useCoupon = false; this.selectedCoupon = null; this.couponAmount = 0; }
      }
      const detail = OrderManager.lastError && OrderManager.lastError.length > 0 ? OrderManager.lastError : '';
      promptAction.showToast({ message: this.orderCreated ? '订单已生成，可点击查看订单' :
        (detail.length > 0 ? detail : (restored ? '订单未保存，请重试' : '订单未保存，优惠券未恢复，请到领券中心检查')) });
    } finally { this.isProcessing = false; }
  }

  @Builder
  private PaymentMethodRow(label: string, value: PaymentChannel, desc?: string) {
    Column() {
      Row({ space: 12 }) {
        Text(label)
          .fontSize(T.font(16, this.careMode))
          .fontWeight(FontWeight.Medium)
          .fontColor(T.text).layoutWeight(1)
        // 单选样式
        Stack() {
          if (this.paymentMethod === value) {
            Circle().width(12).height(12).backgroundColor(T.accent)
          }
        }
        .width(22)
        .height(22)
        .borderRadius(11)
        .border({ width: 2, color: this.paymentMethod === value ? T.accent : '#CCCCCC' })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (desc && desc.length > 0) {
        Text(desc)
          .fontSize(T.font(12, this.careMode))
          .fontColor(T.muted)
          .margin({ top: 4 })
      }
    }
    .width('100%')
    .padding({ top: 12, bottom: 12, left: 4, right: 4 })
    .justifyContent(FlexAlign.Start)
    .onClick(() => {
      this.paymentMethod = value;
    })
  }

  @Builder
  private SummaryRow(label: string, value: string, color?: ResourceColor, emphasized: boolean = false) {
    if (this.careMode) {
      Column({ space: 6 }) {
        Text(label).fontSize(T.font(15, true)).fontColor(T.text).width('100%')
        Text(value).fontSize(emphasized ? 27 : 22).fontWeight(FontWeight.Bold)
          .fontColor(color || T.text).width('100%').textAlign(TextAlign.End)
      }.width('100%').padding({ top: 10, bottom: 10 })
    } else {
      Row({ space: 12 }) {
        Text(label).fontSize(15).fontColor(T.text)
        Text(value).fontSize(emphasized ? 18 : 16).fontWeight(FontWeight.Bold)
          .fontColor(color || T.text).layoutWeight(1).textAlign(TextAlign.End)
      }.width('100%').padding({ top: 10, bottom: 10 }).alignItems(VerticalAlign.Center)
    }
  }

  build() {
    Column() {
      // 顶部导航栏 - 统一风格
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          Button('‹', { type: ButtonType.Normal })
            .fontSize(32).fontColor(T.text).width(44).height(48).padding(0)
            .backgroundColor(Color.Transparent).accessibilityText('返回')
            .enabled(!this.isProcessing).onClick(() => router.back())

          Text('模拟支付')
            .fontSize(T.font(20, this.careMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .margin({ left: 8 }).layoutWeight(1).maxLines(1)
        }
        .width('100%')
        .height(this.careMode ? 56 : 48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, right: 16 })
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          [T.header, 0],
          [T.header, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // 可滚动内容区域
      Scroll() {
        Column() {
          // 订单汇总
          Column() {
            this.SummaryRow('商品金额', this.formatPrice(this.baseTotal))

            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text('使用优惠券')
                  .fontSize(T.font(15, this.careMode))
                  .fontColor(T.text)
                if (this.couponAmount > 0) {
                  Text(`可减¥${this.couponAmount.toFixed(2)}`)
                    .fontSize(T.font(12, this.careMode))
                    .fontColor(T.accent)
                } else {
                  Text('暂无可用')
                    .fontSize(T.font(12, this.careMode))
                    .fontColor('#AAAAAA')
                }
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              // 自定义选择框
              Stack() {
                if (this.useCoupon && this.couponAmount > 0) {
                  Text('✓')
                    .fontSize(T.font(12, this.careMode))
                    .fontColor(Color.White)
                }
              }
              .width(22)
              .height(22)
              .borderRadius(11)
              .backgroundColor(this.useCoupon && this.couponAmount > 0 ? T.accent : Color.Transparent)
              .border({ width: 2, color: this.useCoupon && this.couponAmount > 0 ? T.accent : '#CCCCCC' })
              .responseRegion({ x: -11, y: -11, width: 44, height: 44 })
              .accessibilityText(this.useCoupon ? '取消使用优惠券' : '使用优惠券')
              .onClick(() => {
                if (this.couponAmount <= 0) {
                  promptAction.showToast({ message: '暂无可用优惠券' });
                  return;
                }
                this.useCoupon = !this.useCoupon;
              })
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })

            Divider().strokeWidth(0.5).color(T.border).margin({ top: 4, bottom: 4 })

            // 应付金额 - 直接读取状态，确保切换优惠券时实时刷新
            if (this.careMode) {
              Column({ space: 6 }) {
                Text('应付金额').fontSize(T.font(15, true)).fontColor(T.text).width('100%')
                Text(this.formatPrice(this.getFinalTotal())).fontSize(27).fontWeight(FontWeight.Bold)
                  .fontColor(T.accent).width('100%').textAlign(TextAlign.End)
              }.width('100%').padding({ top: 10, bottom: 10 })
            } else {
              Row({ space: 12 }) {
                Text('应付金额').fontSize(15).fontColor(T.text)
                Text(this.formatPrice(this.getFinalTotal())).fontSize(18).fontWeight(FontWeight.Bold)
                  .fontColor(T.accent).layoutWeight(1).textAlign(TextAlign.End)
              }.width('100%').padding({ top: 10, bottom: 10 }).alignItems(VerticalAlign.Center)
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: T.shadow, radius: 10, offsetY: 6 })
          .margin({ bottom: 14 })

          // 支付方式
          Column() {
            Text('支付方式')
              .fontSize(T.font(16, this.careMode))
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .padding({ bottom: 8 })

            this.PaymentMethodRow('微信支付（模拟）', 'wechat')
            Divider().strokeWidth(0.5).color(T.border).margin({ left: 4, right: 4 })
            this.PaymentMethodRow('支付宝（模拟）', 'alipay')

            Text('课程演示，金额仅供展示。')
              .fontSize(T.font(13, this.careMode))
              .fontColor(T.muted)
              .margin({ top: 8 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: T.shadow, radius: 10, offsetY: 6 })
          .margin({ bottom: 14 })
          .alignItems(HorizontalAlign.Start)

          // 商品简要列表
          if (this.items.length > 0) {
            Column({ space: 10 }) {
              Text('本次购买的商品')
                .fontSize(T.font(16, this.careMode))
                .fontWeight(FontWeight.Bold)
                .fontColor(T.text)
                .padding({ bottom: 8 })

              ForEach(this.items, (item: IOrderItem, index: number) => {
                Column({ space: 10 }) {
                  Row({ space: 12 }) {
                    Image(getProductImage(item.id))
                      .width(this.careMode ? 68 : 60).height(this.careMode ? 68 : 60)
                      .objectFit(ImageFit.Contain).borderRadius(10).backgroundColor(T.photo)
                    Column({ space: 6 }) {
                      Text(item.name || `商品${index + 1}`)
                        .fontSize(T.font(14, this.careMode)).fontWeight(FontWeight.Medium).fontColor(T.text)
                        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(cartOptionLabel(item.selectedColor || '', item.selectedCapacity || ''))
                        .fontSize(T.font(12, this.careMode)).fontColor(T.muted).width('100%')
                    }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  }.width('100%').alignItems(VerticalAlign.Top)
                  Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center }) {
                    Text('单价 ' + (item.price || ''))
                      .fontSize(T.font(16, this.careMode)).fontColor(T.accent).fontWeight(FontWeight.Bold)
                      .margin({ right: 12, bottom: 2 })
                    Text(`数量：${item.quantity}`).fontSize(T.font(12, this.careMode)).fontColor(T.muted)
                  }.width('100%')
                }
                .width('100%')
                .padding(12)
                .backgroundColor(T.background)
                .borderRadius(12)
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 16 })
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ color: T.shadow, radius: 10, offsetY: 6 })
            .alignItems(HorizontalAlign.Start)
          } else {
            Column() {
              Text('暂无待支付商品')
                .fontSize(T.font(14, this.careMode))
                .fontColor(T.muted)
                .padding({ top: 12, bottom: 12 })
            }
            .width('100%')
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 12, right: 12, bottom: 12, top: 12 })
      }
      .layoutWeight(1)
      .width('100%')
      .enabled(!this.loading && !this.isProcessing && !this.orderCreated)

      // 模拟支付按钮固定在页面底部
      Column() {
        Button(this.isProcessing ? '处理中…' : (this.loading ? '正在核算…' : (this.orderCreated ? '查看订单' : '确认模拟支付')))
          .width('100%')
          .height(this.careMode ? 56 : 48)
          .fontSize(T.font(16, this.careMode))
          .fontColor(Color.White)
          .backgroundColor(this.isProcessing ? '#CCCCCC' : T.accent)
          .borderRadius(24)
          .enabled(!this.isProcessing && !this.loading && this.items.length > 0)
          .onClick(() => this.handleSimulatedPayment())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#10000000', offsetY: -2 })
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}
