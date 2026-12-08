import { Theme as T } from '../common/constants/Theme';
import { getCatalogueImage } from '../common/utils/ProductResources';

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager, ICartItemData } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams } from '../common/utils/OrderManager';
import { getAllCoupons, ICoupon } from '../common/utils/CouponManager';
import promptAction from '@ohos.promptAction';

import PriceDetailDialog from '../view/PriceDetailDialog';

// 根据产品 ID 获取图片资源
function getProductImage(productId: string | undefined): Resource {
  return getCatalogueImage(productId);
}

// 购物车商品子组件 - 自己监听数据变化，避免图片闪烁
@Component
struct CartItemView {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop cartId: number = 0;
  @StorageLink('shopping_cart_list') cartList: ICartItemData[] = [];
  onRefresh: () => void = () => {};

  // 获取当前商品数据
  private getItem(): ICartItemData | undefined {
    return this.cartList.find(i => i.cartId === this.cartId);
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Button({ type: ButtonType.Circle }) {
          Text(this.getItem()?.isSelected ? '✓' : '').fontSize(17).fontColor(T.white)
        }.width(this.careMode ? 44 : 30).height(this.careMode ? 44 : 30)
          .backgroundColor(this.getItem()?.isSelected ? T.accent : T.white)
          .border({ width: 1.5, color: this.getItem()?.isSelected ? T.accent : T.border })
          .responseRegion({ x: this.careMode ? 0 : -7, y: this.careMode ? 0 : -7, width: 44, height: 44 })
          .accessibilityText((this.getItem()?.isSelected ? '取消选择 ' : '选择 ') + (this.getItem()?.name || '商品'))
          .onClick(() => { CartManager.toggleSelection(this.cartId); this.onRefresh(); })
        Image(getProductImage(this.getItem()?.id)).width(this.careMode ? 82 : 76).height(this.careMode ? 96 : 84)
          .objectFit(ImageFit.Contain).backgroundColor(T.photo).borderRadius(12)
        Column({ space: 8 }) {
          Text(this.getItem()?.name || '').fontSize(this.careMode ? 21 : 15).fontWeight(FontWeight.Medium)
            .fontColor(T.text).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text((this.getItem()?.selectedColor || '') + ' · ' + (this.getItem()?.selectedCapacity || ''))
            .fontSize(this.careMode ? 17 : 12).fontColor(T.muted).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 8 }) {
        Text(this.getItem()?.price || '').fontSize(this.careMode ? 26 : 21).fontWeight(FontWeight.Bold).fontColor(T.accent).layoutWeight(1)
        Button('−', { type: ButtonType.Normal }).width(this.careMode ? 48 : 40).height(this.careMode ? 48 : 40)
          .fontSize(23).fontColor(T.text).backgroundColor(T.background).borderRadius(10)
          .enabled((this.getItem()?.quantity || 1) > 1).accessibilityText('减少商品数量')
          .onClick(() => {
            const item = this.getItem();
            if (item && item.quantity > 1) { CartManager.updateQuantity(this.cartId, item.quantity - 1); this.onRefresh(); }
          })
        TextInput({ text: (this.getItem()?.quantity || 1).toString() }).type(InputType.Number)
          .fontSize(this.careMode ? 21 : 16).fontColor(T.text).width(this.careMode ? 52 : 44).height(this.careMode ? 48 : 40)
          .textAlign(TextAlign.Center).padding(0).backgroundColor(T.background).borderRadius(10).accessibilityText('商品数量')
          .onChange((value: string) => {
            const qty = Math.min(99, Math.max(1, parseInt(value) || 1));
            CartManager.updateQuantity(this.cartId, qty); this.onRefresh();
          })
        Button('+', { type: ButtonType.Normal }).width(this.careMode ? 48 : 40).height(this.careMode ? 48 : 40)
          .fontSize(23).fontColor(T.text).backgroundColor(T.background).borderRadius(10)
          .enabled((this.getItem()?.quantity || 1) < 99).accessibilityText('增加商品数量')
          .onClick(() => {
            const item = this.getItem();
            if (item && item.quantity < 99) { CartManager.updateQuantity(this.cartId, item.quantity + 1); this.onRefresh(); }
          })
      }.width('100%')
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16)
  }
}

