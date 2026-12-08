import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { getCatalogueImage } from '../common/utils/ProductResources';
import { CartManager, ICartItemData } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams } from '../common/utils/OrderManager';
import { getAllCoupons } from '../common/utils/CouponManager';
import { checkoutTotals, couponDiscountFor, quantityFromDraft, cartOptionLabel } from '../viewmodel/CheckoutSummary';
import PriceDetailDialog from '../view/PriceDetailDialog';

@Component
struct CartItemView {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('cartSaving') cartSaving: boolean = false;
  @Prop cartId: number = 0;
  @StorageProp('shopping_cart_list') @Watch('syncQuantity') cartList: ICartItemData[] = [];
  @State quantityText: string = '1';
  private editing: boolean = false;

  private item(): ICartItemData | undefined { return this.cartList.find(item => item.cartId === this.cartId); }
  aboutToAppear(): void { this.syncQuantity(); }
  aboutToDisappear(): void { this.endEditing(); }
  syncQuantity(): void { if (!this.editing) this.quantityText = (this.item()?.quantity || 1).toString(); }

  private beginEditing(): void {
    this.editing = true;
    AppStorage.setOrCreate('cartQuantityEditingId', this.cartId);
  }

  private endEditing(): void {
    this.editing = false;
    if (AppStorage.get<number>('cartQuantityEditingId') === this.cartId) AppStorage.setOrCreate('cartQuantityEditingId', 0);
  }

  private async setQuantity(quantity: number): Promise<void> {
    this.endEditing();
    if (this.cartSaving) { this.syncQuantity(); return; }
    const saved = await CartManager.updateQuantity(this.cartId, quantity);
    this.syncQuantity();
    if (!saved) this.getUIContext().getPromptAction().showToast({ message: '数量未保存，请重试' });
  }

  private async commitQuantity(): Promise<void> {
    if (!this.editing) return;
    const previous = this.item()?.quantity || 1;
    await this.setQuantity(quantityFromDraft(this.quantityText, previous));
  }

  private async select(): Promise<void> {
    if (this.cartSaving) return;
    if (!await CartManager.toggleSelection(this.cartId)) {
      this.getUIContext().getPromptAction().showToast({ message: '选择未保存，请重试' });
    }
  }

  @Builder
  private quantityControl() {
    Row({ space: 6 }) {
      Button('−', { type: ButtonType.Normal }).width(this.careMode ? 48 : 40).height(this.careMode ? 48 : 40)
        .padding(0).fontSize(23).fontColor(T.text).backgroundColor(T.background).borderRadius(10)
        .enabled(!this.cartSaving && (this.item()?.quantity || 1) > 1).accessibilityText('减少商品数量')
        .onClick(() => this.setQuantity((this.item()?.quantity || 1) - 1))
      TextInput({ text: this.quantityText }).type(InputType.Number).enterKeyType(EnterKeyType.Done).maxLength(3)
        .fontSize(this.careMode ? 21 : 16).fontColor(T.text).width(this.careMode ? 56 : 46).height(this.careMode ? 48 : 40)
        .textAlign(TextAlign.Center).padding(0).backgroundColor(T.background).borderRadius(10)
        .accessibilityText('商品数量，1至99件').enabled(!this.cartSaving)
        .onFocus(() => this.beginEditing())
        .onChange((value: string) => { this.quantityText = value; this.beginEditing(); })
        .onSubmit(() => { this.commitQuantity(); this.getUIContext().getFocusController().clearFocus(); })
        .onBlur(() => this.commitQuantity())
      Button('+', { type: ButtonType.Normal }).width(this.careMode ? 48 : 40).height(this.careMode ? 48 : 40)
        .padding(0).fontSize(23).fontColor(T.text).backgroundColor(T.background).borderRadius(10)
        .enabled(!this.cartSaving && (this.item()?.quantity || 1) < 99).accessibilityText('增加商品数量')
        .onClick(() => this.setQuantity((this.item()?.quantity || 1) + 1))
    }
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Button({ type: ButtonType.Circle }) {
          Text(this.item()?.isSelected ? '✓' : '').fontSize(17).fontColor(T.white)
        }.width(this.careMode ? 44 : 30).height(this.careMode ? 44 : 30).padding(0)
          .backgroundColor(this.item()?.isSelected ? T.accent : T.white)
          .border({ width: 1.5, color: this.item()?.isSelected ? T.accent : T.border })
          .responseRegion({ x: this.careMode ? 0 : -7, y: this.careMode ? 0 : -7, width: 44, height: 44 })
          .enabled(!this.cartSaving).accessibilityText((this.item()?.isSelected ? '取消选择 ' : '选择 ') + (this.item()?.name || '商品'))
          .onClick(() => this.select())
        Image(getCatalogueImage(this.item()?.id)).width(this.careMode ? 76 : 72).height(this.careMode ? 90 : 82)
          .objectFit(ImageFit.Contain).backgroundColor(T.photo).borderRadius(12)
        Column({ space: 7 }) {
          Text(this.item()?.name || '').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Medium)
            .fontColor(T.text).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          Text(cartOptionLabel(this.item()?.selectedColor || '', this.item()?.selectedCapacity || ''))
            .fontSize(this.careMode ? 17 : 12).fontColor(T.muted).maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Center)
      if (this.careMode) {
        Text(this.item()?.price || '').fontSize(26).fontWeight(FontWeight.Bold).fontColor(T.accent).width('100%')
        Row() {
          Text('数量').fontSize(18).fontColor(T.muted)
          Blank()
          this.quantityControl()
        }.width('100%')
      } else {
        Row({ space: 8 }) {
          Text(this.item()?.price || '').fontSize(21).fontWeight(FontWeight.Bold).fontColor(T.accent).layoutWeight(1)
          this.quantityControl()
        }.width('100%')
      }
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
  }
}

