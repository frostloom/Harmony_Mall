import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams, OrderManager, PaymentChannel } from '../common/utils/OrderManager';
import { findBestCoupon, useCoupon, ICoupon } from '../common/utils/CouponManager';

// 产品ID到图片资源的映射
function getProductImage(productId: string | undefined): Resource {
  const imageMap: Record<string, Resource> = {
    'product_001': $r('app.media.ic_holder_50e'),
    'product_002': $r('app.media.ic_holder_xs2'),
    'product_003': $r('app.media.ic_holder_computer'),
    'product_004': $r('app.media.ic_holder_mouse'),
    'product_005': $r('app.media.ic_holder_pad'),
    'product_006': $r('app.media.ic_holder_mate50'),
    'product_007': $r('app.media.ic_holder_60pro'),
    'product_008': $r('app.media.ic_holder_50e'),
    'product_009': $r('app.media.ic_holder_xs2'),
    'product_010': $r('app.media.ic_holder_computer'),
    'product_011': $r('app.media.ic_holder_mouse'),
    'product_012': $r('app.media.ic_holder_pad'),
    'product_013': $r('app.media.ic_holder_mate50'),
    'product_014': $r('app.media.ic_holder_60pro'),
    'product_015': $r('app.media.ic_holder_70plus'),
    'product_016': $r('app.media.ic_holder_mate80'),
    'product_017': $r('app.media.ic_holder_xiaoxin'),
    'product_018': $r('app.media.ic_holder_huipu'),
    'product_019': $r('app.media.ic_holder_huashuo'),
    'product_020': $r('app.media.ic_holder_50e'),
    'product_021': $r('app.media.ic_holder_harmony'),
    'product_022': $r('app.media.ic_holder_70X'),
    'product_023': $r('app.media.ic_holder_Pura80'),
    'product_024': $r('app.media.ic_holder_leishen'),
    'product_025': $r('app.media.ic_holder_alien'),
    'product_026': $r('app.media.ic_holder_pad'),
    'product_027': $r('app.media.ic_holder_mate50'),
    'product_028': $r('app.media.ic_holder_60pro'),
    'product_029': $r('app.media.ic_holder_bread'),
    'product_030': $r('app.media.ic_holder_50e'),
    'product_031': $r('app.media.ic_holder_50e'),
    'product_032': $r('app.media.ic_holder_50e'),
    'product_033': $r('app.media.ic_holder_50e'),
  };
  if (productId && imageMap[productId]) {
    return imageMap[productId];
  }
  return $r('app.media.ic_holder_50e'); // 默认图片
}

@Entry
@Component
struct PaymentPage {
  @State items: IOrderItem[] = [];
  @State baseTotal: number = 0;
  @State couponAmount: number = 0;
  @State useCoupon: boolean = false;
  @State paymentMethod: PaymentChannel = 'wechat';
  @State fromCart: boolean = false;
  @State selectedCoupon: ICoupon | null = null; // 选中的优惠券
  @State cartIds: number[] = [];
  @State isProcessing: boolean = false; // 防止重复点击
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear() {
    const params = router.getParams() as IPaymentPageParams;
    if (params) {
      this.items = params.items || [];
      this.baseTotal = Number(params.baseTotal) || 0;

      const method: PaymentChannel = params.paymentMethod === 'alipay' ? 'alipay' : 'wechat';
      this.paymentMethod = method;
      this.fromCart = params.fromCart === true;
      this.cartIds = params.cartIds || [];

      // 查找最佳可用优惠券
      const bestCoupon = await findBestCoupon(this.baseTotal);
      if (bestCoupon) {
        this.selectedCoupon = bestCoupon;
        this.couponAmount = bestCoupon.amount;
        this.useCoupon = true; // 默认使用优惠券
      } else {
        this.couponAmount = 0;
        this.useCoupon = false;
      }
    }
  }

  private formatPrice(value: number): string {
    return `¥${value.toFixed(2)}`;
  }

  private getFinalTotal(): number {
    const discount = this.useCoupon ? this.couponAmount : 0;
    const finalVal = this.baseTotal - discount;
    return finalVal > 0 ? finalVal : 0;
  }

