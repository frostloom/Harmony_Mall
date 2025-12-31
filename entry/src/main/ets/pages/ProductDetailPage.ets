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
       const priceStr = this.product.price.replace(/[^0-9]/g, '');
       const price = parseInt(priceStr);
       if (price > 3000) {
         this.hasCoupon = true;
         // Mark this product as shown
         shownProducts.push(this.product.id);
         AppStorage.setOrCreate('couponShownProducts', JSON.stringify(shownProducts));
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
      const newComments = await CommentManager.getCommentsByProductId(this.product.id);
      // Assign directly, no need for slice since it's already a new array from database
      this.comments = newComments;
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

    // 1. 立即创建新评论对象并添加到本地状态
    const newComment: IComment = {
      id: Date.now().toString(),
      productId: this.product.id,
      username: this.currentUsername,
      avatar: this.currentUserAvatar,
      content: this.commentInput,
      timestamp: Date.now(),
      likes: 0,
      dislikes: 0,
      likedBy: [],
      dislikedBy: [],
      replies: []
    };

    // 2. 立即更新UI（添加到数组开头，最新评论在上面）
    const temp: IComment[] = [newComment];
    for (let i = 0; i < this.comments.length; i++) {
      temp.push(this.comments[i]);
    }
    this.comments = temp;
    this.refreshCounter++;

    // 3. 清空输入框
    const commentContent = this.commentInput;
    this.commentInput = '';

    // 4. 显示成功提示
    promptAction.showToast({
      message: '✅ 评论成功',
      duration: 1500
    });

    // 5. 后台保存到数据库
    const success = await CommentManager.addComment(
      this.product.id,
      this.currentUsername,
      commentContent,
      this.currentUserAvatar
    );

    if (!success) {
      // 如果保存失败，从列表中移除
      this.comments = this.comments.filter(c => c.id !== newComment.id);
      promptAction.showToast({
        message: '❌ 评论失败，请重试',
        duration: 2000
      });
    }
  }

  async handleDeleteComment(commentId: string): Promise<void> {
    // 1. 立即从本地状态中删除
    this.comments = this.comments.filter(c => c.id !== commentId);

    // 2. 显示成功提示
    promptAction.showToast({ message: '删除成功' });

    // 3. 后台从数据库删除
    const success = await CommentManager.deleteComment(commentId);

    if (!success) {
      // 如果删除失败，重新加载评论
      await this.loadComments();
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

    // Get the comment
    const comment = this.comments[commentIndex];
    console.log('Current likes:', comment.likes, 'likedBy:', comment.likedBy);

    // Initialize arrays if undefined
    if (!comment.likedBy) comment.likedBy = [];
    if (!comment.dislikedBy) comment.dislikedBy = [];

    // Remove from dislike if exists
    const dislikeIndex = comment.dislikedBy.indexOf(this.currentUsername);
    if (dislikeIndex > -1) {
      comment.dislikedBy.splice(dislikeIndex, 1);
      comment.dislikes = Math.max(0, (comment.dislikes || 0) - 1);
    }

    // Toggle like
    const likeIndex = comment.likedBy.indexOf(this.currentUsername);
    if (likeIndex > -1) {
      // Remove like (撤销点赞)
      comment.likedBy.splice(likeIndex, 1);
      comment.likes = Math.max(0, (comment.likes || 0) - 1);
      console.log('Removed like, new likes:', comment.likes);
    } else {
      // Add like (点赞)
      comment.likedBy.push(this.currentUsername);
      comment.likes = (comment.likes || 0) + 1;
      console.log('Added like, new likes:', comment.likes);
    }

    // Force UI update by incrementing refresh counter
    this.refreshCounter++;

    console.log('UI updated, new likes:', this.comments[commentIndex].likes, 'refreshCounter:', this.refreshCounter);

    // Save to database in background
    await CommentManager.toggleLike(commentId, this.currentUsername);
  }

  async handleDislikeComment(commentId: string): Promise<void> {
    console.log('handleDislikeComment called for:', commentId);

    // Find the comment index
    const commentIndex = this.comments.findIndex(c => c.id === commentId);
    if (commentIndex === -1) {
      console.log('Comment not found');
      return;
    }

    // Get the comment
    const comment = this.comments[commentIndex];
    console.log('Current dislikes:', comment.dislikes, 'dislikedBy:', comment.dislikedBy);

    // Initialize arrays if undefined
    if (!comment.likedBy) comment.likedBy = [];
    if (!comment.dislikedBy) comment.dislikedBy = [];

    // Remove from like if exists
    const likeIndex = comment.likedBy.indexOf(this.currentUsername);
    if (likeIndex > -1) {
      comment.likedBy.splice(likeIndex, 1);
      comment.likes = Math.max(0, (comment.likes || 0) - 1);
    }

    // Toggle dislike
    const dislikeIndex = comment.dislikedBy.indexOf(this.currentUsername);
    if (dislikeIndex > -1) {
      // Remove dislike (撤销点踩)
      comment.dislikedBy.splice(dislikeIndex, 1);
      comment.dislikes = Math.max(0, (comment.dislikes || 0) - 1);
      console.log('Removed dislike, new dislikes:', comment.dislikes);
    } else {
      // Add dislike (点踩)
      comment.dislikedBy.push(this.currentUsername);
      comment.dislikes = (comment.dislikes || 0) + 1;
      console.log('Added dislike, new dislikes:', comment.dislikes);
    }

    // Force UI update by incrementing refresh counter
    this.refreshCounter++;

    console.log('UI updated, new dislikes:', this.comments[commentIndex].dislikes, 'refreshCounter:', this.refreshCounter);

    // Save to database in background
    await CommentManager.toggleDislike(commentId, this.currentUsername);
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

    // 1. 找到要回复的评论
    const comment = this.comments.find(c => c.id === this.replyingToCommentId);
    if (!comment) {
      promptAction.showToast({ message: '评论不存在' });
      return;
    }

    // 2. 立即创建新回复对象
    const newReply: IReply = {
      id: Date.now().toString(),
      commentId: this.replyingToCommentId,
      username: this.currentUsername,
      avatar: this.currentUserAvatar,
      content: this.replyInput,
      timestamp: Date.now(),
      replyToUsername: this.replyingToUsername,
      likes: 0,
      dislikes: 0,
      likedBy: [],
      dislikedBy: []
    };

    // 3. 立即添加到本地状态 - 创建新的 replies 数组
    if (!comment.replies) {
      comment.replies = [];
    }

    // 创建新的 replies 数组引用
    const newReplies: IReply[] = [];
    for (let i = 0; i < comment.replies.length; i++) {
      newReplies.push(comment.replies[i]);
    }
    newReplies.push(newReply);
    comment.replies = newReplies;

    // 4. 触发UI更新
    this.refreshCounter++;

    console.log('Reply added, total replies:', comment.replies.length, 'refreshCounter:', this.refreshCounter);

    // 5. 保存输入内容并清空状态
    const replyContent = this.replyInput;
    const replyingToCommentId = this.replyingToCommentId;
    const replyingToUsername = this.replyingToUsername;

    this.replyInput = '';
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';

    // 6. 显示成功提示
    promptAction.showToast({ message: '回复成功' });

    // 7. 后台保存到数据库
    const success = await CommentManager.addReply(
      replyingToCommentId,
      this.currentUsername,
      replyContent,
      this.currentUserAvatar,
      replyingToUsername
    );

    if (!success) {
      // 如果保存失败，从列表中移除
      const failedComment = this.comments.find(c => c.id === replyingToCommentId);
      if (failedComment && failedComment.replies) {
        failedComment.replies = failedComment.replies.filter(r => r.id !== newReply.id);
        this.refreshCounter++;
      }
      promptAction.showToast({ message: '回复失败，请重试' });
    }
  }

  handleCancelReply(): void {
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';
    this.replyInput = '';
  }

  async handleDeleteReply(commentId: string, replyId: string): Promise<void> {
    // 1. 找到评论
    const comment = this.comments.find(c => c.id === commentId);
    if (!comment || !comment.replies) return;

    // 2. 立即从本地状态中删除回复
    comment.replies = comment.replies.filter(r => r.id !== replyId);

    // 3. 触发UI更新
    this.refreshCounter++;

    // 4. 显示成功提示
    promptAction.showToast({ message: '删除成功' });

    // 5. 后台从数据库删除
    const success = await CommentManager.deleteReply(commentId, replyId);

    if (!success) {
      // 如果删除失败，重新加载评论
      await this.loadComments();
      promptAction.showToast({ message: '删除失败，请重试' });
    }
  }

  async handleLikeReply(commentId: string, replyId: string): Promise<void> {
    console.log('handleLikeReply called for comment:', commentId, 'reply:', replyId);

    // Find the comment index
    const commentIndex = this.comments.findIndex(c => c.id === commentId);
    if (commentIndex === -1 || !this.comments[commentIndex].replies) {
      console.log('Comment or replies not found');
      return;
    }

    const comment = this.comments[commentIndex];
    const replyIndex = comment.replies.findIndex(r => r.id === replyId);
    if (replyIndex === -1) {
      console.log('Reply not found');
      return;
    }

    const reply = comment.replies[replyIndex];
    console.log('Current reply likes:', reply.likes, 'likedBy:', reply.likedBy);

    // Initialize arrays if undefined
    if (!reply.likedBy) reply.likedBy = [];
    if (!reply.dislikedBy) reply.dislikedBy = [];

    // Remove from dislike if exists
    const dislikeIndex = reply.dislikedBy.indexOf(this.currentUsername);
    if (dislikeIndex > -1) {
      reply.dislikedBy.splice(dislikeIndex, 1);
      reply.dislikes = Math.max(0, (reply.dislikes || 0) - 1);
    }

    // Toggle like
    const likeIndex = reply.likedBy.indexOf(this.currentUsername);
    if (likeIndex > -1) {
      // Remove like (撤销点赞)
      reply.likedBy.splice(likeIndex, 1);
      reply.likes = Math.max(0, (reply.likes || 0) - 1);
      console.log('Removed reply like, new likes:', reply.likes);
    } else {
      // Add like (点赞)
      reply.likedBy.push(this.currentUsername);
      reply.likes = (reply.likes || 0) + 1;
      console.log('Added reply like, new likes:', reply.likes);
    }

    // Force UI update
    this.refreshCounter++;

    console.log('UI updated, new reply likes:', this.comments[commentIndex].replies[replyIndex].likes, 'refreshCounter:', this.refreshCounter);

    // Save to database in background
    await CommentManager.toggleReplyLike(commentId, replyId, this.currentUsername);
  }

  async handleDislikeReply(commentId: string, replyId: string): Promise<void> {
    console.log('handleDislikeReply called for comment:', commentId, 'reply:', replyId);

    // Find the comment index
    const commentIndex = this.comments.findIndex(c => c.id === commentId);
    if (commentIndex === -1 || !this.comments[commentIndex].replies) {
      console.log('Comment or replies not found');
      return;
    }

    const comment = this.comments[commentIndex];
    const replyIndex = comment.replies.findIndex(r => r.id === replyId);
    if (replyIndex === -1) {
      console.log('Reply not found');
      return;
    }

    const reply = comment.replies[replyIndex];
    console.log('Current reply dislikes:', reply.dislikes, 'dislikedBy:', reply.dislikedBy);

    // Initialize arrays if undefined
    if (!reply.likedBy) reply.likedBy = [];
    if (!reply.dislikedBy) reply.dislikedBy = [];

    // Remove from like if exists
    const likeIndex = reply.likedBy.indexOf(this.currentUsername);
    if (likeIndex > -1) {
      reply.likedBy.splice(likeIndex, 1);
      reply.likes = Math.max(0, (reply.likes || 0) - 1);
    }

    // Toggle dislike
    const dislikeIndex = reply.dislikedBy.indexOf(this.currentUsername);
    if (dislikeIndex > -1) {
      // Remove dislike (撤销点踩)
      reply.dislikedBy.splice(dislikeIndex, 1);
      reply.dislikes = Math.max(0, (reply.dislikes || 0) - 1);
      console.log('Removed reply dislike, new dislikes:', reply.dislikes);
    } else {
      // Add dislike (点踩)
      reply.dislikedBy.push(this.currentUsername);
      reply.dislikes = (reply.dislikes || 0) + 1;
      console.log('Added reply dislike, new dislikes:', reply.dislikes);
    }

    // Force UI update
    this.refreshCounter++;

    console.log('UI updated, new reply dislikes:', this.comments[commentIndex].replies[replyIndex].dislikes, 'refreshCounter:', this.refreshCounter);

    // Save to database in background
    await CommentManager.toggleReplyDislike(commentId, replyId, this.currentUsername);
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
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#5A3E5E')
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
              .fontColor('#5A3E5E')
              .margin({ left: 8 })

          }
          .width(Const.FULL_WIDTH)
          .height(48)
          .alignItems(VerticalAlign.Center)
          .padding({ bottom: 12 })
        }
        .width(Const.FULL_WIDTH)
        .linearGradient({
          angle: 135,
          colors: [
            ['#FFE5F1', 0],
            ['#FFF6E6', 1]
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
                  .backgroundColor('#FFF8F2')
                  .borderRadius(20)
                  .padding({ top: 12, bottom: 12 })
              }
              .padding({ left: 16, right: 16, top: 12 })
              .backgroundColor(Color.White)
              .borderRadius(20)
              .shadow({ color: 'rgba(0,0,0,0.05)', radius: 12, offsetY: 6 })
  
              Column() {
                // Price Display Logic
                if (this.isCouponClaimed) {
                  Row() {
                     Text('¥' + (parseInt(this.product.price.replace(/[^0-9]/g, '')) - 200).toString())
                      .fontSize(26)
                      .fontColor('#FF6F61')
                      .fontWeight(FontWeight.Bold)
                     
                     Text(this.product.price)
                      .fontSize(13)
                      .fontColor('#999999')
                      .decoration({ type: TextDecorationType.LineThrough })
                      .margin({ left: 8, bottom: 4 })
                      
                     Text('已领券 -¥200')
                      .fontSize(12)
                      .fontColor('#FF6F61')
                      .border({ width: 1, color: '#FF6F61', radius: 6 })
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .margin({ left: 8, bottom: 4 })
                  }
                  .alignItems(VerticalAlign.Bottom)
                  .margin({ top: 16 })
                } else {
                  Text(this.product.price)
                    .fontSize(26)
                    .fontColor('#FF6F61')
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
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#5A3E5E')
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.colors, (color: string, index: number) => {
                      Text(color)
                        .fontSize(14)
                        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                        .backgroundColor(this.selectedColorIndex === index ? '#FFE7F1' : '#F6F6F6')
                        .fontColor(this.selectedColorIndex === index ? '#FF6F92' : '#555555')
                        .border({ width: 1, color: this.selectedColorIndex === index ? '#FF8FB1' : 'transparent', radius: 12 })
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
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#5A3E5E')
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.capacities, (server: string, index: number) => {
                      Text(server)
                        .fontSize(14)
                        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                        .backgroundColor(this.selectedCapacityIndex === index ? '#E7F6FF' : '#F6F6F6')
                        .fontColor(this.selectedCapacityIndex === index ? '#4AA3FF' : '#555555')
                        .border({ width: 1, color: this.selectedCapacityIndex === index ? '#7BC4FF' : 'transparent', radius: 12 })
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
                    .fontColor('#5A3E5E')
                  
                  Blank()
                  
                  Row() {
                    Text('−')
                      .fontSize(16)
                      .width(32)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#F6F6F6')
                      .onClick(() => {
                        if (this.buyQuantity > 1) this.buyQuantity--;
                      })
                    
                    Text(this.buyQuantity.toString())
                      .fontSize(14)
                      .width(40)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#FFF4E0')
                      .margin({ left: 1, right: 1 })
                      
                    Text('+')
                      .fontSize(16)
                      .width(32)
                      .height(32)
                      .textAlign(TextAlign.Center)
                      .backgroundColor('#F6F6F6')
                      .onClick(() => {
                        if (this.buyQuantity < 99) this.buyQuantity++;
                      })
                  }
                  .borderRadius(12)
                  .clip(true)
                  .shadow({ color: 'rgba(0,0,0,0.03)', radius: 6, offsetY: 2 })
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
  
              // Comments Section - Taobao Style
              Column() {
                // Header
                Row() {
                  Text('商品评论')
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')
                  Text(`(${this.comments.length})`)
                    .fontSize(16)
                    .fontColor('#999999')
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
                    .height(40)
                    .backgroundColor('#F5F5F5')
                    .borderRadius(20)
                    .padding({ left: 16, right: 16 })
                    .onChange((value: string) => {
                      this.commentInput = value;
                    })

                  Button('发送')
                    .fontSize(14)
                    .height(40)
                    .backgroundColor($r('app.color.focus_color'))
                    .margin({ left: 8 })
                    .onClick(() => {
                      this.handleAddComment();
                    })
                }
                .width('100%')
                .padding({ left: 16, right: 16, top: 8, bottom: 12 })
                .backgroundColor(Color.White)
                .border({ width: { bottom: 0.5 }, color: '#E8E8E8' })

                // Comment List
                if (this.comments.length > 0) {
                  ForEach(this.comments, (comment: IComment) => {
                    Column() {
                      // Main Comment
                      Row() {
                        // Avatar - 动态获取用户最新头像
                        CommentAvatarComponent({ username: comment.username })
                          .width(40)
                          .height(40)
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
                            Text(comment.username)
                              .fontSize(14)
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
                              .fontSize(12)
                              .fontColor('#999999')
                          }
                          .width('100%')
                          .margin({ bottom: 6 })

                          // Comment Text
                          Text(comment.content)
                            .fontSize(14)
                            .fontColor('#666666')
                            .lineHeight(20)
                            .width('100%')
                            .margin({ bottom: 10 })

                          // Action Bar (Like, Dislike, Reply, Delete)
                          Row() {
                            // Like Button
                            Row({ space: 4 }) {
                              Text(comment.likedBy && comment.likedBy.includes(this.currentUsername) ? '👍' : '👍🏻')
                                .fontSize(14)
                              Text(comment.likes > 0 ? `${comment.likes}` : '赞')
                                .fontSize(12)
                                .fontColor(comment.likedBy && comment.likedBy.includes(this.currentUsername) ? '#FF6B00' : '#999999')
                            }
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .borderRadius(12)
                            .backgroundColor('#FFE7F1')
                            .onClick(() => {
                              this.handleLikeComment(comment.id);
                            })

                            // Dislike Button
                            Row({ space: 4 }) {
                              Text(comment.dislikedBy && comment.dislikedBy.includes(this.currentUsername) ? '👎' : '👎🏻')
                                .fontSize(14)
                              if (comment.dislikes > 0) {
                                Text(`${comment.dislikes}`)
                                  .fontSize(12)
                                  .fontColor('#999999')
                              }
                            }
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .borderRadius(12)
                            .backgroundColor('#F6F6F6')
                            .margin({ left: 8 })
                            .onClick(() => {
                              this.handleDislikeComment(comment.id);
                            })

                            // Reply Button
                            Text('回复')
                              .fontSize(12)
                              .fontColor('#FF6F92')
                              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                              .borderRadius(12)
                              .backgroundColor('#FFE7F1')
                              .margin({ left: 8 })
                              .onClick(() => {
                                this.handleReplyToComment(comment.id, comment.username);
                              })

                            Blank()

                            // Delete Button (only for own comments)
                            if (comment.username === this.currentUsername) {
                              Text('删除')
                                .fontSize(12)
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

                      // Replies (楼中楼)
                      if (comment.replies && comment.replies.length > 0) {
                        Column() {
                          ForEach(comment.replies, (reply: IReply) => {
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
                                  Text(reply.username)
                                    .fontSize(13)
                                    .fontWeight(FontWeight.Medium)
                                    .fontColor('#333333')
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
                                      .fontSize(12)
                                      .fontColor('#999999')
                                    Text(reply.replyToUsername)
                                      .fontSize(13)
                                      .fontWeight(FontWeight.Medium)
                                      .fontColor('#333333')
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
                                    .fontSize(11)
                                    .fontColor('#999999')
                                }
                                .width('100%')
                                .margin({ bottom: 4 })

                                // Reply Content
                                Text(reply.content)
                                  .fontSize(13)
                                  .fontColor('#666666')
                                  .lineHeight(18)
                                  .width('100%')
                                  .margin({ bottom: 8 })

                                // Reply Action Bar (Like, Dislike, Reply, Delete)
                                Row() {
                                  // Like Button
                                  Row({ space: 4 }) {
                                    Text(reply.likedBy && reply.likedBy.includes(this.currentUsername) ? '👍' : '👍🏻')
                                      .fontSize(12)
                                    Text(reply.likes > 0 ? `${reply.likes}` : '赞')
                                      .fontSize(11)
                                      .fontColor(reply.likedBy && reply.likedBy.includes(this.currentUsername) ? '#FF6B00' : '#999999')
                                  }
                                  .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                  .borderRadius(10)
                                  .backgroundColor('#FFE7F1')
                                  .onClick(() => {
                                    this.handleLikeReply(comment.id, reply.id);
                                  })

                                  // Dislike Button
                                  Row({ space: 4 }) {
                                    Text(reply.dislikedBy && reply.dislikedBy.includes(this.currentUsername) ? '👎' : '👎🏻')
                                      .fontSize(12)
                                    if (reply.dislikes > 0) {
                                      Text(`${reply.dislikes}`)
                                        .fontSize(11)
                                        .fontColor('#999999')
                                    }
                                  }
                                  .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                  .borderRadius(10)
                                  .backgroundColor('#F6F6F6')
                                  .margin({ left: 6 })
                                  .onClick(() => {
                                    this.handleDislikeReply(comment.id, reply.id);
                                  })

                                  // Reply to Reply Button
                                  Text('回复')
                                    .fontSize(11)
                                    .fontColor('#FF6F92')
                                    .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                                    .borderRadius(10)
                                    .backgroundColor('#FFE7F1')
                                    .margin({ left: 6 })
                                    .onClick(() => {
                                      this.handleReplyToReply(comment.id, reply.username);
                                    })

                                  Blank()

                                  // Delete Reply Button
                                  if (reply.username === this.currentUsername) {
                                    Text('删除')
                                      .fontSize(11)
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
                        }
                        .width('100%')
                        .padding({ left: 52, top: 8, bottom: 8 })
                        .backgroundColor('#F8F8F8')
                        .borderRadius(8)
                        .margin({ top: 8 })
                      }

                      // Reply Input (show when replying to this comment)
                      if (this.showReplyInput && this.replyingToCommentId === comment.id) {
                        Column() {
                          Row() {
                            Text(`回复 ${this.replyingToUsername}`)
                              .fontSize(13)
                              .fontColor('#666666')
                            Blank()
                            Text('取消')
                              .fontSize(13)
                              .fontColor('#FF6B00')
                              .onClick(() => {
                                this.handleCancelReply();
                              })
                          }
                          .width('100%')
                          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                          .backgroundColor('#FFF8F0')

                          Row() {
                            Image(this.currentUserAvatar || $r('app.media.icon'))
                              .width(32)
                              .height(32)
                              .borderRadius(16)
                              .margin({ right: 8 })

                            TextInput({
                              placeholder: '说点什么...',
                              text: this.replyInput
                            })
                              .layoutWeight(1)
                              .height(36)
                              .backgroundColor('#F5F5F5')
                              .borderRadius(18)
                              .padding({ left: 12, right: 12 })
                              .onChange((value: string) => {
                                this.replyInput = value;
                              })

                            Button('回复')
                              .fontSize(13)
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
                        .backgroundColor('#FFFBF5')
                        .margin({ top: 8 })
                        .borderRadius(8)
                      }
                    }
                    .width('100%')
                    .padding(16)
                    .backgroundColor(Color.White)
                    .border({ width: { bottom: 0.5 }, color: '#E8E8E8' })
                  }, (comment: IComment) => comment.id + '_' + this.refreshCounter)
                } else {
                  Column() {
                    Text('暂无评论，快来抢沙发吧~')
                      .fontSize(14)
                      .fontColor('#999999')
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
            Image($r('app.media.ic_tab_cart')) // Cart icon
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
           .backgroundColor('#4AA3FF')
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
           .backgroundColor('#FF6B9D')
           .fontColor(Color.White)
           .layoutWeight(1)
           .height(40)
           .margin({ left: 4, right: 8 })
           .onClick(async () => {
             if (!this.product) {
               promptAction.showToast({ message: '请选择商品' });
               return;
             }

             const color = (this.product.colors && this.product.colors.length > 0) ? this.product.colors[this.selectedColorIndex] : '默认';
             const capacity = (this.product.capacities && this.product.capacities.length > 0) ? this.product.capacities[this.selectedCapacityIndex] : '默认';

             // 计算原始价格
             const originalPrice = parseInt(this.product.price.replace(/[^0-9]/g, '')) || 0;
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
               image_url: this.product.image_url,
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
    .backgroundColor('#F1F3F5')
  }
}

/**
 * Component to dynamically fetch and display comment author's avatar
 */
@Component
struct CommentAvatarComponent {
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