@Component
export struct CartView {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('cartSaving') cartSaving: boolean = false;
  @StorageProp('cartQuantityEditingId') editingCartId: number = 0;
  @StorageProp('cartPageRefresh') @Watch('refresh') refreshTrigger: number = 0;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @Prop showBackButton: boolean = true;
  @StorageProp('shopping_cart_list') @Watch('refresh') cartList: ICartItemData[] = [];
  @State isEditMode: boolean = false;
  @State totalPrice: number = 0;
  @State selectedCount: number = 0;
  @State isAllSelected: boolean = false;
  @State usableCouponCount: number = 0;
  @State bestCouponAmount: number = 0;
  @State appliedDiscount: number = 0;
  @State couponChosen: boolean = false;
  @State checkingCoupons: boolean = false;
  @State opening: boolean = false;
  private couponRequest: number = 0;
  private priceDetailController: CustomDialogController | null = null;

  aboutToAppear(): void { CartManager.initialize(); this.refresh(); }
  aboutToDisappear(): void { this.couponRequest += 1; this.priceDetailController?.close(); }

  refresh(): void {
    this.totalPrice = checkoutTotals(this.cartList.filter(item => item.isSelected)).subtotal;
    this.selectedCount = this.cartList.filter(item => item.isSelected).reduce((sum, item) => sum + item.quantity, 0);
    this.isAllSelected = this.cartList.length > 0 && this.cartList.every(item => item.isSelected);
    this.checkAvailableCoupons();
  }

  private async checkAvailableCoupons(): Promise<void> {
    const request = ++this.couponRequest;
    const selected = this.cartList.filter(item => item.isSelected);
    this.appliedDiscount = 0;
    this.usableCouponCount = 0;
    this.bestCouponAmount = 0;
    this.checkingCoupons = selected.length > 0;
    if (!selected.length) { this.couponChosen = false; return; }
    try {
      const coupons = await getAllCoupons();
      if (request !== this.couponRequest) return;
      const discounts = coupons.map(coupon => couponDiscountFor(coupon, selected)).filter(amount => amount > 0);
      this.usableCouponCount = discounts.length;
      this.bestCouponAmount = discounts.reduce((best, amount) => Math.max(best, amount), 0);
      if (this.couponChosen) this.appliedDiscount = this.bestCouponAmount;
    } catch (_) {
      // The cart remains usable without a coupon when its store is unavailable.
    } finally { if (request === this.couponRequest) this.checkingCoupons = false; }
  }

  private payable(): number {
    return checkoutTotals(this.cartList.filter(item => item.isSelected), this.appliedDiscount).payable;
  }

  private showDetails(): void {
    const totals = checkoutTotals(this.cartList.filter(item => item.isSelected), this.appliedDiscount);
    this.priceDetailController?.close();
    this.priceDetailController = new CustomDialogController({
      builder: PriceDetailDialog({ totalPrice: totals.payable, productTotal: totals.productTotal,
        productDiscount: totals.productDiscount, couponDiscount: totals.couponDiscount }),
      alignment: DialogAlignment.Bottom, customStyle: true, autoCancel: true
    });
    this.priceDetailController.open();
  }

