import ProductItem, { ProductTag } from '../viewmodel/ProductItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { needsProductOptions, productSubtitle, productTags } from '../viewmodel/ProductCardPresentation';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { UserManager } from '../common/utils/UserManager';
import { CartManager } from '../common/utils/CartManager';
import { Theme as T } from '../common/constants/Theme';
import QuickAddDialog from './QuickAddDialog';

@Component
export default struct FlowItemComponent {
  item: ProductItem = waterFlowData[0];
  @Prop compact: boolean = false;
  onOpen: () => void = () => {};
  @State isFavorited: boolean = false;
  @State private adding: boolean = false;
  @State private favoriteSaving: boolean = false;
  @StorageProp('careMode') careMode: boolean = false;
  @State private added: boolean = false;
  private addedTimer: number = -1;
  @StorageProp('favoriteUpdateTrigger') @Watch('checkStatus') trigger: number = 0;
  private optionController: CustomDialogController = new CustomDialogController({
    builder: QuickAddDialog({ item: this.item, onAdded: () => this.showAdded() }),
    alignment: DialogAlignment.Bottom, customStyle: true, autoCancel: true
  });

  aboutToAppear(): void { this.checkStatus(); }
  aboutToDisappear(): void { if (this.addedTimer >= 0) clearTimeout(this.addedTimer); }

  private showAdded(): void {
    this.added = true;
    if (this.addedTimer >= 0) clearTimeout(this.addedTimer);
    this.addedTimer = setTimeout(() => { this.added = false; this.addedTimer = -1; }, 1600);
  }

  checkStatus(): void {
    this.isFavorited = this.item.id ? FavoritesManager.isFavoritedSync(this.item.id) : false;
  }

  async toggleFavorite(): Promise<void> {
    if (this.favoriteSaving) return;
    this.favoriteSaving = true;
    try {
      const user = await UserManager.getCurrentUser();
      if (!user?.username || !this.item.id) {
        this.getUIContext().getPromptAction().showToast({ message: '登录后可收藏好物' });
        return;
      }
      const success = this.isFavorited ?
        await FavoritesManager.removeFavorite(this.item.id, user.username) :
        await FavoritesManager.addFavorite(this.item.id, this.item.name, this.item.price,
          JSON.stringify(this.item.image_url), user.username);
      if (success) {
        this.checkStatus();
        this.getUIContext().getPromptAction().showToast({ message: this.isFavorited ? '已收藏，可在我的收藏查看' : '已取消收藏' });
      } else this.getUIContext().getPromptAction().showToast({ message: '收藏保存失败，请重试' });
    } catch (_) { this.getUIContext().getPromptAction().showToast({ message: '收藏保存失败，请重试' }); }
    finally { this.favoriteSaving = false; }
  }

