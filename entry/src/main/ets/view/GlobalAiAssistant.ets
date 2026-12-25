import display from '@ohos.display';
import { Theme as T } from '../common/constants/Theme';
import { IProductItem } from '../viewmodel/ProductItem';
import { AiChatPanel } from './AiChatPanel';

/**
 * Global AI customer service floating entry.
 * Mounted once on the window overlay in EntryAbility so it appears on every page
 * after sign-in (currentUsername is set) and hides on login/splash/logout.
 */
@Component
export struct GlobalAiAssistant {
  @StorageProp('currentUsername') @Watch('onUsernameChanged') currentUsername: string = '';
  @StorageProp('accountMode') accountMode: string = 'customer';
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageProp('keyboardHeight') keyboardHeightPx: number = 0;
  @StorageLink('aiAssistantOpen') aiOpen: boolean = false;
  @State buttonY: number = 0;
  @State startY: number = 0;
  private screenHeight: number = 800;
  private screenWidth: number = 360;

  aboutToAppear(): void {
    try {
      const d = display.getDefaultDisplaySync();
      if (d && d.height > 0) {
        this.screenHeight = this.getUIContext().px2vp(d.height);
      }
      if (d && d.width > 0) {
        this.screenWidth = this.getUIContext().px2vp(d.width);
      }
    } catch (_) {}
    this.buttonY = this.clampY(this.screenHeight * 0.62);
  }

  onUsernameChanged(): void {
    if (this.currentUsername.length === 0) this.aiOpen = false;
  }

  private clampY(value: number): number {
    const top = this.getUIContext().px2vp(this.topInset || 0) + 56;
    const bottom = this.screenHeight - this.getUIContext().px2vp(this.bottomInset || 0) - 150;
    return Math.max(top, Math.min(value, Math.max(top, bottom)));
  }

  private panelTop(): number {
    return this.getUIContext().px2vp(this.topInset || 0) + 36;
  }

  private panelHeight(): number {
    const kb = this.getUIContext().px2vp(this.keyboardHeightPx || 0);
    const available = this.screenHeight - this.panelTop() - kb - (kb > 0 ? 14 : 60);
    return Math.max(300, Math.min(540, available));
  }

  private closeAndOpen(url: string): void {
    this.aiOpen = false;
    this.getUIContext().getRouter().pushUrl({ url: url }).catch(() => {});
  }

  private openProduct(item: IProductItem): void {
    this.aiOpen = false;
    this.getUIContext().getRouter().pushUrl({ url: 'pages/ProductDetailPage', params: { product: item } })
      .catch(() => {});
  }

  build() {
    if (this.currentUsername.length > 0 && this.accountMode !== 'seller') {
      if (this.aiOpen) {
        Stack({ alignContent: Alignment.Top }) {
          Column().width('100%').height('100%').backgroundColor('#66000000')
            .onClick(() => { this.aiOpen = false; })
          Column() {
            AiChatPanel({
              compact: true,
              showHeader: true,
              onClose: () => { this.aiOpen = false; },
              onOpenFull: () => { this.closeAndOpen('pages/AiServicePage'); },
              onOpenProduct: (item: IProductItem) => { this.openProduct(item); }
            })
          }
          .width('94%').height(this.panelHeight())
          .margin({ top: this.panelTop() })
          .borderRadius(20).clip(true).backgroundColor(T.background)
          .shadow({ color: '#33000000', radius: 24, offsetY: 8 })
        }.width('100%').height('100%')
      } else {
        Column({ space: 2 }) {
          Image($r('app.media.haowu_brand_mark')).width(this.careMode ? 34 : 30).height(this.careMode ? 34 : 30)
            .objectFit(ImageFit.Contain).borderRadius(17).backgroundColor(T.white).padding(2)
          Text('小奶客服').fontSize(this.careMode ? 13 : 10).fontColor(T.white).fontWeight(FontWeight.Medium)
            .maxLines(1)
        }
        .width(this.careMode ? 66 : 54).height(this.careMode ? 76 : 64)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .linearGradient({ angle: 145, colors: [['#CF461C', 0], ['#E8732D', 1]] })
        .borderRadius(this.careMode ? 20 : 18)
        .shadow({ color: '#33CF461C', radius: 14, offsetY: 5 })
        .translate({
          x: this.screenWidth / 2 - (this.careMode ? 33 : 27) - 10,
          y: this.buttonY - this.screenHeight / 2 + (this.careMode ? 38 : 32)
        })
        .accessibilityText('打开小奶客服')
        .onClick(() => { this.aiOpen = true; })
        .gesture(
          PanGesture({ direction: PanDirection.Vertical, distance: 4 })
            .onActionStart(() => { this.startY = this.buttonY; })
            .onActionUpdate((event: GestureEvent) => {
              this.buttonY = this.clampY(this.startY + event.offsetY);
            })
            .onActionEnd(() => { this.buttonY = this.clampY(this.buttonY); })
        )
      }
    } else {
      Column().width(0).height(0).hitTestBehavior(HitTestMode.None)
    }
  }
}

@Builder
function globalAiAssistantBuilder() {
  GlobalAiAssistant()
}

export const globalAiAssistantOverlay = wrapBuilder(globalAiAssistantBuilder);