  private async selectAll(): Promise<void> {
    if (this.cartSaving) return;
    if (!await CartManager.setAllSelection(!this.isAllSelected)) {
      this.getUIContext().getPromptAction().showToast({ message: '选择未保存，请重试' });
    }
  }

  private async remove(ids: number[]): Promise<void> {
    if (this.cartSaving) return;
    const saved = await CartManager.removeSelectedItems(ids);
    this.getUIContext().getPromptAction().showToast({ message: saved ? '已删除所选商品' : '删除未保存，请重试' });
    if (saved && !this.cartList.length) this.isEditMode = false;
  }

  private confirmRemove(ids: number[], message: string): void {
    if (this.cartSaving || !ids.length) return;
    this.getUIContext().showAlertDialog({
      title: '删除商品', message: message, autoCancel: true,
      primaryButton: { value: '保留', fontColor: T.muted, action: () => {} },
      secondaryButton: { value: '删除', fontColor: T.accent, action: () => { this.remove(ids); } }
    });
  }

  private async checkout(): Promise<void> {
    if (this.opening || this.cartSaving || this.editingCartId !== 0 || this.checkingCoupons || !this.selectedCount) return;
    this.opening = true;
    try {
      const selected = this.cartList.filter(item => item.isSelected);
      const items = selected.map((item: ICartItemData): IOrderItem => {
        return { id: item.id, categoryId: item.categoryId, name: item.name, price: item.price, quantity: item.quantity,
          image_url: item.image_url, selectedColor: item.selectedColor, selectedCapacity: item.selectedCapacity };
      });
      const params: IPaymentPageParams = { items: items, baseTotal: this.totalPrice, appliedDiscount: this.appliedDiscount,
        suggestedCouponAmount: this.bestCouponAmount, fromCart: true, cartIds: selected.map(item => item.cartId), paymentMethod: 'wechat' };
      await router.pushUrl({ url: 'pages/PaymentPage', params: params });
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '结算页暂未打开，请重试' });
    } finally { this.opening = false; }
  }

  @Builder
  private selectionButton() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 6 }) {
        Text(this.isAllSelected ? '✓' : '').fontSize(12).fontColor(T.white).textAlign(TextAlign.Center)
          .width(20).height(20).backgroundColor(this.isAllSelected ? T.accent : T.white).borderRadius(10)
          .border({ width: 1.5, color: this.isAllSelected ? T.accent : T.border })
        Text('全选').fontSize(this.careMode ? 19 : 14).fontColor(T.text)
      }.height('100%').justifyContent(FlexAlign.Center)
    }.height(48).padding({ left: 0, right: 6 }).backgroundColor(Color.Transparent).borderRadius(12)
      .enabled(!this.cartSaving && this.cartList.length > 0)
      .accessibilityText(this.isAllSelected ? '取消全选商品' : '全选商品').onClick(() => this.selectAll())
  }

  @Builder
  private totalLabel() {
    Column({ space: 3 }) {
      Text(this.editingCartId !== 0 ? '完成数量输入后结算' : (this.checkingCoupons ? '正在核算优惠…' : '合计 · 明细 ›'))
        .fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
      Text('¥' + this.payable().toFixed(2)).fontSize(this.careMode ? 25 : 19).fontWeight(FontWeight.Bold).fontColor(T.accent)
    }.alignItems(HorizontalAlign.Start).layoutWeight(1).constraintSize({ minHeight: 48 })
      .accessibilityText('合计' + this.payable().toFixed(2) + '元，查看优惠明细').onClick(() => this.showDetails())
  }

  @Builder
  private actionButton() {
    if (this.isEditMode) {
      Button('删除 (' + this.selectedCount + ')').height(this.careMode ? 48 : 44).width(this.careMode ? 130 : 108)
        .padding({ left: 4, right: 4 }).fontSize(this.careMode ? 18 : 15).fontColor(T.accent).backgroundColor(T.accentSoft)
        .enabled(!this.cartSaving && this.selectedCount > 0)
        .onClick(() => this.confirmRemove(this.cartList.filter(item => item.isSelected).map(item => item.cartId),
          '确定删除选中的 ' + this.selectedCount + ' 件商品吗？'))
    } else {
      Button(this.opening ? '正在打开…' : '结算 (' + this.selectedCount + ')')
        .height(this.careMode ? 48 : 44).width(this.careMode ? 130 : 108).padding({ left: 4, right: 4 })
        .fontSize(this.careMode ? 18 : 15).fontColor(T.white).backgroundColor(T.accent)
        .enabled(!this.opening && !this.cartSaving && this.editingCartId === 0 && !this.checkingCoupons && this.selectedCount > 0)
        .onClick(() => this.checkout())
    }
  }

  @Builder
  private deleteAction(item: ICartItemData) {
    Button('删除', { type: ButtonType.Normal }).width(76).height('100%').padding(0)
      .fontSize(this.careMode ? 19 : 15).fontColor(T.white).backgroundColor(T.accent).borderRadius(14)
      .enabled(!this.cartSaving).onClick(() => this.confirmRemove([item.cartId], '确定删除「' + item.name + '」吗？'))
  }

  build() {
    Column() {
      Row({ space: 6 }) {
        if (this.showBackButton) {
          Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
            .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
        }
        Text('购物车').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
        if (this.cartList.length > 0) {
          Button(this.isEditMode ? '完成' : '编辑', { type: ButtonType.Normal }).height(44)
            .padding({ left: 12, right: 12 }).fontSize(this.careMode ? 19 : 15).fontColor(T.text)
            .backgroundColor(Color.Transparent).borderRadius(12).enabled(!this.cartSaving)
            .onClick(() => this.isEditMode = !this.isEditMode)
        }
      }.width('100%').padding({ left: 16, right: 12, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
        .backgroundColor(T.header)

      if (this.cartList.length > 0) {
        List({ space: 12 }) {
          ForEach(this.cartList, (item: ICartItemData) => {
            ListItem() { CartItemView({ cartId: item.cartId }) }
              .swipeAction({ end: this.deleteAction(item) })
          }, (item: ICartItemData) => item.cartId.toString())
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 12, bottom: 12 }).scrollBar(BarState.Off)
      } else {
        Column({ space: 14 }) {
          Image($r('app.media.orange_nav_cart')).width(68).height(68).objectFit(ImageFit.Contain).opacity(0.65)
          Text('购物车还是空的').fontSize(this.careMode ? 24 : 19).fontWeight(FontWeight.Medium).fontColor(T.text)
          Text('把喜欢的好物加入这里吧').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
          Button('去逛逛').height(this.careMode ? 52 : 46).padding({ left: 28, right: 28 })
            .fontSize(this.careMode ? 21 : 16).fontColor(T.white).backgroundColor(T.accent)
            .onClick(() => { if (this.showBackButton) router.back(); else AppStorage.setOrCreate('switchToTab', 0); })
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      }

      if (!this.isEditMode && this.usableCouponCount > 0) {
        Row({ space: 12 }) {
          Column({ space: 3 }) {
            Text(this.usableCouponCount + ' 张优惠券可用').fontSize(this.careMode ? 18 : 14).fontColor(T.text)
            Text((this.appliedDiscount > 0 ? '已选优惠 ¥' : '最多可省 ¥') + this.bestCouponAmount.toFixed(2))
              .fontSize(this.careMode ? 17 : 12).fontColor(T.accent)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          Button(this.appliedDiscount > 0 ? '已选最优券' : '选最优券').height(44).padding({ left: 12, right: 12 })
            .fontSize(this.careMode ? 17 : 13).fontColor(T.accent).backgroundColor(T.accentSoft)
            .enabled(!this.cartSaving && !this.checkingCoupons && this.appliedDiscount === 0)
            .onClick(() => { this.couponChosen = true; this.appliedDiscount = this.bestCouponAmount; })
        }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 }).backgroundColor(T.header)
      }

      if (this.cartList.length > 0) {
        Column({ space: 6 }) {
          if (this.careMode && !this.isEditMode) { Row() { this.totalLabel() }.width('100%') }
          Row({ space: 8 }) {
            this.selectionButton()
            if (!this.careMode && !this.isEditMode) this.totalLabel()
            else Blank()
            this.actionButton()
          }.width('100%')
        }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 }).backgroundColor(T.white)
          .border({ width: { top: 0.5 }, color: T.border })
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.showBackButton ? this.getUIContext().px2vp(this.bottomInset) : 0 })
  }
}

@Entry
@Component
struct CartPage {
  onPageShow(): void { AppStorage.setOrCreate('cartPageRefresh', (AppStorage.get<number>('cartPageRefresh') || 0) + 1); }
  build() { Column() { CartView() }.width('100%').height('100%') }
}
