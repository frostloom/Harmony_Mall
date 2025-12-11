/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import ProductItem from '../viewmodel/ProductItem';
import { CommentManager } from '../common/utils/CommentManager';
import { UserManager } from '../common/utils/UserManager';
import Comment, { IComment } from '../common/bean/Comment';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';
import { CartManager } from '../common/utils/CartManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import CouponDialog from '../view/CouponDialog';

@Entry
@Component
struct ProductDetailPage {
  @State product: ProductItem | undefined = undefined;
  @State comments: IComment[] = [];
  @State commentInput: string = '';
  @State currentUsername: string = '';
  @State selectedColorIndex: number = 0;
  @State selectedCapacityIndex: number = 0;
  @State buyQuantity: number = 1;

  // New State for Favorite
  @State isFavorite: boolean = false;
  
  // Coupon Hunter
  @State hasCoupon: boolean = false;
  @State isCouponClaimed: boolean = false; // Track if claimed

  couponDialogController: CustomDialogController = new CustomDialogController({
    builder: CouponDialog({
      onReceive: () => {
        promptAction.showToast({ message: '领取成功！下单自动抵扣' });
        this.hasCoupon = false; // Stop dog animation
        this.isCouponClaimed = true; // Activate discount
      }
    }),
    autoCancel: true,
    customStyle: true
  });



  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>;
    if (params && params.product) {
      this.product = params.product as ProductItem;
      await this.loadComments();
      
      // Coupon Hunter Logic: Price > 3000
      this.checkCoupon();
    }

