import { Theme as T } from '../common/constants/Theme';
/*
 * Footprint Page - Display user's browsing history
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { FootprintManager, IFootprint } from '../common/utils/FootprintManager';
import { UserManager } from '../common/utils/UserManager';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import promptAction from '@ohos.promptAction';

@Entry
@Component
struct FootprintPage {
  @State footprintList: IFootprint[] = [];
  @State currentUsername: string = '';
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      await this.loadData();
    }
  }

  async loadData(): Promise<void> {
    const data = await FootprintManager.getFootprintsByUsername(this.currentUsername);
    this.footprintList = data;
    console.log('FootprintPage: Loaded data count:', this.footprintList.length);
  }

  async deleteItem(productId: string): Promise<void> {
    // 先更新本地数组
    this.footprintList = this.footprintList.filter(item => item.productId !== productId);
    promptAction.showToast({ message: '已删除' });
    // 后台删除存储
    await FootprintManager.removeFootprint(productId, this.currentUsername);
  }

  async clearAll(): Promise<void> {
    if (this.footprintList.length === 0) {
      promptAction.showToast({ message: '暂无足迹' });
      return;
    }
    // 先清空本地数组
    this.footprintList = [];
    promptAction.showToast({ message: '已清空足迹' });
    // 后台清空存储
    await FootprintManager.clearFootprints(this.currentUsername);
  }

  goToProduct(productId: string): void {
    const product = waterFlowData.find(item => item.id === productId);
    if (product) {
      router.pushUrl({
        url: 'pages/ProductDetailPage',
        params: { product }
      });
    } else {
      promptAction.showToast({ message: '商品信息不存在' });
    }
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  private parseImage(img: string): Resource | string {
    if (!img) {
      return '';
    }
    try {
      const parsed: Resource = JSON.parse(img) as Resource;
      return parsed;
    } catch (e) {
      return img;
    }
  }

  private getTimeText(timestamp: number): string {
    const now = Date.now();
    const diff = now - timestamp;
    const minute = 60 * 1000;
    const hour = 60 * minute;
    const day = 24 * hour;

    if (diff < minute) {
      return '刚刚';
    } else if (diff < hour) {
      return `${Math.floor(diff / minute)}分钟前`;
    } else if (diff < day) {
      return `${Math.floor(diff / hour)}小时前`;
    } else if (diff < 7 * day) {
      return `${Math.floor(diff / day)}天前`;
    } else {
      const date = new Date(timestamp);
      return `${date.getMonth() + 1}月${date.getDate()}日`;
    }
  }

  @Builder
  buildNavBar() {
    Column() {
      Blank().height(this.getSafeTop() + 4)
      Row() {
        Text('←')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
          .margin({ left: 8 })

        Text('我的足迹')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
          .layoutWeight(1)
          .margin({ left: 8 })

        Text('清空')
          .fontSize(14)
          .fontColor(T.accent)
          .padding({ left: 12, right: 16 })
          .onClick(() => {
            this.clearAll();
          })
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
        [T.background, 0],
        [T.background, 1]
      ]
    })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }

  @Builder
  buildEmptyView() {
    Column() {
      Text('👣')
        .fontSize(60)
        .opacity(0.2)
        .margin({ bottom: 16 })

      Text('暂无足迹')
        .fontSize(16)
        .fontColor(T.subtle)
        .margin({ bottom: 8 })

      Text('去逛逛，发现好物吧～')
        .fontSize(14)
        .fontColor('#AAAAAA')
    }
    .width(Const.FULL_WIDTH)
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  private getProduct(id: string) {
    return waterFlowData.find(item => item.id === id);
  }

  @Builder
  buildItemCard(item: IFootprint) {
    Column() {
      Row() {
        Image(this.getProduct(item.productId)?.image_url || this.parseImage(item.imageUrl))
          .width(90)
          .height(90)
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
          .backgroundColor(T.background)

        Column() {
          Text(this.getProduct(item.productId)?.name || item.productName)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(this.getProduct(item.productId)?.price || item.price)
            .fontSize(18)
            .fontColor(T.accent)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 8 })

          Text(`浏览于 ${this.getTimeText(item.timestamp)}`)
            .fontSize(12)
            .fontColor(T.subtle)
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12, right: 12 })
      }
      .width(Const.FULL_WIDTH)
      .onClick(() => {
        this.goToProduct(item.productId);
      })

      Row() {
        Text('删除记录')
          .fontSize(13)
          .fontColor(T.accent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor(T.accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.deleteItem(item.productId);
          })
      }
      .width(Const.FULL_WIDTH)
      .justifyContent(FlexAlign.End)
      .padding({ right: 12 })
      .margin({ top: 12 })
    }
    .width(Const.FULL_WIDTH)
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
    .margin({ bottom: 14, left: 16, right: 16 })
  }

  build() {
    Column() {
      this.buildNavBar()

      if (this.footprintList.length > 0) {
        List() {
          ForEach(this.footprintList, (item: IFootprint) => {
            ListItem() {
              this.buildItemCard(item)
            }
          }, (item: IFootprint) => item.productId + '_' + item.timestamp.toString())
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .margin({ top: 12 })
      } else {
        this.buildEmptyView()
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}