  private async handlePayDone() {
    // 防止重复点击
    if (this.isProcessing) {
      console.info('PaymentPage: Payment already in progress, ignoring click');
      return;
    }
    
    if (this.items.length === 0) {
      promptAction.showToast({ message: '没有需要支付的商品' });
      return;
    }

    // 开始处理，锁定按钮
    this.isProcessing = true;
    
    try {
      // 如果使用了优惠券，标记优惠券为已使用
      let usedCouponId: number | undefined = undefined;
      if (this.useCoupon && this.selectedCoupon) {
        console.info('PaymentPage: Using coupon id=' + this.selectedCoupon.id);
        const couponUsed = await useCoupon(this.selectedCoupon.id);
        console.info('PaymentPage: Coupon use result=' + couponUsed);
        if (!couponUsed) {
          promptAction.showToast({ message: '❌ 优惠券使用失败，请检查网络连接' });
          this.isProcessing = false;
          return;
        }
        usedCouponId = this.selectedCoupon.id;
      }

      const order = await OrderManager.createOrder({
        items: this.items,
        baseTotal: this.baseTotal,
        couponUsed: this.useCoupon && this.couponAmount > 0,
        couponAmount: this.couponAmount,
        usedCouponId: usedCouponId,
        paymentMethod: this.paymentMethod
      });

      if (!order) {
        promptAction.showToast({ message: '❌ 订单创建失败，请检查网络连接' });
        this.isProcessing = false;
        return;
      }

      // 如果来自购物车，支付成功后移除已选中商品
      if (this.fromCart && this.cartIds.length > 0) {
        await CartManager.removeSelectedItems(this.cartIds);
      }

      promptAction.showToast({ message: '支付完成，已生成订单' });
      router.replaceUrl({ url: 'pages/OrderListPage' });
    } catch (err) {
      console.error('PaymentPage: Payment error', err);
      promptAction.showToast({ message: '❌ 支付过程出错，请重试' });
      this.isProcessing = false;
    }
  }