    // Get current user
    const user = await UserManager.getCurrentUser();
    if (user) {
      this.currentUsername = user.username;
      
      // Check favorite status
      if (this.product && this.product.id) {
         this.isFavorite = await FavoritesManager.isFavorited(this.product.id, this.currentUsername);
      }
    }
  }

  checkCoupon() {
    if (this.product && this.product.price) {
       // Parse price "¥4488" -> 4488
       const priceStr = this.product.price.replace(/[^0-9]/g, '');
       const price = parseInt(priceStr);
       if (price > 3000) {
         this.hasCoupon = true;
       }
    }
  }

  async toggleFavorite(): Promise<void> {
    if (!this.currentUsername) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }
    
    if (!this.product || !this.product.id) return;

    if (this.isFavorite) {
       const success = await FavoritesManager.removeFavorite(this.product.id, this.currentUsername);
       if (success) {
         this.isFavorite = false;
         promptAction.showToast({ message: '已取消收藏' });
       }
    } else {
       const imageUrl = typeof this.product.image_url === 'string' 
          ? this.product.image_url 
          : JSON.stringify(this.product.image_url); // Simple resource handling or need real string path? 
       
       const success = await FavoritesManager.addFavorite(
         this.product.id,
         this.product.name,
         this.product.price,
         imageUrl,
         this.currentUsername
       );
       if (success) {
         this.isFavorite = true;
         promptAction.showToast({ message: '收藏成功' });
       }
    }
  }

  async loadComments(): Promise<void> {
    if (this.product && this.product.id) {
      this.comments = await CommentManager.getCommentsByProductId(this.product.id);
      console.log('Loaded comments:', this.comments.length);
    }
  }

  async handleAddComment(): Promise<void> {
    if (!this.commentInput.trim()) {
      promptAction.showToast({
        message: '请输入评论内容',
        duration: 2000
      });
      return;
    }

    if (!this.product || !this.product.id) {
      promptAction.showToast({
        message: '商品信息错误',
        duration: 2000
      });
      return;
    }

    const success = await CommentManager.addComment(
      this.product.id,
      this.currentUsername,
      this.commentInput
    );

    if (success) {
      promptAction.showToast({
        message: '✅ 评论成功',
        duration: 1500
      });
      this.commentInput = '';
      await this.loadComments();
    } else {
      promptAction.showToast({
        message: '❌ 评论失败',
        duration: 2000
      });
    }
  }

  handleDeleteComment(commentId: string): void {
    console.log('ProductDetailPage: Delete button clicked for comment:', commentId);

    // 直接删除，不使用 Promise 的 then
    CommentManager.deleteComment(commentId).then((success: boolean) => {
      console.log('ProductDetailPage: Delete result:', success);

      if (success) {
        console.log('ProductDetailPage: Reloading comments...');
        // 直接重新加载评论列表
        this.loadComments();
      }
    });
  }

  formatTimestamp(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / 60000);
    const hours = Math.floor(diff / 3600000);
    const days = Math.floor(diff / 86400000);

    if (minutes < 1) return '刚刚';
    if (minutes < 60) return `${minutes}分钟前`;
    if (hours < 24) return `${hours}小时前`;
    if (days < 7) return `${days}天前`;

    return `${date.getMonth() + 1}-${date.getDate()}`;
  }

  // AI Dialog Controller
  dialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(),
    alignment: DialogAlignment.Bottom,
    offset: { dx: 0, dy: -20 },
    customStyle: true,
    autoCancel: true
  });

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
       // ... (keep existing Column content) ...
       Column() {
        // Navigation Bar
        Row() {
          Text('←')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              router.back();
            })
            .margin({ left: 8 })
  
          Text('商品详情')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .margin({ left: 8 })

        }
        .width(Const.FULL_WIDTH)
        .height(56)
        .backgroundColor($r('app.color.focus_color'))
        .alignItems(VerticalAlign.Center)
  
        if (this.product) {
          Scroll() {
            Column() {
              // Product Info
              Image(this.product.image_url)
                .width(Const.FULL_WIDTH)
                .height(300)
                .objectFit(ImageFit.Contain)
                .backgroundColor(Color.White)
  
              Column() {
                // Price Display Logic
                if (this.isCouponClaimed) {
                  Row() {
                     Text('¥' + (parseInt(this.product.price.replace(/[^0-9]/g, '')) - 200).toString())
                      .fontSize(24)
                      .fontColor(Color.Red)
                      .fontWeight(FontWeight.Bold)
                     
                     Text(this.product.price)
                      .fontSize(14)
                      .fontColor(Color.Gray)
                      .decoration({ type: TextDecorationType.LineThrough })
                      .margin({ left: 8, bottom: 4 })
                      
                     Text('券后价')
                      .fontSize(12)
                      .fontColor(Color.Red)
                      .border({ width: 1, color: Color.Red, radius: 2 })
                      .padding({ left: 4, right: 4 })
                      .margin({ left: 8, bottom: 4 })
                  }
                  .alignItems(VerticalAlign.Bottom)
                  .margin({ top: 16 })
                } else {
                  Text(this.product.price)
                    .fontSize(24)
                    .fontColor(Color.Red)
                    .fontWeight(FontWeight.Bold)
                    .margin({ top: 16 })
                }
  
                Text(this.product.name)
                  .fontSize(18)
                  .fontColor(Color.Black)
                  .fontWeight(FontWeight.Medium)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 8 })
  
                // Description
                if (this.product.description) {
                  Text(this.product.description)
                    .fontSize(14)
                    .fontColor('#666666')
                    .margin({ top: 8 })
                    .lineHeight(20)
                }
  
                Divider().margin({ top: 16, bottom: 16 })
  
                // Spec Selection Area
                // 1. Color Selection
                if (this.product.colors && this.product.colors.length > 0) {
                  Text('选择颜色')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.colors, (color: string, index: number) => {
                      Text(color)
                        .fontSize(14)
                        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
                        .backgroundColor(this.selectedColorIndex === index ? 'rgba(0,125,255,0.1)' : '#F5F5F5')
                        .fontColor(this.selectedColorIndex === index ? '#007DFF' : '#333333')
                        .border({ width: 1, color: this.selectedColorIndex === index ? '#007DFF' : 'transparent', radius: 4 })
                        .margin({ right: 12, bottom: 12 })
                        .onClick(() => {
                          this.selectedColorIndex = index;
                        })
                    })
                  }
                  .margin({ bottom: 16 })
                }
  
                // 2. Capacity Selection
                if (this.product.capacities && this.product.capacities.length > 0) {
                  Text('选择版本')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.capacities, (server: string, index: number) => {
                      Text(server)
                        .fontSize(14)
                        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
                        .backgroundColor(this.selectedCapacityIndex === index ? 'rgba(0,125,255,0.1)' : '#F5F5F5')
                        .fontColor(this.selectedCapacityIndex === index ? '#007DFF' : '#333333')
                        .border({ width: 1, color: this.selectedCapacityIndex === index ? '#007DFF' : 'transparent', radius: 4 })
                        .margin({ right: 12, bottom: 12 })
                        .onClick(() => {
                          this.selectedCapacityIndex = index;
                        })
                    })
                  }
                  .margin({ bottom: 16 })
                }
  
                // 3. Quantity Selection
                Row() {
                  Text('购买数量')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                  
                  Blank()
                  
                  Row() {
                    Text('−')
                      .fontSize(16)
                      .width(32)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#F5F5F5')
                      .onClick(() => {
                        if (this.buyQuantity > 1) this.buyQuantity--;
                      })
                    
                    Text(this.buyQuantity.toString())
                      .fontSize(14)
                      .width(40)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#F5F5F5')
                      .margin({ left: 1, right: 1 })
                      
                    Text('+')
                      .fontSize(16)
                      .width(32)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#F5F5F5')
                      .onClick(() => {
                        if (this.buyQuantity < 99) this.buyQuantity++;
                      })
                  }
                  .borderRadius(4)
                  .clip(true)
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
  
                // Tags (Keep existing if any)
                if (this.product.discount || this.product.promotion) {
                   Row({ space: 8 }) {
                      if (this.product.discount) {
                        Text(this.product.discount)
                          .fontSize(12)
                          .fontColor(Color.Red)
                          .padding({ left: 4, right: 4 })
                          .border({ width: 1, color: Color.Red, radius: 2 })
                      }
                      if (this.product.promotion) {
                         Text(this.product.promotion)
                          .fontSize(12)
                          .fontColor(Color.Blue)
                          .padding({ left: 4, right: 4 })
                          .border({ width: 1, color: Color.Blue, radius: 2 })
                      }
                   }
                   .margin({ top: 16 })
                }
  
                if (this.product.bonus_points) {
                   Text(this.product.bonus_points)
                    .fontSize(14)
                    .fontColor(Color.Gray)
                    .margin({ top: 8 })
                }
              }
              .width(Const.FULL_WIDTH)
              .padding(16)
              .alignItems(HorizontalAlign.Start)
              .backgroundColor(Color.White)
  
              // Comments Section
              Column() {
                Row() {
                  Text('商品评论')
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                  Text(`(${this.comments.length})`)
                    .fontSize(16)
                    .fontColor(Color.Gray)
                    .margin({ left: 8 })
                }
                .width(Const.FULL_WIDTH)
                .padding(16)
  
                // Comment List
                if (this.comments.length > 0) {
                  ForEach(this.comments, (comment: IComment) => {
                    Column() {
                      Row() {
                        Text(comment.username)
                          .fontSize(14)
                          .fontWeight(FontWeight.Bold)
                          .fontColor('#333333')
                        Blank()
                        Text(this.formatTimestamp(comment.timestamp))
                          .fontSize(12)
                          .fontColor(Color.Gray)
  
                        // Delete button - only show for current user's comments
                        if (comment.username === this.currentUsername) {
                          Text('删除')
                            .fontSize(12)
                            .fontColor('#FF6B6B')
                            .margin({ left: 12 })
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .border({ width: 1, color: '#FF6B6B', radius: 4 })
                            .onClick(() => {
                              this.handleDeleteComment(comment.id);
                            })
                        }
                      }
                      .width(Const.FULL_WIDTH)
                      .margin({ bottom: 8 })
  
                      Text(comment.content)
                        .fontSize(14)
                        .fontColor('#666666')
                        .width(Const.FULL_WIDTH)
                    }
                    .width(Const.FULL_WIDTH)
                    .padding(16)
                    .backgroundColor(Color.White)
                    .borderRadius(8)
                    .margin({ bottom: 12, left: 16, right: 16 })
                  }, (comment: IComment) => comment.id)
                } else {
                  Text('暂无评论，快来抢沙发吧~')
                    .fontSize(14)
                    .fontColor(Color.Gray)
                    .width(Const.FULL_WIDTH)
                    .textAlign(TextAlign.Center)
                    .padding(32)
                }
              }
              .width(Const.FULL_WIDTH)
              .margin({ top: 16 })
              .backgroundColor('#F1F3F5')
            }
            .width(Const.FULL_WIDTH)
            // Add padding bottom to avoid hiding behind bottom bar and floating button
            .padding({ bottom: 100 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Auto)
  
          // Comment Input
          Row() {
            TextInput({ placeholder: '说点什么吧...', text: this.commentInput })
              .layoutWeight(1)
              .height(40)
              .backgroundColor(Color.White)
              .borderRadius(20)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.commentInput = value;
              })
  
            Button('发送')
              .fontSize(14)
              .height(40)
              .backgroundColor($r('app.color.focus_color'))
              .margin({ left: 12 })
              .onClick(() => {
                this.handleAddComment();
              })
          }
          .width(Const.FULL_WIDTH)
          .padding(12)
          .backgroundColor(Color.White)
          .shadow({ radius: 8, color: '#10000000', offsetY: -2 })
        } else {
          Text('No Product Data')
            .fontSize(20)
            .fontColor(Color.Gray)
            .margin({ top: 100 })
        }
      }
      .width(Const.FULL_WIDTH)
      .height(Const.FULL_HEIGHT)

      // FIXED BOTTOM BAR (Keep as is)
      Row() {
         // ... (keep bottom bar content) ...
         Column() {
            Image($r('app.media.ic_shopping_cart')) // Cart icon
              .width(24).height(24)
            Text('购物车').fontSize(10)
         }
         .width(50)
         .alignItems(HorizontalAlign.Center)
         .onClick(() => {
            router.pushUrl({ url: 'pages/CartPage' });
         })
         
         Column() {
            // Dynamic Favorite Icon
            Image(this.isFavorite ? $r('app.media.ic_favorite') : $r('app.media.ic_favorite_gray')) 
              .width(24).height(24)
            Text('收藏').fontSize(10)
              .fontColor(this.isFavorite ? '#FFB800' : Color.Black)
         }
         .width(50)
         .alignItems(HorizontalAlign.Center)
         .onClick(() => {
            this.toggleFavorite();
         })
         .width(50)
         .alignItems(HorizontalAlign.Center)
         
         Button('加入购物车')
           .backgroundColor('#FFB800')
           .fontColor(Color.White)
           .layoutWeight(1)
           .height(40)
           .margin({ left: 8, right: 4 })
           .onClick(() => {
              if (this.product) {
                 // Ensure specs selected
                 const color = (this.product.colors && this.product.colors.length > 0) ? this.product.colors[this.selectedColorIndex] : '默认';
                 const capacity = (this.product.capacities && this.product.capacities.length > 0) ? this.product.capacities[this.selectedCapacityIndex] : '默认';
                 
                 // Handle Discounted Price for Cart
                 let finalProduct = this.product;
                 if (this.isCouponClaimed) {
                     // Create a shallow copy with updated price
                     const originalPrice = parseInt(this.product.price.replace(/[^0-9]/g, ''));
                     const newPrice = '¥' + (originalPrice - 200).toString();

                     // Manually copy properties to avoid ArkTS spread error
                     finalProduct = new ProductItem({
                        id: this.product.id,
                        name: this.product.name,
                        price: newPrice,
                        image_url: this.product.image_url,
                        categoryId: this.product.categoryId, // Added categoryId
                        colors: this.product.colors,
                        capacities: this.product.capacities,
                        description: this.product.description,
                        discount: this.product.discount,
                        promotion: this.product.promotion,
                        bonus_points: this.product.bonus_points,
                        originalPrice: this.product.price // Store original price before discount
                     });
                 }
                 
                 CartManager.addToCart(finalProduct, this.buyQuantity, color, capacity);
                 promptAction.showToast({ message: this.isCouponClaimed ? '已加入购物车 (优惠价)' : '已加入购物车' });
              }
           })
           
         Button('立即购买')
           .backgroundColor('#F92F2F')
           .fontColor(Color.White)
           .layoutWeight(1)
           .height(40)
           .margin({ left: 4, right: 8 })
           .onClick(() => {
              // Logic for buy now
              promptAction.showToast({ message: '正在跳转结算...' });
           })
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
      .shadow({ radius: 10, color: '#10000000', offsetY: -2 })
      .alignItems(VerticalAlign.Center)

      // AI Floating Panel
      AIFloatingButton({
        showSummarize: true,
        hasCoupon: this.hasCoupon,
        onCouponAction: () => {
           this.couponDialogController.open();
        },
        onChatAction: () => {
          this.dialogController.open();
        },
        onSummarizeAction: () => {
          // Prepare Summary Prompt
          let prompt = `请帮我总结一下商品"${this.product?.name}"的评论。`;
          if (this.comments.length > 0) {
            prompt += `\n精选评论内容如下：`;
            // Limit to first 10 comments to avoid token limits
            this.comments.slice(0, 10).forEach((c, index) => {
               prompt += `\n${index + 1}. ${c.content}`;
            });
          } else {
             prompt += `\n目前还没有评论，请根据商品名称简要介绍一下。`;
          }
          
          // Store in AppStorage for Dialog to auto-send
          AppStorage.SetOrCreate('ai_init_prompt', prompt);
          this.dialogController.open();
        }
      })
      .margin({ right: 20, bottom: 120 }) // Position above inputs
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F1F3F5')
  }
}
