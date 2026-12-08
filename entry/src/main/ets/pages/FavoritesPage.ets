import { Theme as T } from '../common/constants/Theme';
/*
 * Favorites Page - Display user's favorite products
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { FavoritesManager, IFavorite } from '../common/utils/FavoritesManager';
import { UserManager } from '../common/utils/UserManager';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import ProductItem from '../viewmodel/ProductItem';

@Entry
@Component
struct FavoritesPage {
  @StorageProp('careMode') careMode: boolean = false;
  @State favorites: IFavorite[] = [];
  @State currentUsername: string = '';
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      await this.loadFavorites();
    }
  }

  async loadFavorites(): Promise<void> {
    this.favorites = await FavoritesManager.getFavoritesByUsername(this.currentUsername);
    console.log('Loaded favorites:', this.favorites.length);
  }

  async handleRemoveFavorite(productId: string): Promise<void> {
    const success = await FavoritesManager.removeFavorite(productId, this.currentUsername);
    if (success) {
      await this.loadFavorites();
    }
  }

  handleProductClick(productId: string): void {
    // Find the product from waterFlowData
    const product = waterFlowData.find(item => item.id === productId);

    if (product) {
      router.pushUrl({
        url: 'pages/ProductDetailPage',
        params: { product }
      });
    } else {
      console.error('Product not found:', productId);
    }
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  private resolveImage(img: string): Resource | string {
    // Favorites may store Resource serialized as JSON string; try to parse back.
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

  private getProduct(id: string) {
    return waterFlowData.find(item => item.id === id);
  }

  build() {
    Column() {
      // Navigation Bar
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

          Text('我的收藏')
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

      // Favorites List
      if (this.favorites.length > 0) {
        List() {
          ForEach(this.favorites, (favorite: IFavorite) => {
            ListItem() {
              Column() {
                // Clickable product area
                Row() {
                  Image(this.getProduct(favorite.productId)?.image_url || this.resolveImage(favorite.imageUrl))
                    .width(90)
                    .height(90)
                    .objectFit(ImageFit.Contain)
                    .borderRadius(8)
                    .backgroundColor(T.photo)

                  Column() {
                    Text(this.getProduct(favorite.productId)?.name || favorite.productName)
                      .fontSize(T.font(15, this.careMode))
                      .fontWeight(FontWeight.Bold)
                      .fontColor(T.text)
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    Text(this.getProduct(favorite.productId)?.price || favorite.price)
                      .fontSize(T.font(18, this.careMode))
                      .fontColor(T.accent)
                      .fontWeight(FontWeight.Bold)
                      .margin({ top: 8 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 12, right: 12 })
                }
                .width(Const.FULL_WIDTH)
                .onClick(() => {
                  this.handleProductClick(favorite.productId);
                })

                // Remove favorite button
                Row() {
                  Text('取消收藏')
                    .fontSize(T.font(13, this.careMode))
                    .fontColor(T.accent)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .backgroundColor(T.accentSoft)
                    .borderRadius(12)
                    .onClick(() => {
                      this.handleRemoveFavorite(favorite.productId);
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
              .shadow({ color: T.shadow, radius: 10, offsetY: 6 })
              .margin({ bottom: 14, left: 16, right: 16 })
            }
          }, (favorite: IFavorite) => favorite.productId + favorite.timestamp)
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .margin({ top: 12 })
      } else {
        Column() {
          Image($r('app.media.ic_favorite'))
            .width(90)
            .height(90)
            .fillColor(T.accent)
            .opacity(0.2)
            .margin({ bottom: 16 })

          Text('暂无收藏')
            .fontSize(T.font(16, this.careMode))
            .fontColor(T.muted)
            .margin({ bottom: 8 })

          Text('去逛逛，收藏心动好物吧～')
            .fontSize(T.font(14, this.careMode))
            .fontColor('#AAAAAA')
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}
