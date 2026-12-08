import ProductItem from '../viewmodel/ProductItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { UserManager } from '../common/utils/UserManager';
import { Theme as T } from '../common/constants/Theme';

@Component
export default struct FlowItemComponent {
  item: ProductItem = waterFlowData[0];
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

  build() {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(this.item.image_url).width('100%').aspectRatio(1).objectFit(ImageFit.Contain).padding(16)
        Image(this.isFavorited ? $r('app.media.ic_favorite') : $r('app.media.orange_ic_favorite'))
          .width(32).height(32).padding(7).backgroundColor(T.white).borderRadius(18)
          .fillColor(this.isFavorited ? T.accent : T.subtle).margin(8)
          .accessibilityText(this.isFavorited ? '取消收藏' : '收藏商品')
          .onClick(() => this.toggleFavorite())
      }.width('100%').backgroundColor(T.photo)
      Column({ space: 5 }) {
        Text(this.item.name).fontSize(14).fontWeight(FontWeight.Medium).fontColor(T.text)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').height(40)
        Text(this.item.discount || '精选好物 · 品质日常').fontSize(11).fontColor(T.muted)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Row({ space: 4 }) {
          if (this.item.promotion) {
            Text(this.item.promotion).fontSize(10).fontColor(T.accent).backgroundColor(T.accentSoft)
              .padding({ left: 5, right: 5, top: 2, bottom: 2 }).borderRadius(3).maxLines(1)
          }
          Text('精选').fontSize(10).fontColor(T.muted)
        }.width('100%').height(20)
        Row({ space: 1 }) {
          Text('¥').fontSize(14).fontWeight(FontWeight.Bold).fontColor(T.accent)
          Text(this.item.price.replace('¥', '')).fontSize(25).fontWeight(FontWeight.Bold).fontColor(T.accent)
        }.alignItems(VerticalAlign.Bottom).width('100%').height(30)
      }.padding(10).width('100%').alignItems(HorizontalAlign.Start)
    }.width('100%').borderRadius(12).backgroundColor(T.white).clip(true)
  }
}
