import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams, OrderManager, PaymentChannel } from '../common/utils/OrderManager';

@Entry
@Component
struct PaymentPage {
  @State items: IOrderItem[] = [];
  @State baseTotal: number = 0;
  @State couponAmount: number = 0;
  @State useCoupon: boolean = false;
  @State paymentMethod: PaymentChannel = 'wechat';
  @State fromCart: boolean = false;
  @State cartIds: number[] = [];

  aboutToAppear() {
    const params = router.getParams() as IPaymentPageParams;
    if (params) {
      this.items = params.items || [];
      this.baseTotal = Number(params.baseTotal) || 0;

      const applied = Number(params.appliedDiscount || 0);
      const suggested = Number(params.suggestedCouponAmount || 0);
      this.couponAmount = applied > 0 ? applied : suggested;
      this.useCoupon = applied > 0;

      const method: PaymentChannel = params.paymentMethod === 'alipay' ? 'alipay' : 'wechat';
      this.paymentMethod = method;
      this.fromCart = params.fromCart === true;
      this.cartIds = params.cartIds || [];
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

  private handlePayDone() {
    if (this.items.length === 0) {
      promptAction.showToast({ message: '没有需要支付的商品' });
      return;
    }

    OrderManager.createOrder({
      items: this.items,
      baseTotal: this.baseTotal,
      couponUsed: this.useCoupon && this.couponAmount > 0,
      couponAmount: this.couponAmount,
      paymentMethod: this.paymentMethod
    });

    // 如果来自购物车，支付成功后移除已选中商品
    if (this.fromCart && this.cartIds.length > 0) {
      this.cartIds.forEach(id => CartManager.removeFromCart(id));
    }

    promptAction.showToast({ message: '支付完成，已生成订单' });
    router.replaceUrl({ url: 'pages/OrderListPage' });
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
      // 可滚动内容区域
      Scroll() {
        Column() {
          // 顶部导航栏
          Row() {
            Text('退出')
              .fontSize(16)
              .fontColor('#FF6B9D')
              .onClick(() => router.back())
            Blank()
            Text('支付')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
            Blank()
            // 占位对齐
            Text('  ').fontSize(16)
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })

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
              Checkbox({ name: 'coupon', group: 'coupon-group' })
                .select(this.useCoupon && this.couponAmount > 0)
                .onChange((checked: boolean) => {
                  if (this.couponAmount <= 0) {
                    promptAction.showToast({ message: '暂无可用优惠券' });
                    return;
                  }
                  this.useCoupon = checked;
                })
            }
            .width('100%')
            .padding({ top: 6, bottom: 6 })

            this.SummaryRow('应付金额', this.formatPrice(this.getFinalTotal()), '#FF6B9D')
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: 'rgba(0,0,0,0.06)', radius: 12, offsetY: 6 })
          .margin({ bottom: 12 })

          // 支付方式
          Column() {
            Text('支付方式')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
              .padding({ bottom: 6 })

            this.PaymentMethodRow('微信支付', 'wechat')
            Divider().strokeWidth(0.5).color('#F0F0F0')
            this.PaymentMethodRow('支付宝支付', 'alipay')

            // 显示对应二维码
            Column() {
              if (this.paymentMethod === 'wechat') {
                Image($r('app.media.wxzf'))
                  .width(200)
                  .height(200)
                  .objectFit(ImageFit.Contain)
                  .margin({ top: 12 })
              } else {
                Image($r('app.media.zfb'))
                  .width(200)
                  .height(200)
                  .objectFit(ImageFit.Contain)
                  .margin({ top: 12 })
              }
              Text('请使用手机扫描二维码完成支付')
                .fontSize(13)
                .fontColor('#666666')
                .margin({ top: 8 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ top: 8, bottom: 8 })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 12, bottom: 16 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ color: 'rgba(0,0,0,0.06)', radius: 12, offsetY: 6 })
          .margin({ bottom: 12 })
          .alignItems(HorizontalAlign.Start)

          // 商品简要列表
          if (this.items.length > 0) {
            Column({ space: 8 }) {
              Text('本次购买的商品')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
                .padding({ bottom: 6 })

              ForEach(this.items, (item: IOrderItem, index: number) => {
                Row() {
                  if (item.image_url) {
                    Image(item.image_url)
                      .width(56)
                      .height(56)
                      .objectFit(ImageFit.Contain)
                      .borderRadius(10)
                  }
                  Column() {
                    Text(item.name || `商品${index + 1}`)
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text(`${item.selectedColor || '默认'} | ${item.selectedCapacity || '默认'}`)
                      .fontSize(12)
                      .fontColor('#888888')
                      .margin({ top: 2 })
                    Text(`数量：${item.quantity}`)
                      .fontSize(12)
                      .fontColor('#888888')
                  }
                  .margin({ left: 10 })
                  Blank()
                  Text(item.price || '')
                    .fontSize(14)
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
                .fontColor('#999999')
                .margin({ top: 8, bottom: 4 })
            }
            .width('100%')
            .padding({ left: 12, right: 12, bottom: 16 })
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
        .padding({ left: 12, right: 12, bottom: 12 })
      }
      .layoutWeight(1)
      .width('100%')

      // 底部支付完成按钮固定在页面底部
      Button('支付完成')
        .width(Const.FULL_WIDTH)
        .height(48)
        .margin({ left: 16, right: 16, bottom: 16 })
        .fontSize(16)
        .fontColor(Color.White)
        .backgroundColor('#FF6B9D')
        .onClick(() => this.handlePayDone())
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F5F7FB')
  }
}

