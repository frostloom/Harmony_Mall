import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { AiApi, AiProduct, AiWorkspace } from '../common/network/AiApi';
import { formatYuan } from '../common/utils/CatalogManager';
import { CartManager } from '../common/utils/CartManager';
import { IProductItem } from '../viewmodel/ProductItem';

/**
 * AI 权益商城: sells my-market AI token credit and month-card products
 * (also listed in the main catalog feed) and routes checkout with the
 * buyer's personal AI workspace as beneficiary.
 */
@Entry
@Component
struct AiProductsPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State products: AiProduct[] = [];
  @State loading: boolean = true;
  @State error: string = '';
  @State buyingId: number = 0;
  @State workspaceName: string = '';
  private workspaceId: number = 0;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      const list = await AiApi.entitlementProducts();
      this.products = list;
      try {
        const workspaces = await AiApi.workspaces();
        this.pickWorkspace(workspaces);
      } catch (_) {
        this.pickWorkspace([]);
      }
    } catch (err) {
      this.error = (err as Error).message || 'AI 权益商品暂未加载，请重试';
    } finally {
      this.loading = false;
    }
  }

  private pickWorkspace(workspaces: AiWorkspace[]): void {
    if (workspaces.length === 0) {
      this.workspaceId = 0;
      this.workspaceName = '';
      return;
    }
    let chosen = workspaces[0];
    for (let i = 0; i < workspaces.length; i++) {
      if (workspaces[i].kind === 'PERSONAL') {
        chosen = workspaces[i];
        break;
      }
    }
    this.workspaceId = chosen.workspaceId;
    this.workspaceName = chosen.kind === 'PERSONAL' ? '个人空间' : chosen.name;
  }

  private kindLabel(kind: string): string {
    if (kind === 'SUBSCRIPTION') return '月卡订阅';
    if (kind === 'CREDIT') return 'AI 余额';
    return 'AI 权益';
  }

  private async buyProduct(product: AiProduct): Promise<void> {
    if (this.buyingId !== 0) return;
    this.buyingId = product.productId;
    this.error = '';
    try {
      if (this.workspaceId <= 0) {
        const workspaces = await AiApi.workspaces();
        this.pickWorkspace(workspaces);
      }
      if (this.workspaceId <= 0) {
        this.error = '请先前往 AI 服务开通个人工作空间后再购买';
        return;
      }
      const item: IProductItem = {
        id: 'product_' + product.productId.toString(),
        productId: product.productId,
        skuId: product.skuId,
        image_url: $r('app.media.haowu_brand_mark'),
        name: product.name,
        discount: product.kind === 'SUBSCRIPTION' ? 'AI 月卡订阅' : 'AI Token 充值',
        price: formatYuan(product.priceCents),
        promotion: 'AI 服务',
        bonus_points: '',
        categoryId: 2,
        description: product.spec || product.description,
        colors: ['默认'],
        capacities: ['默认'],
        rawPriceCents: product.priceCents,
        entitlementKind: product.kind
      };
      const added = await CartManager.addToCart(item, 1, '默认', '默认');
      if (!added) {
        this.error = '加入购物车失败，请稍后重试';
        return;
      }
      AppStorage.setOrCreate('checkoutWorkspaceId', this.workspaceId);
      this.getUIContext().getPromptAction().showToast({ message: '已加入购物车，去结算' });
      await router.pushUrl({ url: 'pages/MainPage', params: { tabIndex: 3 } });
    } catch (err) {
      this.error = (err as Error).message || '购买失败，请重试';
    } finally {
      this.buyingId = 0;
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Row({ space: 6 }) {
          Text('AI 权益').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
          Text('官方直售').fontSize(this.careMode ? 14 : 10).fontColor(T.accent)
            .padding({ left: 7, right: 7, top: 2, bottom: 2 }).backgroundColor(T.accentSoft).borderRadius(8)
        }.alignItems(VerticalAlign.Center)
        if (!this.careMode) {
          Text('Token 充值 · 月卡订阅 · 自动发放到 AI 空间').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('AI 服务', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 12)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10).padding({ left: 10, right: 10 })
        .onClick(() => router.pushUrl({ url: 'pages/AiTokenPage' }))
    }.width('100%').padding({ left: 8, right: 12, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private hero() {
    Column({ space: 10 }) {
      Text('AI 权益商品').fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(T.white)
      Text('像买好物一样购买 AI Token 与月卡；下单后自动发放到你的 AI 个人空间，可随时在 AI 服务查看余额、套餐和密钥。')
        .fontSize(this.careMode ? 17 : 13).fontColor('#FFE8DB').width('100%').lineHeight(this.careMode ? 26 : 20)
      if (this.workspaceId > 0) {
        Text('发放到：' + (this.workspaceName.length > 0 ? this.workspaceName : '个人空间'))
          .fontSize(this.careMode ? 15 : 11).fontColor(T.heroText).padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor(T.white).borderRadius(10)
      }
      Row({ space: 8 }) {
        Button('管理 AI 服务', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
          .fontColor(T.heroText).backgroundColor(T.white).borderRadius(12).padding({ left: 12, right: 12 })
          .onClick(() => router.pushUrl({ url: 'pages/AiTokenPage' }))
        Button('小奶客服', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
          .fontColor(T.white).backgroundColor('#44FFFFFF').borderRadius(12).padding({ left: 12, right: 12 })
          .onClick(() => { AppStorage.setOrCreate('aiAssistantOpen', true); })
      }.width('100%')
    }.width('100%').padding(16).alignItems(HorizontalAlign.Start).borderRadius(18)
      .linearGradient({ angle: 135, colors: [['#CF461C', 0], ['#E8732D', 1]] })
      .shadow({ color: '#22000000', radius: 16, offsetY: 6 })
  }

  @Builder
  private productCard(product: AiProduct) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Row() {
          Image($r('app.media.haowu_brand_mark')).width(48).height(48).objectFit(ImageFit.Contain)
        }.width(this.careMode ? 76 : 64).height(this.careMode ? 76 : 64).justifyContent(FlexAlign.Center)
          .backgroundColor(T.accentSoft).borderRadius(16)
        Column({ space: 5 }) {
          Text(this.kindLabel(product.kind)).fontSize(this.careMode ? 15 : 11).fontColor(T.accent)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
          Text(product.name).fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(T.text)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          if (product.spec.length > 0) {
            Text(product.spec).fontSize(this.careMode ? 16 : 12).fontColor(T.muted).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          }
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Top)
      if (product.description.length > 0) {
        Text(product.description).fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%')
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).lineHeight(this.careMode ? 24 : 18)
      }
      Row({ space: 8 }) {
        Text(formatYuan(product.priceCents)).fontSize(this.careMode ? 26 : 22).fontWeight(FontWeight.Bold)
          .fontColor(T.accent).layoutWeight(1)
        Button(this.buyingId === product.productId ? '处理中…' : '购买并结算', { type: ButtonType.Normal })
          .height(this.careMode ? 46 : 40).fontSize(this.careMode ? 18 : 14).fontWeight(FontWeight.Medium)
          .fontColor(T.white).backgroundColor(T.accent).borderRadius(12).padding({ left: 16, right: 16 })
          .enabled(this.buyingId === 0).onClick(() => { this.buyProduct(product); })
      }.width('100%').alignItems(VerticalAlign.Center)
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18)
      .border({ width: 0.5, color: '#F0D5C1' })
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载 AI 权益商品…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        List({ space: 12 }) {
          ListItem() { this.hero() }
          if (this.error.length > 0) {
            ListItem() {
              Text(this.error).fontSize(this.careMode ? 17 : 13).fontColor(T.accent).width('100%')
                .padding(12).backgroundColor(T.accentSoft).borderRadius(12)
            }
          }
          ListItem() {
            Row() {
              Text('全部 AI 权益商品').fontSize(this.careMode ? 20 : 16).fontWeight(FontWeight.Bold).fontColor(T.text)
              Blank()
              Text(this.products.length.toString() + ' 件').fontSize(this.careMode ? 16 : 12).fontColor(T.muted)
            }.width('100%').alignItems(VerticalAlign.Center)
          }
          if (this.products.length === 0) {
            ListItem() {
              Column({ space: 12 }) {
                Image($r('app.media.haowu_brand_mark')).width(64).height(64).opacity(0.7).objectFit(ImageFit.Contain)
                Text('暂无可售的 AI 权益商品').fontSize(this.careMode ? 20 : 16).fontColor(T.muted)
                Button('重试').height(42).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
                  .onClick(() => this.load())
              }.width('100%').padding({ top: 36, bottom: 36 }).justifyContent(FlexAlign.Center)
            }
          }
          ForEach(this.products, (product: AiProduct) => {
            ListItem() { this.productCard(product) }
          }, (product: AiProduct) => product.productId.toString() + product.priceCents.toString() + product.kind)
          ListItem() {
            Text('AI 权益属于虚拟服务，购买后自动发放到个人空间；可在「AI 服务」查看余额、订阅、模型和 API 密钥。')
              .fontSize(this.careMode ? 16 : 12).fontColor(T.muted).width('100%').lineHeight(this.careMode ? 24 : 18)
              .padding({ top: 4, bottom: 12 })
          }
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.getUIContext().px2vp(this.bottomInset) })
  }
}
