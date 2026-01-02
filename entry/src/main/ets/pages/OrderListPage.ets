import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { IOrder, IOrderItem, OrderManager } from '../common/utils/OrderManager';
import { CartManager } from '../common/utils/CartManager';
import { IProductItem } from '../viewmodel/ProductItem';
import { restoreCoupon } from '../common/utils/CouponManager';

@Entry
@Component
struct OrderListPage {
  @StorageLink('orders_list') orderList: IOrder[] = [];
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  aboutToAppear() {
    // 确保初始化时有数据结构
    const existing = OrderManager.getOrders();
    AppStorage.SetOrCreate('orders_list', existing);
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  private formatTime(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (isNaN(date.getTime())) return value;
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const hh = date.getHours().toString().padStart(2, '0');
    const mm = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d} ${hh}:${mm}`;
  }

  private paymentLabel(method: string): string {
    return method === 'alipay' ? '支付宝' : '微信支付';
  }

  // 根据产品 ID 获取图片资源
  private getProductImage(productId: string | undefined): Resource {
    const imageMap: Record<string, Resource> = {
      // 支持两种格式：product_001 和 1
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
      // 纯数字格式（服务器返回的 productId）
      '1': $r('app.media.ic_holder_50e'),
      '2': $r('app.media.ic_holder_xs2'),
      '3': $r('app.media.ic_holder_computer'),
      '4': $r('app.media.ic_holder_mouse'),
      '5': $r('app.media.ic_holder_pad'),
      '6': $r('app.media.ic_holder_mate50'),
      '7': $r('app.media.ic_holder_60pro'),
      '8': $r('app.media.ic_holder_50e'),
      '9': $r('app.media.ic_holder_xs2'),
      '10': $r('app.media.ic_holder_computer'),
      '11': $r('app.media.ic_holder_mouse'),
      '12': $r('app.media.ic_holder_pad'),
      '13': $r('app.media.ic_holder_mate50'),
      '14': $r('app.media.ic_holder_60pro'),
      '15': $r('app.media.ic_holder_70plus'),
      '16': $r('app.media.ic_holder_mate80'),
      '17': $r('app.media.ic_holder_xiaoxin'),
      '18': $r('app.media.ic_holder_huipu'),
    };
    if (productId && imageMap[productId]) {
      return imageMap[productId];
    }
    return $r('app.media.ic_holder_50e');
  }

  private resolveImage(item: IOrderItem): Resource {
    // 优先使用产品 ID 映射
    if (item.id) {
      return this.getProductImage(item.id);
    }
    // 兜底逻辑
    return $r('app.media.ic_holder_50e');
  }

  private async handleRebuy(order: IOrder) {
    if (!order || !order.items || order.items.length === 0) {
      promptAction.showToast({ message: '暂无可重购的商品' });
      return;
    }

    for (let i = 0; i < order.items.length; i++) {
      const item: IOrderItem = order.items[i];
      const product: IProductItem = {
        id: item.id,
        name: item.name,
        price: item.price,
        image_url: this.resolveImage(item),
        discount: '',
        promotion: '',
        bonus_points: '',
        categoryId: 0,
        description: '',
        colors: [],
        capacities: []
      };
      const color = item.selectedColor || '默认';
      const capacity = item.selectedCapacity || '默认';
      const qty = item.quantity > 0 ? item.quantity : 1;
      await CartManager.addToCart(product, qty, color, capacity);
    }

    promptAction.showToast({ message: '已加入购物车' });
  }

  build() {
    Column() {
      // 顶部导航栏 - 与其他页面统一风格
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
            .onClick(() => {
              router.back();
            })
            .margin({ left: 8 })

          Text('我的订单')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .margin({ left: 8 })
        }
        .width(Const.FULL_WIDTH)
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width(Const.FULL_WIDTH)
      .linearGradient({
        angle: 135,
        colors: [
          ['#FFE5F1', 0],
          ['#FFF6E6', 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      if (this.orderList.length === 0) {
        // 空状态 - 与其他页面统一风格
        Column() {
          Image($r('app.media.ic_tab_cart'))
            .width(90)
            .height(90)
            .fillColor('#FF6B9D')
            .opacity(0.2)
            .margin({ bottom: 16 })

          Text('暂无订单')
            .fontSize(16)
            .fontColor('#888888')
            .margin({ bottom: 8 })

          Text('快去挑选心仪的商品吧～')
            .fontSize(14)
            .fontColor('#AAAAAA')
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(this.orderList, (order: IOrder) => {
            ListItem() {
              Column({ space: 8 }) {
                Row() {
                  Text(`订单号：${order.orderId}`)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                  Blank()
                  Text(this.paymentLabel(order.paymentMethod))
                    .fontSize(13)
                    .fontColor('#888888')
                }
                Text(this.formatTime(order.createdAt))
                  .fontSize(12)
                  .fontColor('#999999')

                // 商品列表（带图片和详情）
                Column({ space: 10 }) {
                  ForEach(order.items, (item: IOrderItem) => {
                    Row() {
                      // 商品图片
                      Image(this.resolveImage(item))
                        .width(70)
                        .height(70)
                        .objectFit(ImageFit.Contain)
                        .backgroundColor('#F6F6F6')
                        .borderRadius(8)

                      // 商品信息
                      Column() {
                        Text(item.name)
                          .fontSize(14)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#333333')
                          .maxLines(2)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })

                        // 规格信息
                        Row() {
                          if (item.selectedColor && item.selectedColor !== '默认') {
                            Text(item.selectedColor)
                              .fontSize(11)
                              .fontColor('#888888')
                              .backgroundColor('#F5F5F5')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(4)
                              .margin({ right: 6 })
                          }
                          if (item.selectedCapacity && item.selectedCapacity !== '默认') {
                            Text(item.selectedCapacity)
                              .fontSize(11)
                              .fontColor('#888888')
                              .backgroundColor('#F5F5F5')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(4)
                          }
                        }
                        .margin({ top: 4 })

                        // 价格和数量
                        Row() {
                          Text(item.price || '')
                            .fontSize(14)
                            .fontWeight(FontWeight.Medium)
                            .fontColor('#FF6B9D')
                          Text(`x${item.quantity}`)
                            .fontSize(13)
                            .fontColor('#888888')
                            .margin({ left: 10 })
                        }
                        .width('100%')
                        .margin({ top: 6 })
                      }
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)
                      .margin({ left: 12 })
                    }
                    .width('100%')
                    .alignItems(VerticalAlign.Top)
                  })
                }
                .margin({ top: 8, bottom: 8 })

                Row() {
                  if (order.couponUsed && order.couponAmount > 0) {
                    Text(`已用券减¥${order.couponAmount.toFixed(2)}`)
                      .fontSize(12)
                      .fontColor('#4AA3FF')
                      .padding({ right: 10 })
                  }
                  if (order.isCancelled) {
                    Text('已取消')
                      .fontSize(12)
                      .fontColor('#999999')
                      .padding({ right: 10 })
                  }
                  Blank()
                  Text(`实付：¥${order.finalTotal.toFixed(2)}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(order.isCancelled ? '#999999' : '#FF6B9D')
                    .decoration(order.isCancelled ? { type: TextDecorationType.LineThrough } : undefined)
                }