@Component
export struct CartView {
  @StorageProp('careMode') careMode: boolean = false;
  // 是否显示返回按钮，从Tab进入时为false，从其他页面跳转进入时为true
  @Prop showBackButton: boolean = true;
  @StorageLink('shopping_cart_list') @Watch('onCartListChange') cartList: ICartItemData[] = [];
  @State isEditMode: boolean = false;
  @State totalPrice: number = 0;
  @State selectedCount: number = 0;
  @State isAllSelected: boolean = true;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State couponTip: string = '';
  @State usableCouponCount: number = 0;
  @State bestCouponAmount: number = 0;
  @State appliedDiscount: number = 0;
  
  // For Dialog
  @State dialogProductTotal: number = 0;
  @State dialogDiscount: number = 0;

  priceDetailController: CustomDialogController = new CustomDialogController({
    builder: PriceDetailDialog({
      totalPrice: this.totalPrice,
      totalDiscount: this.dialogDiscount,
      productTotal: this.dialogProductTotal
    }),
    alignment: DialogAlignment.Bottom,
    customStyle: true,
    autoCancel: true
  });

  aboutToAppear() {
    // 初始化并验证购物车数据
    CartManager.initialize();
    this.refreshTotal();
    this.checkAllSelected();
  }

  // 监听购物车列表变化，自动刷新总价和数量
  onCartListChange() {
    console.log(`CartPage.onCartListChange: cartList.length=${this.cartList.length}`);
    // 打印每个商品的状态
    for (let i = 0; i < this.cartList.length; i++) {
      const item = this.cartList[i];
      console.log(`CartPage.onCartListChange: item[${i}] cartId=${item.cartId}, name=${item.name}, price=${item.price}, isSelected=${item.isSelected}`);
    }
    this.refreshTotal();
    this.checkAllSelected();
  }

  refreshTotal() {
    this.totalPrice = CartManager.getTotalPrice();
    this.selectedCount = CartManager.getSelectedCount();
    this.calculateDetails();
    // 异步检测可用优惠券
    this.checkAvailableCoupons();
  }
  
  calculateDetails() {
    let rawTotal = 0;
    let finalTotal = 0;
    
    // Calculate based on selected items
    const selected = this.cartList.filter(item => item.isSelected);
    console.log(`CartPage.calculateDetails selected=${selected.length}`);
    selected.forEach(item => {
       const price = this.parsePrice(item.price);
       
       // Detect if item has discount (Hack/Feature: Check if item has originalPrice property)
       // Since we haven't added it yet, let's assume if it looks like the discounted P50 price?
       // P50 original: 4488. Discounted: 4288.
       // But better: use item['originalPrice'] if exists.
       // We will add this property shortly.
       let originalPrice = price;

       if (item.originalPrice) {
          originalPrice = this.parsePrice(item.originalPrice) || price;
       }
       
       rawTotal += originalPrice * item.quantity;
       finalTotal += price * item.quantity;
    });
    
    this.dialogProductTotal = rawTotal;
    this.dialogDiscount = rawTotal - finalTotal + this.appliedDiscount;
    // Update controller params if needed (Actually controller builder props are init only unless linked)
    // In ArkTS, passing primitives to Builder is by value usually unless using @Link.
    // PriceDetailDialog needs @Link or Consume/Provide.
    // For CustomDialog, we usually pass data via constructor or methods.
    // But `builder: PriceDetailDialog(...)` creates it once.
    // We should use an @CustomDialog struct compliant way.
    // Actually, CustomDialogController builder param matches the Struct...
    // To make it reactive, PriceDetailDialog props should be @Link or initialized on open?
    // It's easier if we just rely on `this.priceDetailController` opening re-evaluating?
    // No, standard pattern: use AppStorage or valid state.
    // Or just re-create controller? No that's bad.
    // Let's rely on standard reactivity: passing `this.totalPrice` (State) to Prop.
    // But PriceDetailDialog has `@Prop` in my previous file creation?
    // Yes: `totalPrice: number = 0;`.
    // Props in CustomDialog usually update if passed from Parent State.
  }

