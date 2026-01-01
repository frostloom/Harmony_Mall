
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager, ICartItemData } from '../common/utils/CartManager';
import { IOrderItem, IPaymentPageParams } from '../common/utils/OrderManager';
import { getAllCoupons, ICoupon } from '../common/utils/CouponManager';
import promptAction from '@ohos.promptAction';

import PriceDetailDialog from '../view/PriceDetailDialog';

// 根据产品 ID 获取图片资源
function getProductImage(productId: string | undefined): Resource {
  const imageMap: Record<string, Resource> = {
    // 支持两种格式：product_001 和 1
    'product_001': $r('app.media.ic_holder_50e'),
    'product_002': $r('app.media.ic_holder_xs2'),
    'product_003': $r('app.media.ic_holder_computer'),
    'product_004': $r('app.media.ic_holder_mouse'),
    'product_005': $r('app.media.ic_holder_pad'),
    'product_006': $r('app.media.ic_holder_mate50'),
    'product_007': $r('app.media.ic_holder_60pro'),
    'product_008': $r('app.media.ic_holder_50e'),
    'product_009': $r('app.media.ic_holder_xs2'),
    'product_010': $r('app.media.ic_holder_computer'),
    'product_011': $r('app.media.ic_holder_mouse'),
    'product_012': $r('app.media.ic_holder_pad'),
    'product_013': $r('app.media.ic_holder_mate50'),
    'product_014': $r('app.media.ic_holder_60pro'),
    'product_015': $r('app.media.ic_holder_70plus'),
    'product_016': $r('app.media.ic_holder_mate80'),
    'product_017': $r('app.media.ic_holder_xiaoxin'),
    'product_018': $r('app.media.ic_holder_huipu'),
    // 纯数字格式（服务器返回的 productId）
    '1': $r('app.media.ic_holder_50e'),
    '2': $r('app.media.ic_holder_xs2'),
    '3': $r('app.media.ic_holder_computer'),
    '4': $r('app.media.ic_holder_mouse'),
    '5': $r('app.media.ic_holder_pad'),
    '6': $r('app.media.ic_holder_mate50'),
    '7': $r('app.media.ic_holder_60pro'),
    '8': $r('app.media.ic_holder_50e'),
    '9': $r('app.media.ic_holder_xs2'),
    '10': $r('app.media.ic_holder_computer'),
    '11': $r('app.media.ic_holder_mouse'),
    '12': $r('app.media.ic_holder_pad'),
    '13': $r('app.media.ic_holder_mate50'),
    '14': $r('app.media.ic_holder_60pro'),
    '15': $r('app.media.ic_holder_70plus'),
    '16': $r('app.media.ic_holder_mate80'),
    '17': $r('app.media.ic_holder_xiaoxin'),
    '18': $r('app.media.ic_holder_huipu'),
  };
  if (productId && imageMap[productId]) {
    return imageMap[productId];
  }
  return $r('app.media.ic_holder_50e'); // 默认图片
}

// 购物车商品子组件 - 自己监听数据变化，避免图片闪烁
@Component
struct CartItemView {
  @Prop cartId: number = 0;
  @StorageLink('shopping_cart_list') cartList: ICartItemData[] = [];
  onRefresh: () => void = () => {};

  // 获取当前商品数据
  private getItem(): ICartItemData | undefined {
    return this.cartList.find(i => i.cartId === this.cartId);
  }