                // 操作按钮：取消订单、查看物流、再买一单
                if (!order.isCancelled) {
                  Row({ space: 10 }) {
                    Button('取消订单')
                      .fontSize(13)
                      .height(34)
                      .padding({ left: 12, right: 12 })
                      .backgroundColor('#FFEFF5')
                      .fontColor('#FF6B9D')
                      .borderRadius(16)
                      .onClick(async () => {
                        // 取消订单
                        const success = await OrderManager.cancelOrder(order.orderId);
                        if (success) {
                          // 如果使用了优惠券，退回优惠券
                          if (order.couponUsed && order.usedCouponId) {
                            await restoreCoupon(order.usedCouponId);
                            promptAction.showToast({ message: '订单已取消，优惠券已退回' });
                          } else {
                            promptAction.showToast({ message: '订单已取消' });
                          }
                          // 刷新订单列表
                          const updatedOrders = OrderManager.getOrders();
                          AppStorage.setOrCreate('orders_list', updatedOrders);
                        } else {
                          promptAction.showToast({ message: '取消订单失败，请重试' });
                        }
                      })

                    Button('查看物流')
                    .fontSize(13)
                    .height(34)
                    .padding({ left: 12, right: 12 })
                    .backgroundColor('#F3F7FF')
                    .fontColor('#4A7BFF')
                    .borderRadius(16)
                    .onClick(() => {
                      promptAction.showToast({ message: '物流信息待接入' });
                    })

                  Button('再买一单')
                    .fontSize(13)
                    .height(34)
                    .padding({ left: 12, right: 12 })
                    .backgroundColor('#FF6B9D')
                    .fontColor(Color.White)
                    .borderRadius(16)
                    .onClick(() => {
                      this.handleRebuy(order);
                    })
                  }
                  .width(Const.FULL_WIDTH)
                  .justifyContent(FlexAlign.End)
                  .padding({ right: 12 })
                }
              }
              .width(Const.FULL_WIDTH)
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
              .backgroundColor(Color.White)
              .borderRadius(16)
              .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
              .margin({ bottom: 14, left: 16, right: 16 })
            }
          }, (order: IOrder) => `${order.orderId}_${order.isCancelled}`)
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .margin({ top: 12 })
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F7F8FA')
  }
}