import ProductItem from '../viewmodel/ProductItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { UserManager } from '../common/utils/UserManager';
import { Theme as T } from '../common/constants/Theme';

@Component
export default struct FlowItemComponent {
  item: ProductItem = waterFlowData[0];
  @Prop compact: boolean = false;
  @State isFavorited: boolean = false;
  @State currentUsername: string = '';
  @StorageProp('favoriteUpdateTrigger') @Watch('checkStatus') trigger: number = 0;

  async aboutToAppear(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    this.currentUsername = user?.username || '';
    this.checkStatus();
  }

  checkStatus(): void {
    this.isFavorited = this.item.id ? FavoritesManager.isFavoritedSync(this.item.id) : false;
  }

  async toggleFavorite(): Promise<void> {
    if (!this.currentUsername || !this.item.id) {
      this.getUIContext().getPromptAction().showToast({ message: '登录后可收藏好物' });
      return;
    }
    const success = this.isFavorited ?
      await FavoritesManager.removeFavorite(this.item.id, this.currentUsername) :
      await FavoritesManager.addFavorite(this.item.id, this.item.name, this.item.price,
        JSON.stringify(this.item.image_url), this.currentUsername);
    if (success) {
      this.checkStatus();
    }
  }

  private priceWhole(): string { return this.item.price.replace('¥', '').split('.')[0]; }

  private priceFraction(): string {
    const parts = this.item.price.replace('¥', '').split('.');
    return parts.length > 1 ? '.' + parts[1] : '';
  }

  @Builder
  private favoriteButton() {
    Image(this.isFavorited ? $r('app.media.orange_heart_filled') : $r('app.media.orange_heart_outline'))
      .width(28).height(28).padding(6).backgroundColor(T.white).borderRadius(14)
      .accessibilityText(this.isFavorited ? '取消收藏' : '收藏商品')
      .onClick(() => this.toggleFavorite())
  }

  @Builder
  private productInfo() {
    Column({ space: 4 }) {
      Text(this.item.name).fontSize(14).fontWeight(FontWeight.Medium).fontColor(T.text).lineHeight(20)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      if (this.item.discount) {
        Text(this.item.discount).fontSize(11).fontColor(T.muted).lineHeight(16)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      }
      if (this.item.promotion) {
        Text(this.item.promotion).fontSize(10).fontColor(T.accent).backgroundColor(T.accentSoft)
          .padding({ left: 4, right: 4, top: 2, bottom: 2 }).borderRadius(3)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      Row({ space: 5 }) {
        Text() {
          Span('¥').fontSize(12)
          Span(this.priceWhole()).fontSize(23)
          Span(this.priceFraction()).fontSize(15)
        }.fontWeight(FontWeight.Bold).fontColor(T.accent)
        if (this.item.originalPrice &&
          parseFloat(this.item.originalPrice.replace('¥', '')) > parseFloat(this.item.price.replace('¥', ''))) {
          Text(this.item.originalPrice).fontSize(10).fontColor(T.subtle)
            .decoration({ type: TextDecorationType.LineThrough }).maxLines(1)
        }
      }.width('100%').alignItems(VerticalAlign.Bottom).margin({ top: 3 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    if (this.compact) {
      Row({ space: 11 }) {
        Image(this.item.image_url).width(102).height(116).objectFit(ImageFit.Contain).padding(8)
          .backgroundColor(T.photo).borderRadius(8)
        Column() { this.productInfo() }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        this.favoriteButton()
      }.width('100%').padding(10).alignItems(VerticalAlign.Top)
        .borderRadius(10).backgroundColor(T.white)
    } else {
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.item.image_url).width('100%').aspectRatio(this.item.cardAspectRatio || 1)
            .objectFit(ImageFit.Contain).padding(8)
          Row() { this.favoriteButton() }.margin(7)
        }.width('100%').backgroundColor(T.photo)
        Column() { this.productInfo() }.padding({ left: 9, right: 9, top: 9, bottom: 10 }).width('100%')
      }.width('100%').borderRadius(10).backgroundColor(T.white).clip(true)
    }
  }
}
