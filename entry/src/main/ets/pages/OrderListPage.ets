import { Theme as T } from '../common/constants/Theme';
import { getCatalogueImage } from '../common/utils/ProductResources';
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { IOrder, IOrderItem, OrderManager } from '../common/utils/OrderManager';
import { CartManager } from '../common/utils/CartManager';
import { IProductItem } from '../viewmodel/ProductItem';
import { restoreCoupon } from '../common/utils/CouponManager';
import { filterProfileOrders, normalizeOrderFilter } from '../viewmodel/ProfileDashboardModel';

@Entry
@Component
struct OrderListPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageLink('orders_list') orderList: IOrder[] = [];
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State filter: string = 'all';
  @State rebuying: boolean = false;

  aboutToAppear() {
    // 确保初始化时有数据结构
    const existing = OrderManager.getOrders();
    AppStorage.SetOrCreate('orders_list', existing);
    const params = router.getParams() as Record<string, string>;
    this.filter = normalizeOrderFilter(params?.filter || '');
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
    return getCatalogueImage(productId);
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
    if (this.rebuying) return;
    if (!order || !order.items || order.items.length === 0) {
      promptAction.showToast({ message: '暂无可重购的商品' });
      return;
    }

    this.rebuying = true;
    let added = 0;
    try {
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
          categoryId: item.categoryId || 0,
          description: '',
          colors: [],
          capacities: []
        };
        const color = item.selectedColor || '默认';
        const capacity = item.selectedCapacity || '默认';
        const qty = item.quantity > 0 ? item.quantity : 1;
        if (await CartManager.addToCart(product, qty, color, capacity)) added += 1;
      }

      promptAction.showToast({ message: added === order.items.length ? '已加入购物车' :
        (added > 0 ? '部分商品未加入，请到购物车确认数量' : '加入失败，请确认同规格商品未超过99件后重试') });
    } finally { this.rebuying = false; }
  }

  build() {
    Column() {
      // 顶部导航栏 - 与其他页面统一风格
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          Text('←')
            .fontSize(T.font(26, this.careMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .width(40)
            .height(this.careMode ? 48 : 40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              router.back();
            })
            .margin({ left: 8 })

          Text('我的订单')
            .fontSize(T.font(20, this.careMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .margin({ left: 8 })
        }
        .width(Const.FULL_WIDTH)
        .height(this.careMode ? 56 : 48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width(Const.FULL_WIDTH)
      .linearGradient({
        angle: 135,
        colors: [
          [T.header, 0],
          [T.header, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      Row({ space: 8 }) {
        this.filterTab('全部', 'all')
        this.filterTab('已下单', 'active')
        this.filterTab('已取消', 'cancelled')
      }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 8 })
      if (filterProfileOrders(this.orderList, this.filter).length === 0) {
        // 空状态 - 与其他页面统一风格
        Column() {
          Image($r('app.media.ic_tab_cart'))
            .width(90)
            .height(90)
            .fillColor(T.accent)
            .opacity(0.2)
            .margin({ bottom: 16 })

          Text(this.filter === 'all' ? '暂无订单' : (this.filter === 'cancelled' ? '暂无已取消订单' : '暂无已下单订单'))
            .fontSize(T.font(16, this.careMode))
            .fontColor(T.muted)
            .margin({ bottom: 8 })

          Text(this.filter === 'all' ? '快去挑选心仪的商品吧～' : '可以切换到全部查看其他订单')
            .fontSize(T.font(14, this.careMode))
            .fontColor('#AAAAAA')
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List() {
          ForEach(filterProfileOrders(this.orderList, this.filter), (order: IOrder) => {
            ListItem() {
              Column({ space: 8 }) {
                Row() {
                  Text(`订单号：${order.orderId}`)
                    .fontSize(T.font(14, this.careMode))
                    .fontWeight(FontWeight.Medium)
                  Blank()
                  Text(this.paymentLabel(order.paymentMethod))
                    .fontSize(T.font(13, this.careMode))
                    .fontColor(T.muted)
                }
                Text(this.formatTime(order.createdAt))
                  .fontSize(T.font(12, this.careMode))
                  .fontColor(T.muted)

                // 商品列表（带图片和详情）
                Column({ space: 10 }) {
                  ForEach(order.items, (item: IOrderItem) => {
                    Row() {
                      // 商品图片
                      Image(this.resolveImage(item))
                        .width(70)
                        .height(70)
                        .objectFit(ImageFit.Contain)
                        .backgroundColor(T.photo)
                        .borderRadius(8)

                      // 商品信息
                      Column() {
                        Text(item.name)
                          .fontSize(T.font(14, this.careMode))
                          .fontWeight(FontWeight.Medium)
                          .fontColor(T.text)
                          .maxLines(2)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })

                        // 规格信息
                        Row() {
                          if (item.selectedColor && item.selectedColor !== '默认') {
                            Text(item.selectedColor)
                              .fontSize(T.font(11, this.careMode))
                              .fontColor(T.muted)
                              .backgroundColor(T.photo)
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(4)
                              .margin({ right: 6 })
                          }
                          if (item.selectedCapacity && item.selectedCapacity !== '默认') {
                            Text(item.selectedCapacity)
                              .fontSize(T.font(11, this.careMode))
                              .fontColor(T.muted)
                              .backgroundColor(T.photo)
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(4)
                          }
                        }
                        .margin({ top: 4 })

                        // 价格和数量
                        Row() {
                          Text(item.price || '')
                            .fontSize(T.font(14, this.careMode))
                            .fontWeight(FontWeight.Medium)
                            .fontColor(T.accent)
                          Text(`x${item.quantity}`)
                            .fontSize(T.font(13, this.careMode))
                            .fontColor(T.muted)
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
                      .fontSize(T.font(12, this.careMode))
                      .fontColor(T.accent)
                      .padding({ right: 10 })
                  }
                  if (order.isCancelled) {
                    Text('已取消')
                      .fontSize(T.font(12, this.careMode))
                      .fontColor(T.muted)
                      .padding({ right: 10 })
                  }
                  Blank()
                  Text(`实付：¥${order.finalTotal.toFixed(2)}`)
                    .fontSize(T.font(16, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(order.isCancelled ? T.muted : T.accent)
                    .decoration(order.isCancelled ? { type: TextDecorationType.LineThrough } : undefined)
                }

                // 操作按钮：取消订单、查看物流、再买一单
                if (!order.isCancelled) {
                  Row({ space: 10 }) {
                    Button('取消订单')
                      .fontSize(T.font(13, this.careMode))
                      .height(34)
                      .padding({ left: 12, right: 12 })
                      .backgroundColor('#FFEFF5')
                      .fontColor(T.accent)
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
                    .fontSize(T.font(13, this.careMode))
                    .height(34)
                    .padding({ left: 12, right: 12 })
                    .backgroundColor('#F3F7FF')
                    .fontColor('#4A7BFF')
                    .borderRadius(16)
                    .onClick(() => {
                      promptAction.showToast({ message: '物流信息待接入' });
                    })

                  Button('再买一单')
                    .fontSize(T.font(13, this.careMode))
                    .height(34)
                    .padding({ left: 12, right: 12 })
                    .backgroundColor(T.accent)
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
              .shadow({ color: T.shadow, radius: 10, offsetY: 6 })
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
    .backgroundColor(T.background)
  }

  @Builder
  private filterTab(label: string, value: string) {
    Button(label + ' ' + filterProfileOrders(this.orderList, value).length, { type: ButtonType.Normal })
      .layoutWeight(1).height(this.careMode ? 52 : 44).fontSize(this.careMode ? 18 : 14)
      .fontColor(this.filter === value ? T.accent : T.muted)
      .backgroundColor(this.filter === value ? T.accentSoft : T.white).borderRadius(12)
      .accessibilityText(label + (this.filter === value ? '，已选中' : '')).onClick(() => this.filter = value)
  }
}
