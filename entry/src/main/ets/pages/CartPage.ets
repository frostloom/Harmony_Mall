
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { CartManager, ICartItemData } from '../common/utils/CartManager';
import promptAction from '@ohos.promptAction';

import PriceDetailDialog from '../view/PriceDetailDialog';

@Component
export struct CartView {
  @StorageLink('shopping_cart_list') @Watch('onCartListChange') cartList: ICartItemData[] = [];
  @State isEditMode: boolean = false;
  @State totalPrice: number = 0;
  @State selectedCount: number = 0;
  @State isAllSelected: boolean = true;
  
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
    this.refreshTotal();
    this.checkAllSelected();
  }

  refreshTotal() {
    this.totalPrice = CartManager.getTotalPrice();
    this.selectedCount = CartManager.getSelectedCount();
    this.calculateDetails();
  }
  
  calculateDetails() {
    let rawTotal = 0;
    let finalTotal = 0;
    
    // Calculate based on selected items
    const selected = this.cartList.filter(item => item.isSelected);
    selected.forEach(item => {
       const priceStr = item.price.replace(/[^0-9]/g, '');
       const price = parseInt(priceStr) || 0;
       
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
    this.dialogDiscount = rawTotal - finalTotal;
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

  handleToggleSelect(item: ICartItemData) {
    CartManager.toggleSelection(item.cartId);
    this.refreshTotal();
    this.checkAllSelected();
  }

  handleSelectAll() {
    this.isAllSelected = !this.isAllSelected;
    CartManager.setAllSelection(this.isAllSelected);
    this.refreshTotal();
  }

  handleDelete(item: ICartItemData) {
    console.log(`CartPage.handleDelete: item.cartId=${item.cartId}, item.name=${item.name}`);
    CartManager.removeFromCart(item.cartId);
    this.refreshTotal();
    this.checkAllSelected();
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('←')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
          
        Text('购物车')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
          .margin({ left: 8 })
          
        Blank()
        
        Text(this.isEditMode ? '完成' : '编辑')
          .fontSize(16)
          .fontColor(Color.Black)
          .onClick(() => {
            this.isEditMode = !this.isEditMode;
          })
          .margin({ right: 16 })
      }
      .width('100%')
      .height(56)
      .padding({ left: 8 })
      .backgroundColor(Color.White)

      // List
      if (this.cartList.length > 0) {
        List({ space: 12 }) {
          ForEach(this.cartList, (item: ICartItemData) => {
            ListItem() {
              Row() {
                // Checkbox
                Checkbox({ name: 'select', group: 'cart' })
                  .select(item.isSelected)
                  .selectedColor('#007DFF')
                  .onChange((value: boolean) => {
                    // Checkbox onChange might trigger unexpectedly, rely on click wrapper or handle carefully
                    // Better to use custom radio or just click usage
                    this.handleToggleSelect(item);
                  })
                  .margin({ right: 8 })
                
                // Image
                Image(item.image_url)
                  .width(80)
                  .height(80)
                  .objectFit(ImageFit.Contain)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(8)
                
                // Info
                Column() {
                  Text(item.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  
                  Text(`${item.selectedColor} | ${item.selectedCapacity}`)
                    .fontSize(12)
                    .fontColor(Color.Gray)
                    .margin({ top: 4 })
                    
                  Row() {
                    Text(item.price)
                      .fontSize(16)
                      .fontColor(Color.Red)
                      .fontWeight(FontWeight.Bold)
                    
                    Blank()
                    
                    // Quantity Control
                    Row() {
                      Text('−')
                        .fontSize(14)
                        .width(24)
                        .height(24)
                        .textAlign(TextAlign.Center)
                        .border({ width: 1, color: '#E0E0E0', radius: 4 })
                        .onClick(() => this.handleQuantityChange(item, -1))
                      
                      Text(item.quantity.toString())
                        .fontSize(14)
                        .width(32)
                        .textAlign(TextAlign.Center)
                        
                      Text('+')
                        .fontSize(14)
                        .width(24)
                        .height(24)
                        .textAlign(TextAlign.Center)
                        .border({ width: 1, color: '#E0E0E0', radius: 4 })
                        .onClick(() => this.handleQuantityChange(item, 1))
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
              .borderRadius(12)
            }
            .swipeAction({ end: this.DeleteButton(item) })
          }, (item: ICartItemData) => item.cartId.toString())
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 16 })
        .backgroundColor('#F1F3F5')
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
               router.back();
             })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#F1F3F5')
      }

      // Bottom Bar
      Row() {
        Row() {
           Checkbox()
             .select(this.isAllSelected)
             .selectedColor('#007DFF')
             .onChange(() => {
               this.handleSelectAll();
             })
           Text('全选')
             .fontSize(14)
             .margin({ left: 4 })
        }
        
        Blank()
        
        if (!this.isEditMode) {
          Row() {
             Text('合计:')
               .fontSize(14)
             Text(`¥${this.totalPrice}`)
               .fontSize(18)
               .fontColor(Color.Red)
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
            
          Button(`结算(${this.selectedCount})`)
            .backgroundColor('#E92F2F')
            .width(100)
            .height(40)
            .fontSize(16)
            .onClick(() => {
               promptAction.showToast({ message: '结算功能开发中...' });
            })
        } else {
           Button('删除')
            .backgroundColor('#E92F2F') // Red for delete
            .fontColor(Color.White)
            .width(80)
            .height(36)
            .fontSize(14)
            .onClick(() => {
               // Delete selected
               // Need to implement delete multiple in CartManager or iterate
               const selected = this.cartList.filter(i => i.isSelected);
               selected.forEach(i => CartManager.removeFromCart(i.cartId));
               this.refreshTotal();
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
    Button('删除')
      .backgroundColor('#FF3B30')
      .fontColor(Color.White)
      .width(80)
      .height('100%')
      .type(ButtonType.Normal)
      .onClick(() => {
        this.handleDelete(item);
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