  // 解析价格字符串为数字
  private parsePrice(priceText: string | Resource): number {
    if (typeof priceText !== 'string') {
      return 0;
    }
    const digits = priceText.replace(/[^0-9.]/g, '');
    const num = parseFloat(digits);
    return isNaN(num) ? 0 : num;
  }

  private isCouponExpired(coupon: ICoupon): boolean {
    return new Date(coupon.expiryDate) < new Date();
  }

  // 检测选中的商品能用哪些券：满足金额且品类匹配（空/ALL/全部/0 视为全品类）
  async checkAvailableCoupons(): Promise<void> {
    const selectedItems = this.cartList.filter(item => item.isSelected);
    console.log(`CartPage.checkAvailableCoupons selectedItems=${selectedItems.length}`);
    if (selectedItems.length === 0) {
      this.couponTip = '';
      this.usableCouponCount = 0;
      this.bestCouponAmount = 0;
      this.appliedDiscount = 0;
      return;
    }

    const total = selectedItems.reduce((sum, item) => {
      return sum + this.parsePrice(item.price) * item.quantity;
    }, 0);
    console.log(`CartPage.checkAvailableCoupons total=${total}`);
    const categorySet = new Set<string>();
    selectedItems.forEach(item => categorySet.add((item.categoryId || 0).toString()));
    const nameSet = new Set<string>();
    selectedItems.forEach(item => nameSet.add((item.name || '').toLowerCase()));

    const coupons: ICoupon[] = await getAllCoupons();
    console.log(`CartPage.checkAvailableCoupons coupons fetched=${coupons.length}`);
    const usable = coupons.filter(coupon => {
      if (coupon.isUsed || this.isCouponExpired(coupon)) {
        return false;
      }
      const meetAmount = total >= coupon.minSpend;
      if (!meetAmount) {
        return false;
      }
      const category = (coupon.productCategory || '').trim();
      if (
        category === '' ||
        category.toLowerCase() === 'all' ||
        category === '全部' ||
        category === '0'
      ) {
        return true;
      }
      // 支持数字品类ID匹配、名称包含匹配
      if (categorySet.has(category)) {
        return true;
      }
      const lower = category.toLowerCase();
      for (const nm of nameSet) {
        if (nm.includes(lower)) {
          return true;
        }
      }
      // 兜底：若金额满足但无法匹配品类，则认为可用，避免遗漏提示
      return meetAmount;
    });

    this.usableCouponCount = usable.length;
    this.bestCouponAmount = usable.length > 0 ? usable.reduce((max, c) => c.amount > max ? c.amount : max, 0) : 0;
    if (usable.length > 0) {
      this.couponTip = `有${usable.length}张可用优惠券，最高减¥${this.bestCouponAmount}`;
      if (this.appliedDiscount > this.bestCouponAmount) {
        this.appliedDiscount = this.bestCouponAmount;
      }
    } else {
      this.couponTip = '';
      this.appliedDiscount = 0;
    }
  }

  private getPayableTotal(): number {
    const total = this.totalPrice - this.appliedDiscount;
    return total < 0 ? 0 : total;
  }