  private async quickAdd(): Promise<void> {
    if (this.adding) return;
    this.adding = true;
    try {
      const user = await UserManager.getCurrentUser();
      if (!user?.username) {
        this.getUIContext().getPromptAction().showToast({ message: '登录后可加入购物车' });
        return;
      }
      if (needsProductOptions(this.item)) {
        this.optionController.open();
      } else {
        const saved = await CartManager.addToCart(this.item, 1,
          this.item.colors?.[0] || '默认', this.item.capacities?.[0] || '默认');
        this.getUIContext().getPromptAction().showToast({ message: saved ? '已加入购物车' : '加入失败，请重试' });
        if (saved) this.showAdded();
      }
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '加入失败，请重试' });
    } finally {
      this.adding = false;
    }
  }

  private priceWhole(): string { return this.item.price.replace('¥', '').split('.')[0]; }

  private priceFraction(): string {
    const parts = this.item.price.replace('¥', '').split('.');
    return parts.length > 1 ? '.' + parts[1] : '';
  }

  private tagColor(tag: ProductTag): string {
    if (tag.kind === 'offer') return T.accent;
    if (tag.kind === 'new') return '#3E6C52';
    if (tag.kind === 'feature') return '#896638';
    return T.muted;
  }

  private tagBackground(tag: ProductTag): string {
    if (tag.kind === 'new') return '#EDF4ED';
    if (tag.kind === 'spec') return T.background;
    return '#00000000';
  }

  @Builder
  private favoriteButton() {
    Button({ type: ButtonType.Circle }) {
      Image(this.isFavorited ? $r('app.media.orange_heart_filled') : $r('app.media.orange_heart_outline'))
        .width(18).height(18)
    }.width(this.careMode ? 44 : 32).height(this.careMode ? 44 : 32).backgroundColor('#F2FFFFFF')
      .responseRegion({ x: this.careMode ? 0 : -6, y: this.careMode ? 0 : -6, width: 44, height: 44 })
      .accessibilityText((this.isFavorited ? '取消收藏 ' : '收藏商品 ') + this.item.name)
      .onClick(() => this.toggleFavorite())
  }

  @Builder
  private priceBlock() {
    Column({ space: 1 }) {
      Text() {
        Span('¥').fontSize(this.careMode ? 18 : 12)
        Span(this.priceWhole()).fontSize(this.careMode ? 28 : 23)
        Span(this.priceFraction()).fontSize(this.careMode ? 21 : 15)
      }.fontWeight(FontWeight.Bold).fontColor(T.accent).maxLines(1)
      if (this.item.originalPrice &&
        parseFloat(this.item.originalPrice.replace('¥', '')) > parseFloat(this.item.price.replace('¥', ''))) {
        Text(this.item.originalPrice).fontSize(this.careMode ? 15 : 10).fontColor(T.muted)
          .decoration({ type: TextDecorationType.LineThrough }).maxLines(1)
      }
    }.alignItems(HorizontalAlign.Start).onClick(() => this.onOpen())
  }

  @Builder
  private addButton() {
    Button({ type: ButtonType.Capsule }) {
      if (this.adding) {
        LoadingProgress().width(18).height(18).color(T.accent)
      } else {
        Text(this.added ? (this.careMode ? '已加入' : '✓') : (this.careMode ? '加入购物车' : '+'))
          .fontSize(this.careMode ? 18 : 25).fontWeight(FontWeight.Medium).fontColor(this.added ? '#39704E' : T.accent)
      }
    }.width(this.careMode ? '100%' : 36).height(this.careMode ? 48 : 36).padding(0)
      .backgroundColor(this.added ? '#EDF4ED' : T.accentSoft)
      .responseRegion({ x: this.careMode ? 0 : -4, y: this.careMode ? 0 : -4,
        width: this.careMode ? '100%' : 44, height: this.careMode ? 48 : 44 })
      .accessibilityText('加入购物车 ' + this.item.name).enabled(!this.adding).onClick(() => this.quickAdd())
  }

  @Builder
  private productInfo() {
    Column({ space: 3 }) {
      Column({ space: 3 }) {
        Text(this.item.name).fontSize(this.careMode ? 21 : 14).fontWeight(FontWeight.Medium).fontColor(T.text).lineHeight(this.careMode ? 29 : 19)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if (productSubtitle(this.item)) {
          Text(productSubtitle(this.item)).fontSize(this.careMode ? 17 : 11).fontColor(T.muted).lineHeight(this.careMode ? 25 : 16)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        }
        if (productTags(this.item).length > 0) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(productTags(this.item), (tag: ProductTag) => {
              Text(tag.text).fontSize(this.careMode ? 15 : 10).fontColor(this.tagColor(tag)).lineHeight(this.careMode ? 22 : 14)
                .backgroundColor(this.tagBackground(tag)).borderRadius(3)
                .border({ width: tag.kind === 'offer' ? 0.5 : 0, color: '#ECC7B7' })
                .padding({ left: tag.kind === 'feature' ? 0 : 4, right: tag.kind === 'feature' ? 0 : 4, top: 1, bottom: 1 })
                .margin({ right: 5, bottom: 2 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }, (tag: ProductTag) => tag.kind + ':' + tag.text)
          }.width('100%')
        }
      }.width('100%').alignItems(HorizontalAlign.Start).onClick(() => this.onOpen())
      if (this.careMode) {
        Column({ space: 8 }) {
          this.priceBlock()
          this.addButton()
        }.width('100%').alignItems(HorizontalAlign.Start).margin({ top: 4 })
      } else {
        Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
          Column() { this.priceBlock() }.margin({ right: 4, top: 2, bottom: 2 })
          Row() { this.addButton() }.width(36).flexGrow(1).justifyContent(FlexAlign.End)
        }.width('100%').margin({ top: 1 })
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    if (this.compact) {
      Row({ space: 11 }) {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.item.image_url).width(this.careMode ? 100 : 92).height(this.careMode ? 140 : 108).objectFit(ImageFit.Contain).padding(8)
            .backgroundColor(T.photo).borderRadius(12).onClick(() => this.onOpen())
          this.favoriteButton()
        }.width(this.careMode ? 100 : 92)
        Column() { this.productInfo() }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').padding(10).alignItems(VerticalAlign.Top)
        .borderRadius(16).backgroundColor(T.white)
    } else {
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.item.image_url).width('100%').aspectRatio((this.item.cardAspectRatio || 1) * 1.28)
            .objectFit(ImageFit.Contain).padding(10).onClick(() => this.onOpen())
          Row() { this.favoriteButton() }.margin(5)
        }.width('100%').backgroundColor(T.photo)
        Column() { this.productInfo() }.padding({ left: 9, right: 9, top: 8, bottom: 8 }).width('100%')
      }.width('100%').borderRadius(14).backgroundColor(T.white).clip(true)
    }
  }
}
