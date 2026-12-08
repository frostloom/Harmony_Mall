import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { FavoritesManager, IFavorite } from '../common/utils/FavoritesManager';
import { UserManager } from '../common/utils/UserManager';
import { getCatalogueProduct, getCatalogueImage } from '../common/utils/ProductResources';

@Entry
@Component
struct FavoritesPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State favorites: IFavorite[] = [];
  @State username: string = '';
  @State loading: boolean = true;
  @State error: string = '';
  @State removing: string = '';
  @State opening: boolean = false;
  @StorageProp('favoriteUpdateTrigger') @Watch('refreshIfVisible') favoriteRevision: number = 0;
  private request: number = 0;
  private visible: boolean = false;

  onPageShow(): void { this.visible = true; this.load(); }
  onPageHide(): void { this.visible = false; this.request += 1; }
  aboutToDisappear(): void { this.visible = false; this.request += 1; }
  refreshIfVisible(): void { if (this.visible && !this.removing) this.load(); }

  private async load(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const user = await UserManager.getCurrentUser();
      const favorites = user?.username ? await FavoritesManager.getFavoritesByUsername(user.username) : [];
      if (request !== this.request) return;
      this.username = user?.username || '';
      this.favorites = favorites;
    } catch (_) { if (request === this.request) this.error = '收藏暂未加载，请重试'; }
    finally { if (request === this.request) this.loading = false; }
  }

  private async remove(id: string): Promise<void> {
    if (this.removing) return;
    this.removing = id;
    try {
      const saved = await FavoritesManager.removeFavorite(id, this.username);
      if (saved) await this.load();
      this.getUIContext().getPromptAction().showToast({ message: saved ? '已取消收藏' : '取消收藏未保存，请重试' });
    } finally { this.removing = ''; }
  }

  private async open(id: string = ''): Promise<void> {
    if (this.opening) return;
    const product = getCatalogueProduct(id);
    if (id && !product) { this.getUIContext().getPromptAction().showToast({ message: '该商品暂不可用，可以取消收藏' }); return; }
    this.opening = true;
    try {
      if (product) await router.pushUrl({ url: 'pages/ProductDetailPage', params: { product: product } });
      else await router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '' } });
    } catch (_) { this.getUIContext().getPromptAction().showToast({ message: '页面暂未打开，请重试' }); }
    finally { this.opening = false; }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
          .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
        Text('我的收藏').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
        if (!this.loading) Text(this.favorites.length + '件').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
      }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
        .backgroundColor(T.header)
      if (this.loading) {
        Column() { LoadingProgress().width(40).height(40).color(T.accent) }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.error) {
        Column({ space: 16 }) {
          Text(this.error).fontSize(17).fontColor(T.muted)
          Button('重试').onClick(() => this.load())
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (!this.favorites.length) {
        Column({ space: 14 }) {
          Image($r('app.media.orange_heart_outline')).width(68).height(68).objectFit(ImageFit.Contain).opacity(0.65)
          Text('还没有收藏好物').fontSize(this.careMode ? 24 : 19).fontColor(T.text)
          Text('逛到喜欢的，点亮爱心就能找到它').fontSize(this.careMode ? 18 : 14).fontColor(T.muted).textAlign(TextAlign.Center)
          Button('去逛逛').height(48).padding({ left: 28, right: 28 }).fontSize(this.careMode ? 21 : 16)
            .fontColor(T.white).backgroundColor(T.accent).enabled(!this.opening).onClick(() => this.open())
        }.width('100%').layoutWeight(1).padding(20).justifyContent(FlexAlign.Center)
      } else {
        List({ space: 12 }) {
          ForEach(this.favorites, (favorite: IFavorite) => {
            ListItem() {
              Column({ space: 8 }) {
                Button({ type: ButtonType.Normal }) {
                  Row({ space: 12 }) {
                    Image(getCatalogueImage(favorite.productId)).width(this.careMode ? 82 : 86).height(this.careMode ? 100 : 92)
                      .objectFit(ImageFit.Contain).backgroundColor(T.photo).borderRadius(12)
                    Column({ space: 8 }) {
                      Text(getCatalogueProduct(favorite.productId)?.name || favorite.productName).fontSize(this.careMode ? 21 : 16)
                        .fontColor(T.text).fontWeight(FontWeight.Medium).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                      Text(getCatalogueProduct(favorite.productId)?.price || favorite.price).fontSize(this.careMode ? 25 : 21)
                        .fontColor(T.accent).fontWeight(FontWeight.Bold).width('100%')
                    }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  }.width('100%').padding(12)
                }.width('100%').constraintSize({ minHeight: this.careMode ? 124 : 116 }).padding(0)
                  .backgroundColor(Color.Transparent).borderRadius(16).enabled(!this.opening)
                  .onClick(() => this.open(favorite.productId))
                Row() {
                  Blank()
                  Button(this.removing === favorite.productId ? '正在保存…' : '取消收藏', { type: ButtonType.Normal })
                    .height(this.careMode ? 48 : 44).fontSize(this.careMode ? 18 : 14).padding({ left: 14, right: 14 })
                    .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).enabled(!this.removing)
                    .onClick(() => this.remove(favorite.productId))
                }.width('100%').padding({ left: 12, right: 12, bottom: 12 })
              }.width('100%').backgroundColor(T.white).borderRadius(18)
            }
          }, (favorite: IFavorite) => favorite.productId + '_' + favorite.timestamp)
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 12, bottom: 16 }).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background).padding({ bottom: this.getUIContext().px2vp(this.bottomInset) })
  }
}