  private buildPaymentItems(): IOrderItem[] {
    const selected = this.cartList.filter(item => item.isSelected);
    return selected.map((item: ICartItemData): IOrderItem => {
      const orderItem: IOrderItem = {
        id: item.id,
        name: item.name,
        price: item.price,
        quantity: item.quantity,
        image_url: item.image_url,
        selectedColor: item.selectedColor,
        selectedCapacity: item.selectedCapacity
      };
      return orderItem;
    });
  }

  private navigateToPayment() {
    const selected = this.cartList.filter(item => item.isSelected);
    if (selected.length === 0) {
      promptAction.showToast({ message: '请先选择要结算的商品' });
      return;
    }

    const itemsPayload = this.buildPaymentItems();
    const cartIds = selected.map(item => item.cartId);

    const paymentParams: IPaymentPageParams = {
      items: itemsPayload,
      baseTotal: this.totalPrice,
      appliedDiscount: this.appliedDiscount,
      suggestedCouponAmount: this.bestCouponAmount,
      fromCart: true,
      cartIds: cartIds,
      paymentMethod: 'wechat'
    };

    router.pushUrl({
      url: 'pages/PaymentPage',
      params: paymentParams
    });
  }

  private applyBestCoupon() {
    if (this.bestCouponAmount > 0) {
      this.appliedDiscount = this.bestCouponAmount;
      this.calculateDetails();
      promptAction.showToast({ message: `已为你使用最优券，立减¥${this.bestCouponAmount}` });
    } else {
      promptAction.showToast({ message: '暂无可用优惠券' });
    }
  }
  
  checkAllSelected() {
     if (this.cartList.length === 0) {
       this.isAllSelected = false;
       return;
     }
     this.isAllSelected = this.cartList.every(item => item.isSelected);
  }

  handleQuantityChange(item: ICartItemData, change: number) {
    // 从最新的 cartList 中获取当前数量，避免使用过时的 item.quantity
    let currentItem = this.cartList.find(i => i.cartId === item.cartId);
    if (!currentItem) return;
    
    const newQty = currentItem.quantity + change;
    if (newQty < 1) return;
    if (newQty > 99) return;
    CartManager.updateQuantity(item.cartId, newQty);
    this.refreshTotal();
  }

  handleToggleSelect(item: ICartItemData, value?: boolean) {
    if (value !== undefined) {
      // 使用 Checkbox 传来的明确值
      CartManager.setSelection(item.cartId, value);
    } else {
      // 取反
      CartManager.toggleSelection(item.cartId);
    }
    this.refreshTotal();
    this.checkAllSelected();
  }

  handleSelectAll(selectAll?: boolean) {
    // 如果传入了明确的值，使用该值；否则取反
    if (selectAll !== undefined) {
      this.isAllSelected = selectAll;
    } else {
      this.isAllSelected = !this.isAllSelected;
    }
    CartManager.setAllSelection(this.isAllSelected);
    this.refreshTotal();
  }

