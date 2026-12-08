import { Theme as T } from '../common/constants/Theme';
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
import inputMethod from '@ohos.inputMethod';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import ProductItem from '../viewmodel/ProductItem';
import { CommentManager } from '../common/utils/CommentManager';
import { UserManager } from '../common/utils/UserManager';
import Comment, { IComment, IReply, copyComment, copyReply } from '../common/bean/Comment';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';
import { CartManager } from '../common/utils/CartManager';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { FootprintManager } from '../common/utils/FootprintManager';
import CouponDialog from '../view/CouponDialog';
import { addCoupon, getAllCoupons, ICoupon } from '../common/utils/CouponManager';
import { IOrderItem, IPaymentPageParams } from '../common/utils/OrderManager';

@Entry
@Component
struct ProductDetailPage {
  @StorageProp('careMode') careMode: boolean = false;
  @State product: ProductItem | undefined = undefined;
  @State comments: IComment[] = [];
  @State commentInput: string = '';
  @State currentUsername: string = '';
  @State currentUserAvatar: string = '';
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
        promptAction.showToast({ message: '领取成功！已保存至我的优惠券' });
        this.hasCoupon = false; // Stop dog animation
        this.isCouponClaimed = true; // Activate discount
        
        // Save coupon to CouponManager
        const expiryDate = new Date();
        expiryDate.setDate(expiryDate.getDate() + 7); // Valid for 7 days
        
