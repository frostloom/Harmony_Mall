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
  @State favorites: IFavorite[] = [];
  @State currentUsername: string = '';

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

  build() {
    Column() {
      // Navigation Bar
      Row() {
        Text('←')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
          .margin({ left: 8 })

        Text('我的收藏')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .margin({ left: 8 })
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .backgroundColor($r('app.color.focus_color'))
      .alignItems(VerticalAlign.Center)

      // Favorites List
      if (this.favorites.length > 0) {
        List() {
          ForEach(this.favorites, (favorite: IFavorite) => {
            ListItem() {
              Column() {
                // Clickable product area
                Row() {
                  Image(favorite.imageUrl)
                    .width(80)
                    .height(80)
                    .objectFit(ImageFit.Contain)
                    .borderRadius(8)
                    .backgroundColor('#F5F5F5')

                  Column() {
                    Text(favorite.productName)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#333333')
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    Text(favorite.price)
                      .fontSize(18)
                      .fontColor($r('app.color.focus_color'))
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
                    .fontSize(14)
                    .fontColor('#FF6B6B')
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .border({ width: 1, color: '#FF6B6B', radius: 4 })
                    .onClick(() => {
                      this.handleRemoveFavorite(favorite.productId);
                    })
                }
                .width(Const.FULL_WIDTH)
                .justifyContent(FlexAlign.End)
                .margin({ top: 12 })
              }
              .width(Const.FULL_WIDTH)
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(8)
              .margin({ bottom: 12, left: 16, right: 16 })
            }
          }, (favorite: IFavorite) => favorite.productId + favorite.timestamp)
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .margin({ top: 12 })
      } else {
        Column() {
          Text('暂无收藏')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ top: 100 })
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
      }
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F1F3F5')
  }
}