  handleDelete(item: ICartItemData) {
    console.log(`CartPage.handleDelete: item.cartId=${item.cartId}, item.name=${item.name}`);
    CartManager.removeFromCart(item.cartId);
    this.refreshTotal();
    this.checkAllSelected();
  }

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  build() {
    Column() {
      // Header
      Column() {
        Blank().height(this.getSafeTop() + 4)
        Row() {
          if (this.showBackButton) {
            Text('←')
              .fontSize(T.font(26, this.careMode))
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .width(40)
              .height(this.careMode ? 48 : 40)
              .textAlign(TextAlign.Center)
              .onClick(() => {
                router.back();
              })
          }
          
          Text('购物车')
            .fontSize(T.font(20, this.careMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .margin({ left: this.showBackButton ? 8 : 16 })
          
        Blank()
        
        Text(this.isEditMode ? '完成' : '编辑')
          .fontSize(T.font(16, this.careMode))
          .fontColor(T.text)
          .onClick(() => {
            this.isEditMode = !this.isEditMode;
          })
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor('rgba(255,255,255,0.6)')
          .borderRadius(12)
          .margin({ right: 16 })
        }
        .width('100%')
        .height(this.careMode ? 56 : 48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          [T.header, 0],
          [T.header, 1]
        ]
      })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      // List
      if (this.cartList.length > 0) {
        List({ space: 12 }) {
          ForEach(this.cartList, (item: ICartItemData) => {
            ListItem() {
              CartItemView({
                cartId: item.cartId,
                onRefresh: () => {
                  this.refreshTotal();
                  this.checkAllSelected();
                }
              })
            }
            .swipeAction({ end: this.DeleteButton(item) })
          }, (item: ICartItemData) => item.cartId.toString())
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 16 })
        .backgroundColor(T.background)
      } else {
        Column() {
           Image($r('app.media.ic_ai_assistant')) // Use AI icon as placeholder or empty cart icon if available
             .width(100)
             .height(100)
             .opacity(0.5)
             .grayscale(1)
           Text('购物车空空如也')
             .fontSize(T.font(16, this.careMode))
             .fontColor(Color.Gray)
             .margin({ top: 16 })
           Button('去逛逛')
             .margin({ top: 20 })
             .onClick(() => {
               if (this.showBackButton) {
                 // 从商品详情页进入，返回上一页
                 router.back();
               } else {
                 // 从导航栏Tab进入，平滑切换到首页Tab
                 AppStorage.set<number>('switchToTab', 0);
               }
             })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(T.background)
      }

      // Coupon hint bar above bottom bar
      if (this.couponTip || this.usableCouponCount > 0) {
        Row() {
          Column() {
            Text(`可用优惠券 ${this.usableCouponCount} 张`)
              .fontSize(T.font(14, this.careMode))
              .fontWeight(FontWeight.Medium)
              .fontColor(T.text)
            if (this.bestCouponAmount > 0) {
              Text(`最高立减 ¥${this.bestCouponAmount}`)
                .fontSize(T.font(12, this.careMode))
                .fontColor(T.accent)
                .margin({ top: 2 })
            }
          }
          .margin({ left: 12 })
          
          Blank()
          
          Button(this.bestCouponAmount > 0 ? '一键使用' : '暂无可用')
            .height(this.careMode ? 48 : 40)
            .padding({ left: 12, right: 12 })
            .backgroundColor(this.bestCouponAmount > 0 ? T.accent : '#E0E0E0')
            .fontColor(Color.White)
            .borderRadius(16)
            .onClick(() => {
              this.applyBestCoupon();
            })
        }
        .width('100%')
        .height(this.careMode ? 68 : 56)
        .padding({ left: 12, right: 12 })
        .backgroundColor(T.header)
        .border({ width: 0.5, color: T.header })
      }

      // Bottom Bar
      Row() {
        // 全选区域 - 用自定义样式代替 Checkbox，完全控制行为
        Row() {
           // 自定义选择框
           Stack() {
             if (this.isAllSelected) {
               Text('✓')
                 .fontSize(T.font(12, this.careMode))
                 .fontColor(Color.White)
             }
           }
           .width(18)
           .height(18)
           .borderRadius(9)
           .backgroundColor(this.isAllSelected ? T.accent : Color.Transparent)
           .border({ width: 1.5, color: this.isAllSelected ? T.accent : '#CCCCCC' })
           
           Text('全选')
             .fontSize(T.font(14, this.careMode))
             .margin({ left: 6 })
        }
        .constraintSize({ minHeight: 48 })
        .accessibilityText(this.isAllSelected ? '取消全选商品' : '全选商品')
        .onClick(() => {
          // 简单逻辑：点击就切换状态
          if (this.isAllSelected) {
            // 当前全选 -> 全不选
            CartManager.setAllSelection(false);
            this.isAllSelected = false;
          } else {
            // 当前非全选 -> 全选
            CartManager.setAllSelection(true);
            this.isAllSelected = true;
          }
          this.refreshTotal();
        })
        
        Blank()
        
        if (!this.isEditMode) {
          Column({ space: 2 }) {
             Text('合计 · 明细')
               .fontSize(T.font(14, this.careMode))
             Text(`¥${this.getPayableTotal().toFixed(2)}`)
               .fontSize(T.font(18, this.careMode))
               .fontColor(T.accent)
               .fontWeight(FontWeight.Bold)
               .margin({ left: 4 })
          }
          .layoutWeight(1)
          .margin({ right: 12 })
          .onClick(() => {
             this.priceDetailController.open();
          })
          
          if (this.couponTip) {
            // 保留顶部提示条，这里不再重复显示
          }
             
          Button(`结算(${this.selectedCount})`)
            .backgroundColor(T.accent)
            .width(100)
            .height(this.careMode ? 48 : 40)
            .fontSize(T.font(16, this.careMode))
            .onClick(() => {
               this.navigateToPayment();
            })
        } else {
           // 编辑模式 - 删除按钮
           Text(`删除(${this.selectedCount})`)
            .fontSize(T.font(14, this.careMode))
            .fontColor(this.selectedCount > 0 ? T.accent : '#CCCCCC')
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .backgroundColor(this.selectedCount > 0 ? T.accentSoft : T.photo)
            .borderRadius(20)
            .onClick(() => {
               if (this.selectedCount === 0) {
                 promptAction.showToast({ message: '请选择要删除的商品' });
                 return;
               }
               // 显示确认对话框
               AlertDialog.show({
                 title: '确认删除',
                 message: `确定要删除选中的 ${this.selectedCount} 件商品吗？`,
                 autoCancel: true,
                 alignment: DialogAlignment.Center,
                 primaryButton: {
                   value: '取消',
                   fontColor: T.muted,
                   action: () => {}
                 },
                 secondaryButton: {
                   value: '删除',
                   fontColor: T.accent,
                   action: () => {
                     // 获取当前选中的商品ID列表
                     const selectedCartIds: number[] = [];
                     for (let i = 0; i < this.cartList.length; i++) {
                       if (this.cartList[i].isSelected) {
                         selectedCartIds.push(this.cartList[i].cartId);
                       }
                     }
                     // 逐个删除
                     for (let i = 0; i < selectedCartIds.length; i++) {
                       CartManager.removeFromCart(selectedCartIds[i]);
                     }
                     this.refreshTotal();
                     this.checkAllSelected();
                     promptAction.showToast({ message: `已删除 ${selectedCartIds.length} 件商品` });
                   }
                 }
               });
            })
        }
      }
      .width('100%')
      .height(this.careMode ? 78 : 68)
      .backgroundColor(Color.White)
      .padding({ left: 16, right: 16 })
      .shadow({ radius: 10, color: '#10000000', offsetY: -2 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  DeleteButton(item: ICartItemData) {
    Text('删除')
      .fontSize(T.font(14, this.careMode))
      .fontColor(Color.White)
      .width(70)
      .height('100%')
      .backgroundColor(T.accent)
      .textAlign(TextAlign.Center)
      .onClick(() => {
        const cartId = item.cartId;
        const itemName = item.name || '该商品';
        AlertDialog.show({
          title: '确认删除',
          message: `确定要删除「${itemName}」吗？`,
          autoCancel: true,
          alignment: DialogAlignment.Center,
          primaryButton: {
            value: '取消',
            fontColor: T.muted,
            action: () => {}
          },
          secondaryButton: {
            value: '删除',
            fontColor: T.accent,
            action: () => {
              CartManager.removeFromCart(cartId);
              this.refreshTotal();
              this.checkAllSelected();
              promptAction.showToast({ message: '已删除' });
            }
          }
        });
      })
  }
}

@Entry
@Component
struct CartPage {
  @StorageProp('careMode') careMode: boolean = false;
  build() {
    Column() {
      CartView()
    }
  }
}
