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
import ProductItem, { ProductTag } from '../viewmodel/ProductItem';
import { productTags, hasValidProductOptions } from '../viewmodel/ProductCardPresentation';
import { checkoutTotals } from '../viewmodel/CheckoutSummary';
import { canClaimDigitalCoupon, hasDigitalCoupon } from '../viewmodel/CouponPresentation';
import { CommentManager } from '../common/utils/CommentManager';
import { UserManager } from '../common/utils/UserManager';
import Comment, { IComment, IReply, copyComment, copyReply } from '../common/bean/Comment';
import promptAction from '@ohos.promptAction';
import { BusinessError } from '@kit.BasicServicesKit';
import { CartManager } from '../common/utils/CartManager';
import { CatalogManager, formatYuan, parseProductNumericId } from '../common/utils/CatalogManager';
import { CustomerExtrasApi } from '../common/network/MarketApi';
import { FavoritesManager } from '../common/utils/FavoritesManager';
import { FootprintManager } from '../common/utils/FootprintManager';
import CouponDialog from '../view/CouponDialog';
import { addCoupon, getAllCoupons } from '../common/utils/CouponManager';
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
  @State actionBusy: boolean = false;
  @State favoriteSaving: boolean = false;
  @State claiming: boolean = false;
  @State pageActive: boolean = true;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;

  // New State for Favorite
  @State isFavorite: boolean = false;
  
  // Coupon Hunter
  @State hasCoupon: boolean = false;
  @State isCouponClaimed: boolean = false; // Track if claimed

  couponDialogController: CustomDialogController = new CustomDialogController({
    builder: CouponDialog({ onReceive: () => this.claimCoupon() }),
    autoCancel: false, customStyle: true
  });

  // Reply states
  @State replyingToCommentId: string = '';
  @State replyingToUsername: string = '';
  @State replyingToReplyId: string = '';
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
    await this.checkCoupon();
  }

  onPageShow(): void {
    this.pageActive = true;
    if (this.product?.id && this.currentUsername) {
      this.isFavorite = FavoritesManager.isFavoritedSync(this.product.id);
      this.checkCoupon();
    }
  }

  onPageHide(): void {
    this.pageActive = false;
    this.couponDialogController.close();
  }

  async checkCoupon(): Promise<void> {
    if (!this.product || !this.currentUsername) return;
    const username = this.currentUsername;
    const claimed = hasDigitalCoupon(await getAllCoupons());
    if (username !== this.currentUsername) return;
    this.isCouponClaimed = claimed && canClaimDigitalCoupon(this.product);
    this.hasCoupon = !claimed && canClaimDigitalCoupon(this.product);
  }

  private async claimCoupon(): Promise<boolean> {
    if (this.claiming || !this.product || !this.currentUsername || !canClaimDigitalCoupon(this.product)) return false;
    this.claiming = true;
    try {
      if (!hasDigitalCoupon(await getAllCoupons())) {
        const expiry = new Date();
        expiry.setDate(expiry.getDate() + 7);
        const saved = await addCoupon({ name: '数码产品专属优惠券', amount: 200, minSpend: 3000,
          productCategory: '数码产品', expiryDate: expiry.toISOString() });
        if (!saved) return false;
      }
      this.hasCoupon = false;
      this.isCouponClaimed = true;
      promptAction.showToast({ message: '优惠券已保存，结算时可选择使用' });
      return true;
    } finally { this.claiming = false; }
  }

  async toggleFavorite(): Promise<void> {
    if (this.favoriteSaving) return;
    if (!this.currentUsername) { promptAction.showToast({ message: '登录后可收藏好物' }); return; }
    if (!this.product?.id) return;
    this.favoriteSaving = true;
    try {
      const success = this.isFavorite ? await FavoritesManager.removeFavorite(this.product.id, this.currentUsername) :
        await FavoritesManager.addFavorite(this.product.id, this.product.name, this.product.price,
          JSON.stringify(this.product.image_url), this.currentUsername);
      if (success) this.isFavorite = FavoritesManager.isFavoritedSync(this.product.id);
      promptAction.showToast({ message: success ? (this.isFavorite ? '已收藏' : '已取消收藏') : '收藏未保存，请重试' });
    } catch (_) { promptAction.showToast({ message: '收藏未保存，请重试' }); }
    finally { this.favoriteSaving = false; }
  }

  private async openPage(page: string): Promise<void> {
    if (this.actionBusy) return;
    this.actionBusy = true;
    try { await router.pushUrl({ url: page }); }
    catch (_) { promptAction.showToast({ message: '页面暂未打开，请重试' }); }
    finally { this.actionBusy = false; }
  }

  private displayPrice(): string {
    if (!this.product) return '';
    const variant = CatalogManager.variantFor(this.product,
      this.product.colors?.[this.selectedColorIndex] || '默认', '默认');
    if (variant && variant.priceCents > 0) return formatYuan(variant.priceCents);
    return this.product.price;
  }

  private async openSellerChat(): Promise<void> {
    if (this.actionBusy || !this.product) return;
    if (!this.currentUsername) { promptAction.showToast({ message: '登录后可咨询商家' }); return; }
    const shopId = this.product.shopId || 0;
    const productId = this.product.productId || parseProductNumericId(this.product.id);
    if (shopId <= 0 || productId <= 0) {
      promptAction.showToast({ message: '该商品暂不支持在线咨询商家' });
      return;
    }
    this.actionBusy = true;
    try {
      const created = await CustomerExtrasApi.createConversation('PRODUCT', productId, shopId);
      let conversationId = created.conversationId;
      let version = created.version;
      if (created.status === 'DRAFT') {
        const opened = await CustomerExtrasApi.openConversation(conversationId, version);
        conversationId = opened.conversationId || conversationId;
        version = opened.version || version;
      }
      await router.pushUrl({
        url: 'pages/ConversationChatPage',
        params: { conversationId: conversationId, productName: this.product.name, shopName: this.product.shopName || '' }
      });
    } catch (err) {
      promptAction.showToast({ message: (err as Error).message || '会话暂未打开，请重试' });
    } finally {
      this.actionBusy = false;
    }
  }

  private async purchase(buyNow: boolean): Promise<void> {
    if (this.actionBusy || !this.product) return;
    if (!this.currentUsername) { promptAction.showToast({ message: '登录后可购买好物' }); return; }
    const product = this.product;
    const color = product.colors?.[this.selectedColorIndex] || '默认';
    const capacity = product.capacities?.[this.selectedCapacityIndex] || '默认';
    if (!hasValidProductOptions(product, color, capacity) || !Number.isInteger(this.buyQuantity) || this.buyQuantity < 1 || this.buyQuantity > 99) {
      promptAction.showToast({ message: '请确认商品规格和数量' }); return;
    }
    this.actionBusy = true;
    try {
      if (!buyNow) {
        const saved = await CartManager.addToCart(product, this.buyQuantity, color, capacity);
        promptAction.showToast({ message: saved ? '已加入购物车' : '加入失败，请确认数量后重试' });
      } else {
        const skuId = CatalogManager.skuIdFor(product, color, capacity);
        const item: IOrderItem = { id: product.id, skuId: skuId, categoryId: product.categoryId, name: product.name,
          price: this.displayPrice(), quantity: this.buyQuantity, selectedColor: color, selectedCapacity: capacity };
        const params: IPaymentPageParams = { items: [item], baseTotal: checkoutTotals([item]).subtotal,
          appliedDiscount: 0, fromCart: false, paymentMethod: 'wechat' };
        await router.pushUrl({ url: 'pages/PaymentPage', params: params });
      }
    } catch (_) { promptAction.showToast({ message: buyNow ? '结算页暂未打开，请重试' : '加入失败，请重试' }); }
    finally { this.actionBusy = false; }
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
        message: CommentManager.lastError && CommentManager.lastError.length > 0
          ? CommentManager.lastError : '❌ 评论失败，请重试',
        duration: 2500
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
    this.replyingToReplyId = '';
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
    const replyingToReplyId = this.replyingToReplyId;

    // 清空状态
    this.replyInput = '';
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';
    this.replyingToReplyId = '';
    
    // 立即隐藏软键盘
    inputMethod.getController().stopInputSession();

    // 调用服务器保存回复
    const success = await CommentManager.addReply(
      replyingToCommentId,
      this.currentUsername,
      replyContent,
      this.currentUserAvatar,
      replyingToUsername,
      replyingToReplyId.length > 0 ? replyingToReplyId : undefined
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
      this.replyingToReplyId = replyingToReplyId;
      this.showReplyInput = true;
      promptAction.showToast({ message: CommentManager.lastError && CommentManager.lastError.length > 0
        ? CommentManager.lastError : '回复失败，请重试' });
    }
  }

  handleCancelReply(): void {
    this.showReplyInput = false;
    this.replyingToCommentId = '';
    this.replyingToUsername = '';
    this.replyingToReplyId = '';
    this.replyInput = '';
    // 隐藏软键盘
    inputMethod.getController().stopInputSession();
  }

  async handleDeleteReply(commentId: string, replyId: string): Promise<void> {
    const success = await CommentManager.deleteReply(commentId, replyId);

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

    const success = await CommentManager.toggleReplyLike(commentId, replyId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  async handleDislikeReply(commentId: string, replyId: string): Promise<void> {
    console.log('handleDislikeReply called for comment:', commentId, 'reply:', replyId);

    const success = await CommentManager.toggleReplyDislike(commentId, replyId, this.currentUsername);
    if (!success) {
      promptAction.showToast({ message: '操作失败，请重试' });
      return;
    }

    // 重新加载评论以获取最新状态
    await this.loadComments();
  }

  handleReplyToReply(commentId: string, replyUsername: string, replyId?: string): void {
    this.replyingToCommentId = commentId;
    this.replyingToUsername = replyUsername;
    this.replyingToReplyId = replyId || '';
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

  @Builder
  private shortcut(label: string, icon: Resource, action: () => void) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 3 }) {
        Image(icon).width(24).height(24).objectFit(ImageFit.Contain)
        Text(label).fontSize(this.careMode ? 18 : 11).fontColor(T.text).maxLines(1)
      }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    }.width(this.careMode ? 100 : 52).height(this.careMode ? 54 : 52).padding(0)
      .backgroundColor(Color.Transparent).borderRadius(12).enabled(!this.actionBusy && !this.favoriteSaving)
      .accessibilityText(label).onClick(action)
  }

  @Builder
  private purchaseButtons() {
    Row({ space: 8 }) {
      Button('加入购物车').layoutWeight(1).height(this.careMode ? 52 : 48).fontSize(this.careMode ? 20 : 14)
        .padding({ left: 4, right: 4 }).fontColor(T.accent).backgroundColor(T.accentSoft)
        .enabled(!!this.product && !this.actionBusy).onClick(() => this.purchase(false))
      Button('立即购买').layoutWeight(1).height(this.careMode ? 52 : 48).fontSize(this.careMode ? 20 : 14)
        .padding({ left: 4, right: 4 }).fontColor(T.white).backgroundColor(T.accent)
        .enabled(!!this.product && !this.actionBusy).onClick(() => this.purchase(true))
    }.layoutWeight(1)
  }

  @Builder
  private purchaseBar() {
    Column({ space: 8 }) {
      if (this.careMode) {
        Row() {
          this.shortcut('购物车', $r('app.media.orange_nav_cart'), () => this.openPage('pages/CartPage'))
          this.shortcut(this.isFavorite ? '已收藏' : '收藏', this.isFavorite ? $r('app.media.orange_heart_filled') :
            $r('app.media.orange_heart_outline'), () => this.toggleFavorite())
          this.shortcut('问商家', $r('app.media.orange_ui_message'), () => this.openSellerChat())
        }.width('100%').justifyContent(FlexAlign.SpaceEvenly)
        Row() { this.purchaseButtons() }.width('100%').height(52)
      } else {
        Row({ space: 4 }) {
          this.shortcut('购物车', $r('app.media.orange_nav_cart'), () => this.openPage('pages/CartPage'))
          this.shortcut(this.isFavorite ? '已收藏' : '收藏', this.isFavorite ? $r('app.media.orange_heart_filled') :
            $r('app.media.orange_heart_outline'), () => this.toggleFavorite())
          this.shortcut('问商家', $r('app.media.orange_ui_message'), () => this.openSellerChat())
          this.purchaseButtons()
        }.width('100%').height(52)
      }
    }.width('100%').padding({ left: 12, right: 12, top: 8, bottom: this.getUIContext().px2vp(this.bottomInset) + 10 })
      .backgroundColor(T.white).border({ width: { top: 0.5 }, color: T.border })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
       // ... (keep existing Column content) ...
       Column() {
        // Navigation Bar with pastel macaron style
        Column() {
          Blank().height(this.getSafeTop() + 4) // safe padding for notch devices
          Row() {
            Button('‹', { type: ButtonType.Normal })
              .fontSize(32).padding(0).backgroundColor(Color.Transparent).accessibilityText('返回')
              .fontWeight(FontWeight.Bold)
              .fontColor(T.text)
              .width(44)
              .height(48)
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
                Text(this.displayPrice()).fontSize(T.font(28, this.careMode)).fontColor(T.accent)
                  .fontWeight(FontWeight.Bold).margin({ top: 16 })
                if (this.hasCoupon || this.isCouponClaimed) {
                  Button(this.isCouponClaimed ? '已领满3000减200券 · 查看' : '可领满3000减200券', { type: ButtonType.Normal })
                    .height(this.careMode ? 52 : 44).fontSize(this.careMode ? 18 : 14).padding({ left: 12, right: 12 })
                    .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).margin({ top: 10 })
                    .enabled(!this.actionBusy && !this.claiming)
                    .onClick(() => { if (this.isCouponClaimed) this.openPage('pages/BenefitsPage'); else this.couponDialogController.open(); })
                  Text('手机、数码商品满足门槛后，结算时用券抵扣').fontSize(this.careMode ? 17 : 12).fontColor(T.muted).margin({ top: 6 })
                }

                Text(this.product.name)
                  .fontSize(T.font(18, this.careMode))
                  .fontColor(Color.Black)
                  .fontWeight(FontWeight.Medium)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .margin({ top: 8 })

                if (this.product.entitlementKind && this.product.entitlementKind !== 'NONE') {
                  Row({ space: 8 }) {
                    Text(this.product.entitlementKind === 'SUBSCRIPTION' ? 'AI 月卡订阅' : 'AI Token 充值')
                      .fontSize(this.careMode ? 15 : 11).fontColor(T.white).padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .backgroundColor(T.accent).borderRadius(8)
                    Text('购买后自动发放到 AI 个人空间').fontSize(this.careMode ? 15 : 11).fontColor(T.muted)
                  }.margin({ top: 8 }).alignItems(VerticalAlign.Center)
                }
  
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
                      Button(color, { type: ButtonType.Normal }).constraintSize({ minHeight: 44 }).enabled(!this.actionBusy)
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
                  Text(this.product.categoryId === 8 ? '选择尺码' : '选择规格')
                    .fontSize(T.font(15, this.careMode))
                    .fontWeight(FontWeight.Bold)
                    .fontColor(T.text)
                    .margin({ bottom: 8 })
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product.capacities, (server: string, index: number) => {
                      Button(server, { type: ButtonType.Normal }).constraintSize({ minHeight: 44 }).enabled(!this.actionBusy)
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
                    Button('−', { type: ButtonType.Normal }).padding(0)
                      .enabled(this.buyQuantity > 1 && !this.actionBusy).accessibilityText('减少购买数量')
                      .fontSize(T.font(16, this.careMode))
                      .width(this.careMode ? 48 : 44)
                      .height(this.careMode ? 48 : 44)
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
                      
                    Button('+', { type: ButtonType.Normal }).padding(0)
                      .enabled(this.buyQuantity < 99 && !this.actionBusy).accessibilityText('增加购买数量')
                      .fontSize(T.font(16, this.careMode))
                      .width(this.careMode ? 48 : 44)
                      .height(this.careMode ? 48 : 44)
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
  
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(productTags(this.product), (tag: ProductTag) => {
                    Text(tag.text).fontSize(this.careMode ? 17 : 12).fontColor(T.accent)
                      .padding({ left: 8, right: 8, top: 5, bottom: 5 }).backgroundColor(T.accentSoft)
                      .borderRadius(6).margin({ right: 8, bottom: 6 })
                  }, (tag: ProductTag) => tag.text)
                }.width('100%').margin({ top: 12 })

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
                                this.handleReplyToComment(comment.id, comment.nickname || comment.username);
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
                                      this.handleReplyToReply(comment.id, reply.nickname || reply.username, reply.id);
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
            .padding({ bottom: 24 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Auto)
        } else {
          Text('商品信息暂不可用，请返回重试')
            .fontSize(T.font(20, this.careMode))
            .fontColor(Color.Gray)
            .margin({ top: 100 })
        }
      }
      .width(Const.FULL_WIDTH)
      .height(Const.FULL_HEIGHT)
      .padding({ bottom: (this.careMode ? 132 : 72) + this.getUIContext().px2vp(this.bottomInset) })

      this.purchaseBar()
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
