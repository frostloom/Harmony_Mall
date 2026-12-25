import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { IProductItem } from '../viewmodel/ProductItem';
import { AiChatPanel } from '../view/AiChatPanel';

@Entry
@Component
struct AiServicePage {
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;

  build() {
    Column() {
      AiChatPanel({
        compact: false,
        showHeader: true,
        showFullAction: false,
        headerTopInset: this.topInset,
        extraLabel: 'AI 服务',
        onExtra: () => { router.pushUrl({ url: 'pages/AiTokenPage' }); },
        onClose: () => { router.back(); },
        onOpenProduct: (item: IProductItem) => {
          router.pushUrl({ url: 'pages/ProductDetailPage', params: { product: item } });
        }
      })
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.getUIContext().px2vp(this.bottomInset) })
  }
}
