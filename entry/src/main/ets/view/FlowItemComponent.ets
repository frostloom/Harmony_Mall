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
  @StorageProp('favoriteUpdateTrigger') @Watch('checkStatus') trigger: number = 0;
  private optionController: CustomDialogController = new CustomDialogController({
    builder: QuickAddDialog({ item: this.item }),
    alignment: DialogAlignment.Bottom, customStyle: true, autoCancel: true
  });

  aboutToAppear(): void { this.checkStatus(); }

  checkStatus(): void {
    this.isFavorited = this.item.id ? FavoritesManager.isFavoritedSync(this.item.id) : false;
  }

  async toggleFavorite(): Promise<void> {
    const user = await UserManager.getCurrentUser();
    if (!user?.username || !this.item.id) {
      this.getUIContext().getPromptAction().showToast({ message: '登录后可收藏好物' });
      return;
    }
    const success = this.isFavorited ?
      await FavoritesManager.removeFavorite(this.item.id, user.username) :
      await FavoritesManager.addFavorite(this.item.id, this.item.name, this.item.price,
        JSON.stringify(this.item.image_url), user.username);
    if (success) this.checkStatus();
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
    }.width(30).height(30).backgroundColor(T.white)
      .accessibilityText((this.isFavorited ? '取消收藏 ' : '收藏商品 ') + this.item.name)
      .onClick(() => this.toggleFavorite())
  }

  @Builder
  private productInfo() {
    Column({ space: 3 }) {
      Column({ space: 3 }) {
        Text(this.item.name).fontSize(13).fontWeight(FontWeight.Medium).fontColor(T.text).lineHeight(18)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if (productSubtitle(this.item)) {
          Text(productSubtitle(this.item)).fontSize(11).fontColor(T.muted).lineHeight(15)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        }
        if (productTags(this.item).length > 0) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(productTags(this.item), (tag: ProductTag) => {
              Text(tag.text).fontSize(10).fontColor(this.tagColor(tag)).lineHeight(14)
                .backgroundColor(this.tagBackground(tag)).borderRadius(3)
                .border({ width: tag.kind === 'offer' ? 0.5 : 0, color: '#ECC7B7' })
                .padding({ left: tag.kind === 'feature' ? 0 : 4, right: tag.kind === 'feature' ? 0 : 4, top: 1, bottom: 1 })
                .margin({ right: 5, bottom: 2 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }, (tag: ProductTag) => tag.kind + ':' + tag.text)
          }.width('100%')
        }
      }.width('100%').alignItems(HorizontalAlign.Start).onClick(() => this.onOpen())
      Row({ space: 4 }) {
        Column({ space: 1 }) {
          Text() {
            Span('¥').fontSize(12)
            Span(this.priceWhole()).fontSize(22)
            Span(this.priceFraction()).fontSize(15)
          }.fontWeight(FontWeight.Bold).fontColor(T.accent).maxLines(1)
          if (this.item.originalPrice &&
            parseFloat(this.item.originalPrice.replace('¥', '')) > parseFloat(this.item.price.replace('¥', ''))) {
            Text(this.item.originalPrice).fontSize(10).fontColor(T.subtle)
              .decoration({ type: TextDecorationType.LineThrough }).maxLines(1)
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start).onClick(() => this.onOpen())
        Button({ type: ButtonType.Circle }) {
          if (this.adding) {
            LoadingProgress().width(18).height(18).color(T.accent)
          } else {
            Text('+').fontSize(25).fontWeight(FontWeight.Normal).fontColor(T.accent)
          }
        }.width(32).height(32).backgroundColor(T.accentSoft)
          .accessibilityText('加入购物车 ' + this.item.name).enabled(!this.adding).onClick(() => this.quickAdd())
      }.width('100%').alignItems(VerticalAlign.Center).margin({ top: 1 })
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    if (this.compact) {
      Row({ space: 11 }) {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.item.image_url).width(88).height(104).objectFit(ImageFit.Contain).padding(8)
            .backgroundColor(T.photo).borderRadius(8).onClick(() => this.onOpen())
          this.favoriteButton()
        }.width(88)
        Column() { this.productInfo() }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').padding(10).alignItems(VerticalAlign.Top)
        .borderRadius(10).backgroundColor(T.white)
    } else {
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.item.image_url).width('100%').aspectRatio((this.item.cardAspectRatio || 1) * 1.28)
            .objectFit(ImageFit.Contain).padding(10).onClick(() => this.onOpen())
          Row() { this.favoriteButton() }.margin(5)
        }.width('100%').backgroundColor(T.photo)
        Column() { this.productInfo() }.padding({ left: 8, right: 8, top: 7, bottom: 7 }).width('100%')
      }.width('100%').borderRadius(10).backgroundColor(T.white).clip(true)
    }
  }
}