        addCoupon({
          name: '数码产品专属优惠券',
          amount: 200,
          minSpend: 3000,
          productCategory: '数码产品',
          expiryDate: expiryDate.toISOString()
        });
      }
    }),
    autoCancel: true,
    customStyle: true
  });



  // Reply states
  @State replyingToCommentId: string = '';
  @State replyingToUsername: string = '';
  @State replyInput: string = '';
  @State showReplyInput: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  // Scroller for scroll-to-top functionality
  private pageScroller: Scroller = new Scroller();

  // Force refresh counter - increment this to force UI update
  @State refreshCounter: number = 0;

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
      this.currentUserAvatar = user.avatar || '';

      // Check favorite status
      if (this.product && this.product.id) {
         this.isFavorite = await FavoritesManager.isFavorited(this.product.id, this.currentUsername);
         
         // 记录浏览足迹
         const imageUrl = typeof this.product.image_url === 'string' 
           ? this.product.image_url 
           : JSON.stringify(this.product.image_url);
         await FootprintManager.addFootprint(
           this.product.id,
           this.product.name,
           this.product.price,
           imageUrl,
           this.currentUsername
         );
      }
    }
  }

  // 解析价格字符串为数字
  private parsePrice(priceText: string): number {
    const digits = priceText.replace(/[^0-9.]/g, '');
    const num = parseFloat(digits);
    return isNaN(num) ? 0 : num;
  }

  checkCoupon() {
    if (this.product && this.product.price && this.product.id) {
       // Check if coupon was already shown for this product
       const shownProductsJson: string = AppStorage.get('couponShownProducts') as string || '[]';
       let shownProducts: string[] = [];
       try {
         shownProducts = JSON.parse(shownProductsJson) as string[];
       } catch (e) {
         shownProducts = [];
       }
       
       // If already shown for this product, don't show again
       if (shownProducts.includes(this.product.id)) {
         this.hasCoupon = false;
         return;
       }
       
       // Parse price "¥4488" -> 4488
       const price = this.parsePrice(this.product.price);
       if (price > 3000) {
         this.hasCoupon = true;
         // Mark this product as shown
         shownProducts.push(this.product.id);
         AppStorage.setOrCreate('couponShownProducts', JSON.stringify(shownProducts));
       }
    }
  }

  async toggleFavorite(): Promise<void> {
    console.info('ProductDetailPage: toggleFavorite clicked, productId:', this.product?.id, 'username:', this.currentUsername);
    if (!this.currentUsername) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }
    
    if (!this.product || !this.product.id) {
      console.info('ProductDetailPage: No product or product id');
      return;
    }

    console.info('ProductDetailPage: isFavorite:', this.isFavorite);

    if (this.isFavorite) {
       console.info('ProductDetailPage: Calling removeFavorite...');
       const success = await FavoritesManager.removeFavorite(this.product.id, this.currentUsername);
       console.info('ProductDetailPage: removeFavorite result:', success);
       if (success) {
         this.isFavorite = false;
         promptAction.showToast({ message: '已取消收藏' });
       }
    } else {
       const imageUrl = typeof this.product.image_url === 'string' 
          ? this.product.image_url 
          : JSON.stringify(this.product.image_url); // Simple resource handling or need real string path? 
       
       console.info('ProductDetailPage: Calling addFavorite...');
       const success = await FavoritesManager.addFavorite(
         this.product.id,
         this.product.name,
         this.product.price,
         imageUrl,
         this.currentUsername
       );
       console.info('ProductDetailPage: addFavorite result:', success);
       if (success) {
         this.isFavorite = true;
         promptAction.showToast({ message: '收藏成功' });
       }
    }
  }

  async loadComments(): Promise<void> {
    if (this.product && this.product.id) {
      const newComments = await CommentManager.getCommentsByProductId(this.product.id);
      // 使用新数组并增加 refreshCounter 强制触发 UI 更新
      this.comments = [...newComments];
      this.refreshCounter++;
      console.log('Loaded comments:', this.comments.length, 'refreshCounter:', this.refreshCounter);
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

    // 保存输入内容并清空输入框
    const commentContent = this.commentInput;
    this.commentInput = '';
    
    // 立即隐藏软键盘
    inputMethod.getController().stopInputSession();

    // 调用服务器发布评论
    const success = await CommentManager.addComment(
      this.product.id,
      this.currentUsername,
      commentContent,
      this.currentUserAvatar
    );

    if (success) {
      // 服务器成功后，重新加载评论列表以获取正确的 ID
      await this.loadComments();
      promptAction.showToast({
        message: '✅ 评论成功',
        duration: 1500
      });
    } else {
      // 评论失败，恢复输入内容
      this.commentInput = commentContent;
      promptAction.showToast({
        message: '❌ 评论失败，请重试',
        duration: 2000
      });
    }
  }

  async handleDeleteComment(commentId: string): Promise<void> {
    // 先调用服务器删除
    const success = await CommentManager.deleteComment(commentId);

    if (success) {
      // 服务器删除成功后，重新加载评论
      await this.loadComments();
      promptAction.showToast({ message: '删除成功' });
    } else {
      promptAction.showToast({ message: '删除失败，请重试' });
    }
  }

  async handleLikeComment(commentId: string): Promise<void> {
    console.log('handleLikeComment called for:', commentId);

    // Find the comment index
    const commentIndex = this.comments.findIndex(c => c.id === commentId);
    if (commentIndex === -1) {
      console.log('Comment not found');
      return;
    }

    // 调用服务器API
    const success = await CommentManager.toggleLike(commentId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  async handleDislikeComment(commentId: string): Promise<void> {
    console.log('handleDislikeComment called for:', commentId);

    // Find the comment index
    const commentIndex = this.comments.findIndex(c => c.id === commentId);
    if (commentIndex === -1) {
      console.log('Comment not found');
      return;
    }

    // 调用服务器API
    const success = await CommentManager.toggleDislike(commentId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  handleReplyToComment(commentId: string, username: string): void {
    this.replyingToCommentId = commentId;
    this.replyingToUsername = username;
    this.showReplyInput = true;
    this.replyInput = '';
  }

  async handleSendReply(): Promise<void> {
    if (!this.replyInput.trim()) {
      promptAction.showToast({ message: '请输入回复内容' });
      return;
    }

    // 保存输入内容
    const replyContent = this.replyInput;
    const replyingToCommentId = this.replyingToCommentId;
    const replyingToUsername = this.replyingToUsername;

    // 清空状态
    this.replyInput = '';
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';
    
    // 立即隐藏软键盘
    inputMethod.getController().stopInputSession();

    // 调用服务器保存回复
    const success = await CommentManager.addReply(
      replyingToCommentId,
      this.currentUsername,
      replyContent,
      this.currentUserAvatar,
      replyingToUsername
    );

    if (success) {
      // 服务器成功后，重新加载评论列表以获取正确的 ID
      await this.loadComments();
      promptAction.showToast({ message: '回复成功' });
    } else {
      // 回复失败，恢复输入状态
      this.replyInput = replyContent;
      this.replyingToCommentId = replyingToCommentId;
      this.replyingToUsername = replyingToUsername;
      this.showReplyInput = true;
      promptAction.showToast({ message: '回复失败，请重试' });
    }
  }

  handleCancelReply(): void {
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';
    this.replyInput = '';
    // 隐藏软键盘
    inputMethod.getController().stopInputSession();
  }

  async handleDeleteReply(commentId: string, replyId: string): Promise<void> {
    // 回复也是评论，用评论的删除 API
    const success = await CommentManager.deleteComment(replyId);

    if (success) {
      // 服务器删除成功后，重新加载评论
      await this.loadComments();
      promptAction.showToast({ message: '删除成功' });
    } else {
      promptAction.showToast({ message: '删除失败，请重试' });
    }
  }

  async handleLikeReply(commentId: string, replyId: string): Promise<void> {
    console.log('handleLikeReply called for comment:', commentId, 'reply:', replyId);

    // 回复也是评论，用评论的点赞 API
    const success = await CommentManager.toggleLike(replyId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  async handleDislikeReply(commentId: string, replyId: string): Promise<void> {
    console.log('handleDislikeReply called for comment:', commentId, 'reply:', replyId);

    // 回复也是评论，用评论的踩 API
    const success = await CommentManager.toggleDislike(replyId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  handleReplyToReply(commentId: string, replyUsername: string): void {
    this.replyingToCommentId = commentId;
    this.replyingToUsername = replyUsername;
    this.showReplyInput = true;
    this.replyInput = '';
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

  private getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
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
        // Navigation Bar with pastel macaron style
        Column() {
          Blank().height(this.getSafeTop() + 4) // safe padding for notch devices
          Row() {
            Text('←')
              .fontSize(T.font(24, this.careMode))
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .width(40)
              .height(this.careMode ? 48 : 40)
              .textAlign(TextAlign.Center)
              .onClick(() => {
                router.back();
              })
              .margin({ left: 8 })
  
            Text('商品详情')
              .fontSize(T.font(20, this.careMode))
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .margin({ left: 8 })

          }
          .width(Const.FULL_WIDTH)
          .height(this.careMode ? 56 : 48)
          .alignItems(VerticalAlign.Center)
          .padding({ bottom: 12 })
        }
        .width(Const.FULL_WIDTH)
        .linearGradient({
          angle: 135,
          colors: [
            [T.header, 0],
            [T.header, 1]
          ]
        })
        .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  
        if (this.product) {
          Scroll(this.pageScroller) {
            Column() {
              // Product Info
              Column() {
                Image(this.product.image_url)
                  .width(Const.FULL_WIDTH)
                  .height(280)
                  .objectFit(ImageFit.Contain)
                  .backgroundColor(T.header)
                  .borderRadius(20)
                  .padding({ top: 12, bottom: 12 })
              }
              .padding({ left: 16, right: 16, top: 12 })
              .backgroundColor(Color.White)
              .borderRadius(20)
              .shadow({ color: T.shadow, radius: 12, offsetY: 6 })
  
              Column() {
                // Price Display Logic
                if (this.isCouponClaimed) {
                  Row() {
                     Text('¥' + (this.parsePrice(this.product.price) - 200).toFixed(2))
                      .fontSize(T.font(26, this.careMode))
                      .fontColor(T.accent)
                      .fontWeight(FontWeight.Bold)
                     
                     Text(this.product.price)
                      .fontSize(T.font(13, this.careMode))
                      .fontColor(T.muted)
                      .decoration({ type: TextDecorationType.LineThrough })
                      .margin({ left: 8, bottom: 4 })
                      
                     Text('已领券 -¥200')
                      .fontSize(T.font(12, this.careMode))
                      .fontColor(T.accent)
                      .border({ width: 1, color: T.accent, radius: 6 })
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .margin({ left: 8, bottom: 4 })
                  }
                  .alignItems(VerticalAlign.Bottom)
                  .margin({ top: 16 })
                } else {
                  Text(this.product.price)
                    .fontSize(T.font(26, this.careMode))
                    .fontColor(T.accent)
                    .fontWeight(FontWeight.Bold)
                    .margin({ top: 16 })
                }
  
                Text(this.product.name)
                  .fontSize(T.font(18, this.careMode))
                  .fontColor(Color.Black)
                  .fontWeight(FontWeight.Medium)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 8 })
  
                // Description
                if (this.product.description) {
                  Text(this.product.description)
                    .fontSize(T.font(14, this.careMode))
                    .fontColor(T.muted)
                    .margin({ top: 8 })
                    .lineHeight(this.careMode ? 28 : 20)
                }
  
                Divider().margin({ top: 16, bottom: 16 })
  
                // Spec Selection Area
                // 1. Color Selection
                if (this.product.colors && this.product.colors.length > 0) {
                  Text('选择颜色')
                    .fontSize(T.font(15, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(T.text)
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.colors, (color: string, index: number) => {
                      Text(color)
                        .fontSize(T.font(14, this.careMode))
                        .padding({ left: 16, right: 16, top: this.careMode ? 14 : 10, bottom: this.careMode ? 14 : 10 })
                        .backgroundColor(this.selectedColorIndex === index ? T.accentSoft : T.photo)
                        .fontColor(this.selectedColorIndex === index ? T.accent : T.muted)
                        .border({ width: 1, color: this.selectedColorIndex === index ? T.accent : 'transparent', radius: 12 })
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
                    .fontSize(T.font(15, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(T.text)
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.capacities, (server: string, index: number) => {
                      Text(server)
                        .fontSize(T.font(14, this.careMode))
                        .padding({ left: 16, right: 16, top: this.careMode ? 14 : 10, bottom: this.careMode ? 14 : 10 })
                        .backgroundColor(this.selectedCapacityIndex === index ? T.accentSoft : T.photo)
                        .fontColor(this.selectedCapacityIndex === index ? T.accent : T.muted)
                        .border({ width: 1, color: this.selectedCapacityIndex === index ? T.accent : 'transparent', radius: 12 })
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
                    .fontSize(T.font(14, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(T.text)
                  
                  Blank()
                  
                  Row() {
                    Text('−')
                      .fontSize(T.font(16, this.careMode))
                      .width(this.careMode ? 48 : 32)
                      .height(this.careMode ? 48 : 32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(T.photo)
                      .onClick(() => {
                        if (this.buyQuantity > 1) this.buyQuantity--;
                      })
                    
                    Text(this.buyQuantity.toString())
                      .fontSize(T.font(14, this.careMode))
                      .width(40)
                      .height(this.careMode ? 48 : 32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(T.accentSoft)
                      .margin({ left: 1, right: 1 })
                      
                    Text('+')
                      .fontSize(T.font(16, this.careMode))
                      .width(this.careMode ? 48 : 32)
                      .height(this.careMode ? 48 : 32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(T.photo)
                      .onClick(() => {
                        if (this.buyQuantity < 99) this.buyQuantity++;
                      })
                  }
                  .borderRadius(12)
                  .clip(true)
                  .shadow({ color: T.shadow, radius: 6, offsetY: 2 })
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
  
                // Tags (Keep existing if any)
                if (this.product.discount || this.product.promotion) {
                   Row({ space: 8 }) {
                      if (this.product.discount) {
                        Text(this.product.discount)
                          .fontSize(T.font(12, this.careMode))
                          .fontColor(Color.Red)
                          .padding({ left: 4, right: 4 })
                          .border({ width: 1, color: Color.Red, radius: 2 })
                      }
                      if (this.product.promotion) {
                         Text(this.product.promotion)
                          .fontSize(T.font(12, this.careMode))
                          .fontColor(Color.Blue)
                          .padding({ left: 4, right: 4 })
                          .border({ width: 1, color: Color.Blue, radius: 2 })
                      }
                   }
                   .margin({ top: 16 })
                }
  
                if (this.product.bonus_points) {
                   Text(this.product.bonus_points)
                    .fontSize(T.font(14, this.careMode))
                    .fontColor(Color.Gray)
                    .margin({ top: 8 })
                }
              }
              .width(Const.FULL_WIDTH)
              .padding(16)
              .alignItems(HorizontalAlign.Start)
              .backgroundColor(Color.White)
  
              // Comments Section - Taobao Style
              Column() {
                // Header
                Row() {
                  Text('商品评论')
                    .fontSize(T.font(18, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(T.text)
                  Text(`(${this.comments.length})`)
                    .fontSize(T.font(16, this.careMode))
                    .fontColor(T.muted)
                    .margin({ left: 8 })
                }
                .width(Const.FULL_WIDTH)
                .padding({ left: 16, right: 16, top: 16, bottom: 12 })
                .backgroundColor(Color.White)

                // Comment Input Box
                Row() {
                  Image(this.currentUserAvatar || $r('app.media.icon'))
                    .width(36)
                    .height(36)
                    .borderRadius(18)
                    .margin({ right: 8 })

                  TextInput({
                    placeholder: '说点什么吧...',
                    text: this.commentInput
                  })
                    .layoutWeight(1)
                    .height(this.careMode ? 48 : 40)
                    .backgroundColor(T.photo)
                    .borderRadius(20)
                    .padding({ left: 16, right: 16 })
                    .enableKeyboardOnFocus(false)
                    .onChange((value: string) => {
                      this.commentInput = value;
                    })

                  Button('发送')
                    .fontSize(T.font(14, this.careMode))
                    .height(this.careMode ? 48 : 40)
                    .backgroundColor($r('app.color.focus_color'))
                    .margin({ left: 8 })
                    .onClick(() => {
                      this.handleAddComment();
                    })
                }
                .width('100%')
                .padding({ left: 16, right: 16, top: 8, bottom: 12 })
                .backgroundColor(Color.White)
                .border({ width: { bottom: 0.5 }, color: T.border })

                // Comment List
                if (this.comments.length > 0) {
                  ForEach(this.comments, (comment: IComment) => {
                    Column() {
                      // Main Comment
                      Row() {
                        // Avatar - 动态获取用户最新头像
                        CommentAvatarComponent({ username: comment.username })
                          .width(40)
                          .height(this.careMode ? 48 : 40)
                          .margin({ right: 12 })
                          .onClick(() => {
                            // 点击头像跳转到用户主页
                            if (comment.username !== this.currentUsername) {
                              router.pushUrl({
                                url: 'pages/UserProfilePage',
                                params: {
                                  username: comment.username
                                }
                              });
                            }
                          })

                        // Comment Content
                        Column() {
                          // Username and Time
                          Row() {
                            Text(comment.nickname || comment.username)
                              .fontSize(T.font(14, this.careMode))
                              .fontWeight(FontWeight.Medium)
                              .fontColor('#007DFF')
                              .onClick(() => {
                                // Navigate to user profile page when clicking username
                                if (comment.username !== this.currentUsername) {
                                  router.pushUrl({
                                    url: 'pages/UserProfilePage',
                                    params: {
                                      username: comment.username
                                    }
                                  });
                                }
                              })
                            Blank()
                            Text(this.formatTimestamp(comment.timestamp))
                              .fontSize(T.font(12, this.careMode))
                              .fontColor(T.muted)
                          }
                          .width('100%')
                          .margin({ bottom: 6 })

                          // Comment Text
                          Text(comment.content)
                            .fontSize(T.font(14, this.careMode))
                            .fontColor(T.muted)
                            .lineHeight(this.careMode ? 28 : 20)
                            .width('100%')
                            .margin({ bottom: 10 })

                          // Action Bar (Like, Dislike, Reply, Delete)
                          Row() {
                            // Like Button
                            Row({ space: 4 }) {
                              Text(comment.userVote === 'like' ? '👍' : '👍🏻')
                                .fontSize(T.font(14, this.careMode))
                              Text(comment.likes > 0 ? `${comment.likes}` : '赞')
                                .fontSize(T.font(12, this.careMode))
                                .fontColor(comment.userVote === 'like' ? T.accent : T.muted)
                            }
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .borderRadius(12)
                            .backgroundColor(comment.userVote === 'like' ? T.accentSoft : T.accentSoft)
                            .onClick(() => {
                              this.handleLikeComment(comment.id);
                            })

                            // Dislike Button
                            Row({ space: 4 }) {
                              Text(comment.userVote === 'dislike' ? '👎' : '👎🏻')
                                .fontSize(T.font(14, this.careMode))
                              Text(comment.dislikes > 0 ? `${comment.dislikes}` : '踩')
                                .fontSize(T.font(12, this.careMode))
                                .fontColor(comment.userVote === 'dislike' ? T.accent : T.muted)
                            }
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .borderRadius(12)
                            .backgroundColor(comment.userVote === 'dislike' ? T.border : T.photo)
                            .margin({ left: 8 })
                            .onClick(() => {
                              this.handleDislikeComment(comment.id);
                            })

                            // Reply Button
                            Text('回复')
                              .fontSize(T.font(12, this.careMode))
                              .fontColor(T.accent)
                              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                              .borderRadius(12)
                              .backgroundColor(T.accentSoft)
                              .margin({ left: 8 })
                              .onClick(() => {
                                this.handleReplyToComment(comment.id, comment.username);
                              })

                            Blank()

                            // Delete Button (only for own comments)
                            if (comment.username === this.currentUsername) {
                              Text('删除')
                                .fontSize(T.font(12, this.careMode))
                                .fontColor('#FF6B6B')
                                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                                .borderRadius(12)
                                .backgroundColor('#FFF0F0')
                                .onClick(() => {
                                  this.handleDeleteComment(comment.id);
                                })
                            }
                          }
                          .width('100%')
                        }
                        .layoutWeight(1)
                      }
                      .width('100%')
                      .alignItems(VerticalAlign.Top)

                      // Replies (楼中楼) - 最多显示3条
                      if (comment.replies && comment.replies.length > 0) {
                        Column() {
                          ForEach(comment.replies.slice(0, 3), (reply: IReply) => {
                            Row() {
                              // Reply Avatar - 动态获取用户最新头像
                              ReplyAvatarComponent({ username: reply.username })
                                .width(28)
                                .height(28)
                                .margin({ right: 8 })
                                .onClick(() => {
                                  // 点击头像跳转到用户主页
                                  if (reply.username !== this.currentUsername) {
                                    router.pushUrl({
                                      url: 'pages/UserProfilePage',
                                      params: {
                                        username: reply.username
                                      }
                                    });
                                  }
                                })

                              Column() {
                                // Reply Header
                                Row() {
                                  Text(reply.nickname || reply.username)
                                    .fontSize(T.font(13, this.careMode))
                                    .fontWeight(FontWeight.Medium)
                                    .fontColor(T.text)
                                    .onClick(() => {
                                      // Navigate to user profile page when clicking username
                                      if (reply.username !== this.currentUsername) {
                                        router.pushUrl({
                                          url: 'pages/UserProfilePage',
                                          params: {
                                            username: reply.username
                                          }
                                        });
                                      }
                                    })
                                  if (reply.replyToUsername) {
                                    Text(' 回复 ')
                                      .fontSize(T.font(12, this.careMode))
                                      .fontColor(T.muted)
                                    Text(reply.replyToNickname || reply.replyToUsername)
                                      .fontSize(T.font(13, this.careMode))
                                      .fontWeight(FontWeight.Medium)
                                      .fontColor(T.text)
                                      .onClick(() => {
                                        // Navigate to replied user's profile page
                                        if (reply.replyToUsername && reply.replyToUsername !== this.currentUsername) {
                                          router.pushUrl({
                                            url: 'pages/UserProfilePage',
                                            params: {
                                              username: reply.replyToUsername
                                            }
                                          });
                                        }
                                      })
                                  }
                                  Blank()
                                  Text(this.formatTimestamp(reply.timestamp))
                                    .fontSize(T.font(11, this.careMode))
                                    .fontColor(T.muted)
                                }
                                .width('100%')
                                .margin({ bottom: 4 })

                                // Reply Content
                                Text(reply.content)
                                  .fontSize(T.font(13, this.careMode))
                                  .fontColor(T.muted)
                                  .lineHeight(18)
                                  .width('100%')
                                  .margin({ bottom: 8 })

                                // Reply Action Bar (Like, Dislike, Reply, Delete)
                                Row() {
                                  // Like Button
                                  Row({ space: 4 }) {
                                    Text(reply.userVote === 'like' ? '👍' : '👍🏻')
                                      .fontSize(T.font(12, this.careMode))
                                    Text(reply.likes > 0 ? `${reply.likes}` : '赞')
                                      .fontSize(T.font(11, this.careMode))
                                      .fontColor(reply.userVote === 'like' ? T.accent : T.muted)
                                  }
                                  .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                  .borderRadius(10)
                                  .backgroundColor(reply.userVote === 'like' ? T.accentSoft : T.accentSoft)
                                  .onClick(() => {
                                    this.handleLikeReply(comment.id, reply.id);
                                  })

                                  // Dislike Button
                                  Row({ space: 4 }) {
                                    Text(reply.userVote === 'dislike' ? '👎' : '👎🏻')
                                      .fontSize(T.font(12, this.careMode))
                                    Text(reply.dislikes > 0 ? `${reply.dislikes}` : '踩')
                                      .fontSize(T.font(11, this.careMode))
                                      .fontColor(reply.userVote === 'dislike' ? T.accent : T.muted)
                                  }
                                  .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                  .borderRadius(10)
                                  .backgroundColor(reply.userVote === 'dislike' ? T.border : T.photo)
                                  .margin({ left: 6 })
                                  .onClick(() => {
                                    this.handleDislikeReply(comment.id, reply.id);
                                  })

                                  // Reply to Reply Button
                                  Text('回复')
                                    .fontSize(T.font(11, this.careMode))
                                    .fontColor(T.accent)
                                    .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                    .borderRadius(10)
                                    .backgroundColor(T.accentSoft)
                                    .margin({ left: 6 })
                                    .onClick(() => {
                                      this.handleReplyToReply(comment.id, reply.username);
                                    })

                                  Blank()

                                  // Delete Reply Button
                                  if (reply.username === this.currentUsername) {
                                    Text('删除')
                                      .fontSize(T.font(11, this.careMode))
                                      .fontColor('#FF6B6B')
                                      .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                      .borderRadius(10)
                                      .backgroundColor('#FFF0F0')
                                      .onClick(() => {
                                        this.handleDeleteReply(comment.id, reply.id);
                                      })
                                  }
                                }
                                .width('100%')
                              }
                              .layoutWeight(1)
                            }
                            .width('100%')
                            .padding({ top: 8, bottom: 8 })
                            .alignItems(VerticalAlign.Top)
                          }, (reply: IReply) => reply.id + '_' + this.refreshCounter)
                          
                          // 查看更多回复按钮
                          if (comment.replies.length > 3) {
                            Row() {
                              Text(`查看全部 ${comment.replies.length} 条回复`)
                                .fontSize(T.font(13, this.careMode))
                                .fontColor(T.accent)
                              Text(' >')
                                .fontSize(T.font(13, this.careMode))
                                .fontColor(T.accent)
                            }
                            .width('100%')
                            .justifyContent(FlexAlign.Center)
                            .padding({ top: 10, bottom: 6 })
                            .onClick(() => {
                              router.pushUrl({
                                url: 'pages/CommentDetailPage',
                                params: {
                                  comment: comment,
                                  productId: this.product?.id,
                                  currentUsername: this.currentUsername,
                                  currentUserAvatar: this.currentUserAvatar
                                }
                              });
                            })
                          }
                        }
                        .width('100%')
                        .padding({ left: 52, top: 8, bottom: 8 })
                        .backgroundColor(T.photo)
                        .borderRadius(8)
                        .margin({ top: 8 })
                      }

                      // Reply Input (show when replying to this comment)
                      if (this.showReplyInput && this.replyingToCommentId === comment.id) {
                        Column() {
                          Row() {
                            Text(`回复 ${this.replyingToUsername}`)
                              .fontSize(T.font(13, this.careMode))
                              .fontColor(T.muted)
                            Blank()
                            Text('取消')
                              .fontSize(T.font(13, this.careMode))
                              .fontColor(T.accent)
                              .onClick(() => {
                                this.handleCancelReply();
                              })
                          }
                          .width('100%')
                          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                          .backgroundColor(T.header)

                          Row() {
                            Image(this.currentUserAvatar || $r('app.media.icon'))
                              .width(this.careMode ? 48 : 32)
                              .height(this.careMode ? 48 : 32)
                              .borderRadius(16)
                              .margin({ right: 8 })

                            TextInput({
                              placeholder: '说点什么...',
                              text: this.replyInput
                            })
                              .layoutWeight(1)
                              .height(36)
                              .backgroundColor(T.photo)
                              .borderRadius(18)
                              .padding({ left: 12, right: 12 })
                              .enableKeyboardOnFocus(false)
                              .onChange((value: string) => {
                                this.replyInput = value;
                              })

                            Button('回复')
                              .fontSize(T.font(13, this.careMode))
                              .height(36)
                              .backgroundColor($r('app.color.focus_color'))
                              .margin({ left: 8 })
                              .onClick(() => {
                                this.handleSendReply();
                              })
                          }
                          .width('100%')
                          .padding(12)
                        }
                        .width('100%')
                        .backgroundColor(T.header)
                        .margin({ top: 8 })
                        .borderRadius(8)
                      }
                    }
                    .width('100%')
                    .padding(16)
                    .backgroundColor(Color.White)
                    .border({ width: { bottom: 0.5 }, color: T.border })
                  }, (comment: IComment) => comment.id + '_' + this.refreshCounter)
                } else {
                  Column() {
                    Text('暂无评论，快来抢沙发吧~')
                      .fontSize(T.font(14, this.careMode))
                      .fontColor(T.muted)
                      .margin({ top: 40, bottom: 40 })
                  }
                  .width('100%')
                  .backgroundColor(Color.White)
                }
              }
              .width(Const.FULL_WIDTH)
              .margin({ top: 12 })
              .backgroundColor(Color.White)
            }
            .width(Const.FULL_WIDTH)
            // Add padding bottom to avoid hiding behind bottom bar and floating button
            .padding({ bottom: 100 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Auto)
        } else {
          Text('No Product Data')
            .fontSize(T.font(20, this.careMode))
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
            Image($r('app.media.ic_tab_cart')) // Cart icon
              .width(24).height(24)
            Text('购物车').fontSize(T.font(10, this.careMode))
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
            Text('收藏').fontSize(T.font(10, this.careMode))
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
           .backgroundColor(T.accentSoft)
           .fontColor(T.accent)
           .fontSize(this.careMode ? 18 : 14)
           .layoutWeight(1)
           .height(this.careMode ? 48 : 40)
           .margin({ left: 8, right: 4 })
           .onClick(async () => {
              if (this.product) {
                 // Ensure specs selected
                 const color = (this.product.colors && this.product.colors.length > 0) ? this.product.colors[this.selectedColorIndex] : '默认';
                 const capacity = (this.product.capacities && this.product.capacities.length > 0) ? this.product.capacities[this.selectedCapacityIndex] : '默认';
                 
                 // 加入购物车时使用原价，优惠券折扣在结算时计算
                 const saved = await CartManager.addToCart(this.product, this.buyQuantity, color, capacity);
                 promptAction.showToast({ message: saved ? '已加入购物车' : '加入失败，请重试' });
              }
           })
           
         Button('立即购买')
           .backgroundColor(T.accent)
           .fontSize(this.careMode ? 18 : 14)
           .fontColor(Color.White)
           .layoutWeight(1)
           .height(this.careMode ? 48 : 40)
           .margin({ left: 4, right: 8 })
           .onClick(async () => {
             if (!this.product) {
               promptAction.showToast({ message: '请选择商品' });
               return;
             }

             const color = (this.product.colors && this.product.colors.length > 0) ? this.product.colors[this.selectedColorIndex] : '默认';
             const capacity = (this.product.capacities && this.product.capacities.length > 0) ? this.product.capacities[this.selectedCapacityIndex] : '默认';

             // 计算原始价格
             const originalPrice = this.parsePrice(this.product.price);
             const totalPrice = originalPrice * this.buyQuantity;

             // 查询可用优惠券（从CouponManager获取）
             let suggestedCoupon = 0;
             try {
               const coupons = await getAllCoupons();
               // 找到最大可用优惠券金额（满足门槛且未过期的）
               const now = new Date();
               for (const coupon of coupons) {
                 // 检查是否已使用
                 if (coupon.isUsed) {
                   continue;
                 }
                 // 检查是否过期
                 if (coupon.expiryDate) {
                   const expiry = new Date(coupon.expiryDate);
                   if (expiry < now) {
                     continue;
                   }
                 }
                 // 检查是否满足门槛
                 if (totalPrice >= coupon.minSpend) {
                   if (coupon.amount > suggestedCoupon) {
                     suggestedCoupon = coupon.amount;
                   }
                 }
               }
             } catch (e) {
               console.error('获取优惠券失败:', JSON.stringify(e));
             }

             // 如果在当前商品页领取了优惠券，也考虑进去
             if (this.isCouponClaimed && 200 > suggestedCoupon) {
               suggestedCoupon = 200;
             }

             const item: IOrderItem = {
               id: this.product.id,
               name: this.product.name,
               price: this.product.price, // 传递原价，让支付页面计算折扣
               quantity: this.buyQuantity,
               selectedColor: color,
               selectedCapacity: capacity
             };

             const paymentParams: IPaymentPageParams = {
               items: [item],
               baseTotal: totalPrice,
               appliedDiscount: 0, // 不预先扣除，让支付页面根据用户选择决定
               suggestedCouponAmount: suggestedCoupon,
               fromCart: false,
               paymentMethod: 'wechat'
             };

             router.pushUrl({
               url: 'pages/PaymentPage',
               params: paymentParams
             });
           })
      }
      .width('100%')
      .height(this.careMode ? 72 : 60)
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
        },
        onBackToTopAction: () => {
          this.pageScroller.scrollTo({
            xOffset: 0,
            yOffset: 0,
            animation: { duration: 500, curve: Curve.FastOutSlowIn }
          });
        }
      })

    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor(T.background)
  }
}

/**
 * Component to dynamically fetch and display comment author's avatar
 */
@Component
struct CommentAvatarComponent {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop username: string;
  @State avatarUrl: string = '';

  async aboutToAppear(): Promise<void> {
    try {
      const userInfo = await UserManager.getUserInfo(this.username);
      if (userInfo && userInfo.avatar) {
        this.avatarUrl = userInfo.avatar;
      }
    } catch (err) {
      console.log('Failed to load user avatar:', err);
    }
  }

  build() {
    Stack() {
      // Default icon
      Image($r('app.media.icon'))
        .width('100%')
        .height('100%')
        .borderRadius(20)

      // User avatar (if exists)
      if (this.avatarUrl) {
        Image(this.avatarUrl)
          .width('100%')
          .height('100%')
          .borderRadius(20)
          .objectFit(ImageFit.Cover)
      }
    }
  }
}

/**
 * Component to dynamically fetch and display reply author's avatar
 */
@Component
struct ReplyAvatarComponent {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop username: string;
  @State avatarUrl: string = '';

  async aboutToAppear(): Promise<void> {
    try {
      const userInfo = await UserManager.getUserInfo(this.username);
      if (userInfo && userInfo.avatar) {
        this.avatarUrl = userInfo.avatar;
      }
    } catch (err) {
      console.log('Failed to load user avatar:', err);
    }
  }

  build() {
    Stack() {
      // Default icon
      Image($r('app.media.icon'))
        .width('100%')
        .height('100%')
        .borderRadius(14)

      // User avatar (if exists)
      if (this.avatarUrl) {
        Image(this.avatarUrl)
          .width('100%')
          .height('100%')
          .borderRadius(14)
          .objectFit(ImageFit.Cover)
      }
    }
  }
}
