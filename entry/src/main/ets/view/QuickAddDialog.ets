import ProductItem from '../viewmodel/ProductItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { hasValidProductOptions } from '../viewmodel/ProductCardPresentation';
import { CartManager } from '../common/utils/CartManager';
import { UserManager } from '../common/utils/UserManager';
import { Theme as T } from '../common/constants/Theme';
import { CatalogManager } from '../common/utils/CatalogManager';

@CustomDialog
export default struct QuickAddDialog {
  controller: CustomDialogController;
  item: ProductItem = waterFlowData[0];
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State private selectedColor: string = '';
  @State private selectedCapacity: string = '';
  @State private quantity: number = 1;
  @State private saving: boolean = false;

  aboutToAppear(): void {
    const colors = this.item.colors || [];
    const capacities = this.item.capacities || [];
    this.selectedColor = colors.length > 1 ? '' : (colors[0] || '默认');
    this.selectedCapacity = capacities.length > 1 ? '' : (capacities[0] || '默认');
  }

  private selectionHint(): string {
    if (!this.selectedColor && !this.selectedCapacity) return '请选择颜色和规格';
    if (!this.selectedColor) return '请选择颜色';
    if (!this.selectedCapacity) return this.item.categoryId === 8 ? '请选择尺码' : '请选择规格';
    return [this.selectedColor, this.selectedCapacity].filter((value: string) => value !== '默认').join(' · ');
  }

  private displayPrice(): string {
    return CatalogManager.priceFor(this.item, this.selectedColor, this.selectedCapacity);
  }

  private async confirm(): Promise<void> {
    if (this.saving || !hasValidProductOptions(this.item, this.selectedColor, this.selectedCapacity)) return;
    this.saving = true;
    try {
      const user = await UserManager.getCurrentUser();
      if (!user?.username) {
        this.getUIContext().getPromptAction().showToast({ message: '登录后可加入购物车' });
        return;
      }
      const saved = await CartManager.addToCart(this.item, this.quantity, this.selectedColor, this.selectedCapacity);
      this.getUIContext().getPromptAction().showToast({ message: saved ? '已加入购物车' : '加入失败，请重试' });
      if (saved) this.controller.close();
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '加入失败，请重试' });
    } finally {
      this.saving = false;
    }
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Text('选择规格').fontSize(this.careMode ? 25 : 19).fontWeight(FontWeight.Bold).fontColor(T.text)
        Blank()
        Button('×', { type: ButtonType.Circle }).width(44).height(44).fontSize(26).padding(0)
          .fontColor(T.muted).backgroundColor(T.background).accessibilityText('关闭规格选择')
          .enabled(!this.saving).onClick(() => this.controller.close())
      }.width('100%')
      Scroll() {
        Column({ space: 12 }) {
          Row({ space: 14 }) {
            Image(this.item.image_url).width(82).height(82).objectFit(ImageFit.Contain)
              .padding(6).borderRadius(10).backgroundColor(T.photo)
            Column({ space: 5 }) {
              Text(this.item.name).fontSize(this.careMode ? 21 : 15).fontColor(T.text).maxLines(2)
                .width('100%').textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.displayPrice()).fontSize(this.careMode ? 30 : 24).fontWeight(FontWeight.Bold).fontColor(T.accent)
                .width('100%')
              Text(this.selectionHint()).fontSize(this.careMode ? 18 : 12).fontColor(T.muted).width('100%')
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }.width('100%').alignItems(VerticalAlign.Top).margin({ bottom: 4 })
          if (this.item.colors && this.item.colors.length > 0) {
            Text('颜色').fontSize(this.careMode ? 21 : 14).fontWeight(FontWeight.Medium).fontColor(T.text).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.item.colors, (color: string) => {
                Button(color, { type: ButtonType.Normal }).fontSize(this.careMode ? 19 : 14).constraintSize({ minHeight: 44 })
                  .accessibilityText(color + (this.selectedColor === color ? '，已选中' : '，未选择'))
                  .fontColor(this.selectedColor === color ? T.accent : T.text)
                  .backgroundColor(this.selectedColor === color ? T.accentSoft : T.background)
                  .border({ width: 1, color: this.selectedColor === color ? T.accent : T.border, radius: 8 })
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 }).margin({ right: 8, bottom: 10 })
                  .enabled(!this.saving).onClick(() => this.selectedColor = color)
              }, (color: string) => color)
            }.width('100%')
          }
          if (this.item.capacities && this.item.capacities.length > 0) {
            Text(this.item.categoryId === 8 ? '尺码' : '规格')
              .fontSize(this.careMode ? 21 : 14).fontWeight(FontWeight.Medium).fontColor(T.text).width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.item.capacities, (capacity: string) => {
                Button(capacity, { type: ButtonType.Normal }).fontSize(this.careMode ? 19 : 14).constraintSize({ minHeight: 44 })
                  .accessibilityText(capacity + (this.selectedCapacity === capacity ? '，已选中' : '，未选择'))
                  .fontColor(this.selectedCapacity === capacity ? T.accent : T.text)
                  .backgroundColor(this.selectedCapacity === capacity ? T.accentSoft : T.background)
                  .border({ width: 1, color: this.selectedCapacity === capacity ? T.accent : T.border, radius: 8 })
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 }).margin({ right: 8, bottom: 10 })
                  .enabled(!this.saving).onClick(() => this.selectedCapacity = capacity)
              }, (capacity: string) => capacity)
            }.width('100%')
          }
          Row() {
            Text('数量').fontSize(this.careMode ? 21 : 14).fontWeight(FontWeight.Medium).fontColor(T.text)
            Blank()
            Button('−', { type: ButtonType.Normal }).width(48).height(48).fontSize(24).padding(0)
              .backgroundColor(T.background).fontColor(T.text).borderRadius(8).accessibilityText('减少数量')
              .enabled(this.quantity > 1 && !this.saving).onClick(() => this.quantity -= 1)
            Text(this.quantity.toString()).fontSize(this.careMode ? 22 : 17).fontColor(T.text).width(48).textAlign(TextAlign.Center)
            Button('+', { type: ButtonType.Normal }).width(48).height(48).fontSize(24).padding(0)
              .backgroundColor(T.background).fontColor(T.text).borderRadius(8).accessibilityText('增加数量')
              .enabled(this.quantity < 99 && !this.saving).onClick(() => this.quantity += 1)
          }.width('100%').margin({ top: 4, bottom: 8 })
        }.width('100%')
      }.layoutWeight(1).width('100%').scrollBar(BarState.Off)
      Button(this.saving ? '正在加入…' : '加入购物车').width('100%').height(52)
        .fontSize(this.careMode ? 21 : 17).fontWeight(FontWeight.Medium).fontColor(T.white).backgroundColor(T.accent).borderRadius(26)
        .enabled(!this.saving && hasValidProductOptions(this.item, this.selectedColor, this.selectedCapacity))
        .onClick(() => this.confirm())
    }.width('100%').height(this.careMode ? '82%' : '68%')
      .padding({ left: 20, right: 20, top: 16, bottom: this.getUIContext().px2vp(this.bottomInset) + 16 })
      .backgroundColor(T.white).borderRadius({ topLeft: 22, topRight: 22 })
  }
}