  @Builder
  private PaymentMethodRow(label: string, value: PaymentChannel, desc?: string) {
    Column() {
      Row() {
        Text(label)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
        Blank()
        // 单选样式
        Stack() {
          if (this.paymentMethod === value) {
            Circle().width(12).height(12).backgroundColor('#FF6B9D')
          }
        }
        .width(22)
        .height(22)
        .borderRadius(11)
        .border({ width: 2, color: this.paymentMethod === value ? '#FF6B9D' : '#CCCCCC' })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (desc && desc.length > 0) {
        Text(desc)
          .fontSize(12)
          .fontColor('#888888')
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
  private SummaryRow(label: string, value: string, color?: ResourceColor) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor('#444444')
      Blank()
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(color || '#333333')
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
  }

  build() {
    Column() {
      // 顶部导航栏 - 统一风格
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          Text('←')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .onClick(() => router.back())
            .margin({ left: 8 })

          Text('确认支付')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .margin({ left: 8 })
        }
        .width('100%')
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          ['#FFE5F1', 0],
          ['#FFF6E6', 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // 可滚动内容区域
      Scroll() {
        Column() {
          // 订单汇总
          Column() {
            this.SummaryRow('商品金额', this.formatPrice(this.baseTotal))

            Row() {
              Row() {
                Text('使用优惠券')
                  .fontSize(15)
                  .fontColor('#444444')
                if (this.couponAmount > 0) {
                  Text(`可减¥${this.couponAmount.toFixed(2)}`)
                    .fontSize(12)
                    .fontColor('#FF6B9D')
                    .margin({ left: 8 })
                } else {
                  Text('暂无可用')
                    .fontSize(12)
                    .fontColor('#AAAAAA')
                    .margin({ left: 8 })
                }
              }
              Blank()
              // 自定义选择框
              Stack() {
                if (this.useCoupon && this.couponAmount > 0) {
                  Text('✓')
                    .fontSize(12)
                    .fontColor(Color.White)
                }
              }
              .width(22)
              .height(22)
              .borderRadius(11)
              .backgroundColor(this.useCoupon && this.couponAmount > 0 ? '#FF6B9D' : Color.Transparent)
              .border({ width: 2, color: this.useCoupon && this.couponAmount > 0 ? '#FF6B9D' : '#CCCCCC' })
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

            Divider().strokeWidth(0.5).color('#F0F0F0').margin({ top: 4, bottom: 4 })

            // 应付金额 - 独立显示以便实时更新
            Row() {
              Text('应付金额')
                .fontSize(15)
                .fontColor('#444444')
              Blank()
              Text(this.formatPrice(this.getFinalTotal()))
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FF6B9D')
            }
            .width('100%')
            .padding({ top: 10, bottom: 10 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
          .margin({ bottom: 14 })

          // 支付方式
          Column() {
            Text('支付方式')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#5A3E5E')
              .padding({ bottom: 8 })

            this.PaymentMethodRow('微信支付', 'wechat')
            Divider().strokeWidth(0.5).color('#F0F0F0').margin({ left: 4, right: 4 })
            this.PaymentMethodRow('支付宝支付', 'alipay')

            // 显示对应二维码
            Column() {
              // 推荐提示
              Row() {
                Text(this.paymentMethod === 'wechat' ? '推荐使用微信支付' : '推荐使用支付宝')
                  .fontSize(13)
                  .fontColor(Color.White)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              }
              .backgroundColor(this.paymentMethod === 'wechat' ? '#07C160' : '#1677FF')
              .borderRadius(16)
              .margin({ bottom: 12 })

              // 二维码容器
              Column() {
                if (this.paymentMethod === 'wechat') {
                  Image($r('app.media.wxzf'))
                    .width(180)
                    .height(180)
                    .objectFit(ImageFit.Contain)
                } else {
                  Image($r('app.media.zfb'))
                    .width(180)
                    .height(180)
                    .objectFit(ImageFit.Contain)
                }
              }
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .border({ width: 1, color: '#F0F0F0' })

              // 支付方式图标和文字
              Row() {
                if (this.paymentMethod === 'wechat') {
                  Text('✓')
                    .fontSize(14)
                    .fontColor(Color.White)
                    .width(20)
                    .height(20)
                    .textAlign(TextAlign.Center)
                    .backgroundColor('#07C160')
                    .borderRadius(10)
                    .margin({ right: 6 })
                  Text('微信支付')
                    .fontSize(14)
                    .fontColor('#07C160')
                } else {
                  Text('✓')
                    .fontSize(14)
                    .fontColor(Color.White)
                    .width(20)
                    .height(20)
                    .textAlign(TextAlign.Center)
                    .backgroundColor('#1677FF')
                    .borderRadius(10)
                    .margin({ right: 6 })
                  Text('支付宝')
                    .fontSize(14)
                    .fontColor('#1677FF')
                }
              }
              .margin({ top: 12 })

              Text('请使用手机扫描二维码完成支付')
                .fontSize(12)
                .fontColor('#999999')
                .margin({ top: 8 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ top: 16, bottom: 16 })
            .backgroundColor('#FAFAFA')
            .borderRadius(12)
            .margin({ top: 8 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
          .margin({ bottom: 14 })
          .alignItems(HorizontalAlign.Start)

          // 商品简要列表
          if (this.items.length > 0) {
            Column({ space: 10 }) {
              Text('本次购买的商品')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#5A3E5E')
                .padding({ bottom: 8 })

              ForEach(this.items, (item: IOrderItem, index: number) => {
                Row() {
                  Image(getProductImage(item.id))
                    .width(60)
                    .height(60)
                    .objectFit(ImageFit.Contain)
                    .borderRadius(10)
                    .backgroundColor('#F6F6F6')
                  Column() {
                    Text(item.name || `商品${index + 1}`)
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#333333')
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(`${item.selectedColor || '默认'} | ${item.selectedCapacity || '默认'}`)
                      .fontSize(12)
                      .fontColor('#999999')
                      .margin({ top: 4 })
                    Text(`数量：${item.quantity}`)
                      .fontSize(12)
                      .fontColor('#999999')
                      .margin({ top: 2 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 12 })

                  Text(item.price || '')
                    .fontSize(16)
                    .fontColor('#FF6B9D')
                    .fontWeight(FontWeight.Bold)
                }
                .width('100%')
                .padding(12)
                .backgroundColor('#FAFAFA')
                .borderRadius(12)
              })

              // 售后提示
              Text('如有问题，质量退换，请联系芦效峰 luxf@bupt.edu.cn')
                .fontSize(12)
                .fontColor('#AAAAAA')
                .margin({ top: 8 })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 16 })
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
            .alignItems(HorizontalAlign.Start)
          } else {
            Column() {
              Text('暂无待支付商品')
                .fontSize(14)
                .fontColor('#777777')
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

      // 底部支付完成按钮固定在页面底部
      Column() {
        Button(this.isProcessing ? '处理中...' : '支付完成')
          .width('100%')
          .height(48)
          .fontSize(16)
          .fontColor(Color.White)
          .backgroundColor(this.isProcessing ? '#CCCCCC' : '#FF6B9D')
          .borderRadius(24)
          .enabled(!this.isProcessing)
          .onClick(() => this.handlePayDone())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 16 })
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#10000000', offsetY: -2 })
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F7F8FA')
  }
}