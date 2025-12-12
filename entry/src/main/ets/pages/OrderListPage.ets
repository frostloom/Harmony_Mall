import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { IOrder, IOrderItem, OrderManager } from '../common/utils/OrderManager';
import { CartManager } from '../common/utils/CartManager';
import { IProductItem } from '../viewmodel/ProductItem';

@Entry
@Component
struct OrderListPage {
  @StorageLink('orders_list') orderList: IOrder[] = [];

  aboutToAppear() {
    // 确保初始化时有数据结构
    const existing = OrderManager.getOrders();
    AppStorage.SetOrCreate('orders_list', existing);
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

  private resolveImage(img?: Resource | string): Resource {
    if (!img) {
      return $r('app.media.ic_holder_50e');
    }
    if (typeof img === 'string') {
      try {
        const parsed: Resource = JSON.parse(img) as Resource;
        return parsed;
      } catch (e) {
        return $r('app.media.ic_holder_50e');
      }
    }
    return img;
  }

  private handleRebuy(order: IOrder) {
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
        image_url: this.resolveImage(item.image_url),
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
      CartManager.addToCart(product, qty, color, capacity);
    }

    promptAction.showToast({ message: '已加入购物车' });
  }

  build() {
    Column() {
      Row() {
        Text('返回')
          .fontSize(16)
          .fontColor('#FF6B9D')
          .onClick(() => router.back())
        Blank()
        Text('我的订单')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
        Blank()
        Text('  ').fontSize(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })

      if (this.orderList.length === 0) {
        Column() {
          Text('暂无订单')
            .fontSize(15)
            .fontColor('#777777')
            .margin({ top: 40 })
        }
        .width('100%')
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

                // 商品列表（简要）
                Column({ space: 6 }) {
                  ForEach(order.items, (item: IOrderItem, idx: number) => {
                    Row() {
                      Text(`${idx + 1}. ${item.name}`)
                        .fontSize(14)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Blank()
                      Text(item.price || '')
                        .fontSize(14)
                        .fontColor('#FF6B9D')
                    }
                  })
                }

                Row() {
                  if (order.couponUsed && order.couponAmount > 0) {
                    Text(`已用券减¥${order.couponAmount.toFixed(2)}`)
                      .fontSize(12)
                      .fontColor('#4AA3FF')
                      .padding({ right: 10 })
                  }
                  Blank()
                  Text(`实付：¥${order.finalTotal.toFixed(2)}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FF6B9D')
                }

                // 操作按钮：申请退货、查看物流、再买一单
                Row({ space: 10 }) {
                  Button('申请退货')
                    .fontSize(13)
                    .height(34)
                    .padding({ left: 12, right: 12 })
                    .backgroundColor('#FFEFF5')
                    .fontColor('#FF6B9D')
                    .borderRadius(16)
                    .onClick(() => {
                      promptAction.showToast({ message: '已收到申请，客服将尽快联系你' });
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
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(16)
              .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
              .margin({ left: 12, right: 12, bottom: 12 })
            }
          })
        }
        .width('100%')
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F5F7FB')
  }
}