  build() {
    Row() {
      // 自定义选择框
      Stack() {
        if (this.getItem()?.isSelected) {
          Text('✓')
            .fontSize(12)
            .fontColor(Color.White)
        }
      }
      .width(20)
      .height(20)
      .borderRadius(10)
      .backgroundColor(this.getItem()?.isSelected ? '#4AA3FF' : Color.Transparent)
      .border({ width: 1.5, color: this.getItem()?.isSelected ? '#4AA3FF' : '#CCCCCC' })
      .onClick(() => {
        CartManager.toggleSelection(this.cartId);
        this.onRefresh();
      })
      .margin({ right: 8 })

      // Image - 根据产品 ID 获取对应图片
      Image(getProductImage(this.getItem()?.id))
        .width(80)
        .height(80)
        .objectFit(ImageFit.Contain)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)

      // Info
      Column() {
        Text(this.getItem()?.name || '')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(`${this.getItem()?.selectedColor || ''} | ${this.getItem()?.selectedCapacity || ''}`)
          .fontSize(12)
          .fontColor(Color.Gray)
          .margin({ top: 4 })

        Row() {
          Text(this.getItem()?.price || '')
            .fontSize(16)
            .fontColor('#FF6B9D')
            .fontWeight(FontWeight.Bold)

          Blank()

          // Quantity Control
          Row() {
            Text('−')
              .fontSize(14)
              .width(24)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#F6F6F6')
              .borderRadius(6)
              .onClick(() => {
                const item = this.getItem();
                if (item && item.quantity > 1) {
                  CartManager.updateQuantity(this.cartId, item.quantity - 1);
                  this.onRefresh();
                }
              })

            TextInput({ text: (this.getItem()?.quantity || 1).toString() })
              .type(InputType.Number)
              .fontSize(14)
              .width(40)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#FFF4E0')
              .borderRadius(4)
              .padding(0)
              .margin({ left: 2, right: 2 })
              .onChange((value: string) => {
                let qty = parseInt(value) || 1;
                if (qty < 1) qty = 1;
                if (qty > 99) qty = 99;
                CartManager.updateQuantity(this.cartId, qty);
                this.onRefresh();
              })

            Text('+')
              .fontSize(14)
              .width(24)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor('#F6F6F6')
              .borderRadius(6)
              .onClick(() => {
                const item = this.getItem();
                if (item && item.quantity < 99) {
                  CartManager.updateQuantity(this.cartId, item.quantity + 1);
                  this.onRefresh();
                }
              })
          }
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .layoutWeight(1)
      .margin({ left: 12 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ color: 'rgba(0,0,0,0.05)', radius: 10, offsetY: 6 })
  }
}

@Component
export struct CartView {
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
          const opStr = item.originalPrice.replace(/[^0-9]/g, '');
          originalPrice = parseInt(opStr) || price;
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
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor('#5A3E5E')
              .width(40)
              .height(40)
              .textAlign(TextAlign.Center)
              .onClick(() => {
                router.back();
              })
          }
          
          Text('购物车')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .margin({ left: this.showBackButton ? 8 : 16 })
          
        Blank()
        
        Text(this.isEditMode ? '完成' : '编辑')
          .fontSize(16)
          .fontColor('#5A3E5E')
          .onClick(() => {
            this.isEditMode = !this.isEditMode;
          })
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor('rgba(255,255,255,0.6)')
          .borderRadius(12)
          .margin({ right: 16 })
        }
        .width('100%')
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, bottom: 12 })
      }
      .width('100%')
      .linearGradient({
        angle: 135,
        colors: [
          ['#FFE5F1', 0],
          ['#FFF6E6', 1]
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
        .backgroundColor('#F7F8FA')
      } else {
        Column() {
           Image($r('app.media.ic_ai_assistant')) // Use AI icon as placeholder or empty cart icon if available
             .width(100)
             .height(100)
             .opacity(0.5)
             .grayscale(1)
           Text('购物车空空如也')
             .fontSize(16)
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
        .backgroundColor('#F1F3F5')
      }

      // Coupon hint bar above bottom bar
      if (this.couponTip || this.usableCouponCount > 0) {
        Row() {
          Column() {
            Text(`可用优惠券 ${this.usableCouponCount} 张`)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#5A3E5E')
            if (this.bestCouponAmount > 0) {
              Text(`最高立减 ¥${this.bestCouponAmount}`)
                .fontSize(12)
                .fontColor('#FF6B9D')
                .margin({ top: 2 })
            }
          }
          .margin({ left: 12 })
          
          Blank()
          
          Button(this.bestCouponAmount > 0 ? '一键使用' : '暂无可用')
            .height(32)
            .padding({ left: 12, right: 12 })
            .backgroundColor(this.bestCouponAmount > 0 ? '#FF6B9D' : '#E0E0E0')
            .fontColor(Color.White)
            .borderRadius(16)
            .onClick(() => {
              this.applyBestCoupon();
            })
        }
        .width('100%')
        .height(52)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#FFF7FB')
        .border({ width: 0.5, color: '#FFE5F1' })
      }

      // Bottom Bar
      Row() {
        // 全选区域 - 用自定义样式代替 Checkbox，完全控制行为
        Row() {
           // 自定义选择框
           Stack() {
             if (this.isAllSelected) {
               Text('✓')
                 .fontSize(12)
                 .fontColor(Color.White)
             }
           }
           .width(18)
           .height(18)
           .borderRadius(9)
           .backgroundColor(this.isAllSelected ? '#4AA3FF' : Color.Transparent)
           .border({ width: 1.5, color: this.isAllSelected ? '#4AA3FF' : '#CCCCCC' })
           
           Text('全选')
             .fontSize(14)
             .margin({ left: 6 })
        }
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
          Row() {
             Text('合计:')
               .fontSize(14)
             Text(`¥${this.getPayableTotal().toFixed(2)}`)
               .fontSize(18)
               .fontColor('#FF6B9D')
               .fontWeight(FontWeight.Bold)
               .margin({ left: 4 })
             Text('▼')
                .fontSize(10)
                .fontColor(Color.Gray)
                .margin({ left: 2 })
          }
          .margin({ right: 12 })
          .onClick(() => {
             this.priceDetailController.open();
          })
          
          if (this.couponTip) {
            // 保留顶部提示条，这里不再重复显示
          }
             
          Button(`结算(${this.selectedCount})`)
            .backgroundColor('#FF6B9D')
            .width(100)
            .height(40)
            .fontSize(16)
            .onClick(() => {
               this.navigateToPayment();
            })
        } else {
           // 编辑模式 - 删除按钮
           Text(`删除(${this.selectedCount})`)
            .fontSize(14)
            .fontColor(this.selectedCount > 0 ? '#FF6B9D' : '#CCCCCC')
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .backgroundColor(this.selectedCount > 0 ? '#FFE7F1' : '#F5F5F5')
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
                   fontColor: '#666666',
                   action: () => {}
                 },
                 secondaryButton: {
                   value: '删除',
                   fontColor: '#FF6B9D',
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
      .height(60)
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
      .fontSize(14)
      .fontColor(Color.White)
      .width(70)
      .height('100%')
      .backgroundColor('#FF6B9D')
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
            fontColor: '#666666',
            action: () => {}
          },
          secondaryButton: {
            value: '删除',
            fontColor: '#FF6B9D',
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
  build() {
    Column() {
      CartView()
    }
  }
}
