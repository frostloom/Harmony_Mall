/**
 * User profile page - View other user's profile information.
 * Redesigned with cute macaron style matching ProfilePage.
 */

import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';
import { UserManager } from '../common/utils/UserManager';
import { FollowManager } from '../common/utils/FollowManager';
import { CommentManager } from '../common/utils/CommentManager';
import { FavoritesManager, IFavorite } from '../common/utils/FavoritesManager';
import { AuthApi, CommentApi, FavoriteApi } from '../common/network/ApiService';
import { SERVER_ENABLED } from '../common/constants/ServerConfig';
import promptAction from '@ohos.promptAction';
import { IUser } from '../viewmodel/User';
import { IComment, IReply } from '../common/bean/Comment';
import { IProductItem } from '../viewmodel/ProductItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';

@Entry
@Component
export struct UserProfilePage {
  @State targetUsername: string = '';
  @State targetUserId: number = 0;  // 服务器端用户ID
  @State currentUsername: string = '';
  @State isOwnProfile: boolean = false;
  @State userAvatar: string = '';
  @State email: string = '未设置';
  @State phone: string = '未设置';
  @State nickname: string = '未设置';
  @State gender: string = '未设置';
  @State birthday: string = '未设置';
  @State location: string = '未设置';
  @State memberLevel: number = 1;
  @State points: number = 0;
  @State isFollowing: boolean = false;
  @State followerCount: number = 0;
  @State isLoading: boolean = true;
  @State selectedTab: number = 0;
  @State userComments: IComment[] = [];
  @State userFavorites: IFavorite[] = [];
  @State commentsLoading: boolean = false;
  @State favoritesLoading: boolean = false;
  // 分页相关
  @State allComments: IComment[] = [];
  @State allFavorites: IFavorite[] = [];
  @State commentsPageSize: number = 5;
  @State favoritesPageSize: number = 5;
  @State commentsLoaded: number = 0;
  @State favoritesLoaded: number = 0;
  @State hasMoreComments: boolean = true;
  @State hasMoreFavorites: boolean = true;
  @State loadingMoreComments: boolean = false;
  @State loadingMoreFavorites: boolean = false;

  @StorageLink('topRectHeight') topRectHeight: number = 0;

  private calcSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>;
    if (params && params.username) {
      this.targetUsername = params.username as string;
    }

    const currentUser = await UserManager.getCurrentUser();
    if (currentUser) {
      this.currentUsername = currentUser.username;
      this.isOwnProfile = (this.currentUsername === this.targetUsername);
    }

    await this.loadUserData();
    
    if (!this.isOwnProfile) {
      await this.loadFollowData();
    }

    await Promise.all([
      this.loadUserComments(),
      this.loadUserFavorites()
    ]);
    
    this.isLoading = false;
  }

  onPageShow(): void {
    if (!this.isOwnProfile) {
      this.loadFollowData();
    }
  }

  async loadFollowData(): Promise<void> {
    try {
      // 传入 targetUserId 以便从服务器查询关注状态
      // 获取关注状态
      this.isFollowing = await FollowManager.isFollowing(this.currentUsername, this.targetUsername, this.targetUserId);
      
      // 获取粉丝数量（传入targetUserId查询该用户的统计）
      if (this.targetUserId > 0) {
        const stats = await FollowManager.getFollowStats(this.targetUserId);
        this.followerCount = stats.followerCount;
      }
      
      console.info(`UserProfilePage: loadFollowData - isFollowing=${this.isFollowing}, followerCount=${this.followerCount}, targetUserId=${this.targetUserId}`);
    } catch (error) {
      console.log('UserProfilePage: Error loading follow data', error);
    }
  }

  async loadUserData(): Promise<void> {
    try {
      // 服务器模式下，始终获取目标用户的服务器ID（包括自己）
      if (SERVER_ENABLED) {
        try {
          console.info(`UserProfilePage: Getting server userId for username=${this.targetUsername}`);
          const serverUserResp = await AuthApi.getUserByUsername(this.targetUsername);
          console.info(`UserProfilePage: getUserByUsername response code=${serverUserResp.code}`);
          if (serverUserResp.code === 200 && serverUserResp.data) {
            this.targetUserId = serverUserResp.data.id;
            console.info('UserProfilePage: Got server userId=' + this.targetUserId + ' for ' + this.targetUsername);
          } else {
            console.error(`UserProfilePage: Failed to get userId, response code=${serverUserResp.code}, message=${serverUserResp.message}`);
          }
        } catch (err) {
          console.error('UserProfilePage: Failed to get server user ID', err);
        }
      }
      
      const userInfo = await UserManager.getUserInfo(this.targetUsername);
      if (userInfo) {
        this.email = userInfo.email || '未设置';
        this.phone = userInfo.phone || '未设置';
        this.userAvatar = userInfo.avatar || '';
        this.nickname = userInfo.nickname || '未设置';
        this.gender = userInfo.gender || '未设置';
        this.birthday = userInfo.birthday || '未设置';
        this.location = userInfo.location || '未设置';
        this.memberLevel = userInfo.memberLevel || 1;
        this.points = userInfo.points || 0;
      }
    } catch (error) {
      console.log('UserProfilePage: Error loading user data', error);
    }
  }

  async loadUserComments(): Promise<void> {
    try {
      this.commentsLoading = true;
      
      // 优先从服务器获取用户评论
      if (SERVER_ENABLED) {
        try {
          const response = await CommentApi.getUserComments(this.targetUsername);
          if (response.code === 200 && response.data && response.data.list) {
            // 将服务器返回的评论转换为 IComment 格式
            const commentList: IComment[] = [];
            for (const item of response.data.list) {
              // 转换回复数据
              const repliesList: IReply[] = [];
              if (item.replies && item.replies.length > 0) {
                for (const r of item.replies) {
                  const reply: IReply = {
                    id: String(r.id),
                    commentId: String(item.id),
                    username: r.user?.username || '',
                    avatar: r.user?.avatar || '',
                    content: r.content || '',
                    timestamp: r.createdAt ? new Date(r.createdAt).getTime() : Date.now(),
                    likes: r.likeCount || 0,
                    dislikes: r.dislikeCount || 0,
                    likedBy: [],
                    dislikedBy: [],
                    userVote: r.userVote || undefined
                  };
                  repliesList.push(reply);
                }
              }
              
              const comment: IComment = {
                id: String(item.id),
                productId: item.productId ? `product_${String(item.productId).padStart(3, '0')}` : '',
                username: item.user?.username || this.targetUsername,
                avatar: item.user?.avatar || '',
                content: item.content,
                timestamp: item.createdAt ? new Date(item.createdAt).getTime() : Date.now(),
                likes: item.likeCount || 0,
                dislikes: item.dislikeCount || 0,
                likedBy: [],
                dislikedBy: [],
                replies: repliesList,
                userVote: item.userVote || undefined
              };
              commentList.push(comment);
            }
            this.allComments = commentList;
            console.info(`UserProfilePage: Loaded ${this.allComments.length} comments from server`);
          }
        } catch (err) {
          console.error('UserProfilePage: Failed to load comments from server', err);
          // 服务器失败，回退到本地
          const allComments = await CommentManager.getAllComments();
          this.allComments = allComments.filter((c: IComment) => c.username === this.targetUsername);
        }
      } else {
        // 本地模式
        const allComments = await CommentManager.getAllComments();
        this.allComments = allComments.filter((c: IComment) => c.username === this.targetUsername);
      }
      
      // 初始加载第一页
      this.commentsLoaded = 0;
      this.userComments = [];
      this.hasMoreComments = true;
      this.loadMoreComments();
    } catch (error) {
      console.log('UserProfilePage: Error loading comments', error);
      this.userComments = [];
      this.allComments = [];
    } finally {
      this.commentsLoading = false;
    }
  }

  loadMoreComments(): void {
    if (this.loadingMoreComments || !this.hasMoreComments) return;
    this.loadingMoreComments = true;
    
    const nextBatch = this.allComments.slice(this.commentsLoaded, this.commentsLoaded + this.commentsPageSize);
    this.userComments = this.userComments.concat(nextBatch);
    this.commentsLoaded += nextBatch.length;
    this.hasMoreComments = this.commentsLoaded < this.allComments.length;
    
    this.loadingMoreComments = false;
  }

  async loadUserFavorites(): Promise<void> {
    try {
      this.favoritesLoading = true;
      console.info('UserProfilePage: loadUserFavorites called, targetUserId=' + this.targetUserId + ', isOwnProfile=' + this.isOwnProfile);
      
      // 服务器模式下，使用 userId 获取收藏
      if (SERVER_ENABLED && this.targetUserId > 0) {
        try {
          const response = await FavoriteApi.getUserFavorites(this.targetUserId, 1, 100);
          console.info('UserProfilePage: getUserFavorites response code=' + response.code);
          if (response.code === 200 && response.data) {
            const serverFavorites: IFavorite[] = [];
            for (const item of response.data.list) {
              const productIdStr = `product_${String(item.productId).padStart(3, '0')}`;
              const fav: IFavorite = {
                productId: productIdStr,
                productName: item.productName,
                price: '¥' + item.productPrice,
                imageUrl: item.productImage,
                username: this.targetUsername,
                timestamp: new Date(item.createdAt).getTime()
              };
              serverFavorites.push(fav);
            }
            this.allFavorites = serverFavorites;
            console.info(`UserProfilePage: Loaded ${this.allFavorites.length} favorites from server for user ${this.targetUserId}`);
          } else {
            this.allFavorites = [];
          }
        } catch (err) {
          console.warn('UserProfilePage: Failed to get favorites from server', err);
          this.allFavorites = [];
        }
      } else {
        // 本地模式或未获取到 userId
        console.warn('UserProfilePage: No targetUserId, fallback to local');
        if (this.isOwnProfile) {
          const favorites = await FavoritesManager.getFavoritesByUsername(this.targetUsername);
          this.allFavorites = favorites ?? [];
        } else {
          this.allFavorites = [];
        }
      }
      
      // 初始加载第一页
      this.favoritesLoaded = 0;
      this.userFavorites = [];
      this.hasMoreFavorites = true;
      this.loadMoreFavorites();
    } catch (error) {
      console.log('UserProfilePage: Error loading favorites', error);
      this.userFavorites = [];
      this.allFavorites = [];
    } finally {
      this.favoritesLoading = false;
    }
  }

  private getProduct(id: string) {
    return waterFlowData.find(item => item.id === id);
  }

  loadMoreFavorites(): void {
    if (this.loadingMoreFavorites || !this.hasMoreFavorites) return;
    this.loadingMoreFavorites = true;
    
    const nextBatch = this.allFavorites.slice(this.favoritesLoaded, this.favoritesLoaded + this.favoritesPageSize);
    this.userFavorites = this.userFavorites.concat(nextBatch);
    this.favoritesLoaded += nextBatch.length;
    this.hasMoreFavorites = this.favoritesLoaded < this.allFavorites.length;
    
    this.loadingMoreFavorites = false;
  }

  private resolveImage(img: string): Resource | string {
    // Favorites may store Resource serialized as JSON string; try to parse back.
    if (!img) {
      return '';
    }
    try {
      const parsed: Resource = JSON.parse(img) as Resource;
      return parsed;
    } catch (e) {
      return img;
    }
  }

  handleProductClick(productId: string): void {
    // Find the product from waterFlowData
    const product = waterFlowData.find(item => item.id === productId);

    if (product) {
      router.pushUrl({
        url: 'pages/ProductDetailPage',
        params: { product }
      });
    } else {
      promptAction.showToast({ message: '商品信息不存在' });
    }
  }

  async handleSendMessage(): Promise<void> {
    try {
      await router.pushUrl({
        url: 'pages/ChatPage',
        params: { otherUsername: this.targetUsername }
      });
    } catch (error) {
      promptAction.showToast({ message: '打开聊天失败' });
    }
  }

  async handleFollowUser(): Promise<void> {
    try {
      console.info(`UserProfilePage: handleFollowUser - currentUsername=${this.currentUsername}, targetUsername=${this.targetUsername}, targetUserId=${this.targetUserId}, isFollowing=${this.isFollowing}`);
      
      if (this.targetUserId <= 0) {
        console.error('UserProfilePage: targetUserId is invalid');
        promptAction.showToast({ message: '用户ID无效，请重试' });
        return;
      }
      
      if (this.isFollowing) {
        const success = await FollowManager.unfollowUser(this.currentUsername, this.targetUsername, this.targetUserId);
        if (success) {
          this.isFollowing = false;
          this.followerCount = Math.max(0, this.followerCount - 1);
          promptAction.showToast({ message: '已取消关注' });
        } else {
          promptAction.showToast({ message: '取消关注失败' });
        }
      } else {
        const success = await FollowManager.followUser(this.currentUsername, this.targetUsername, this.targetUserId);
        if (success) {
          this.isFollowing = true;
          this.followerCount += 1;
          promptAction.showToast({ message: '已关注' });
        } else {
          promptAction.showToast({ message: '关注失败' });
        }
      }
    } catch (error) {
      promptAction.showToast({ message: '操作失败' });
    }
  }

  build() {
    Column() {
      // Header with back button
      Row() {
        Text('←')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())

        Text(this.isOwnProfile ? '个人中心' : `${this.nickname !== '未设置' ? this.nickname : this.targetUsername}的主页`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .margin({ right: 40 })
      }
      .width('100%')
      .height(56 + this.calcSafeTop())
      .padding({ top: this.calcSafeTop() })
      .backgroundColor(Color.Transparent)
      .alignItems(VerticalAlign.Center)
      .zIndex(10)

      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .margin({ top: 100 })
      } else {
        Scroll() {
          Column() {
            // Header Area with Background
            this.HeaderArea()
            
            // Stats Section
            this.StatsCard()
            
            // Action Buttons (for other users)
            if (!this.isOwnProfile) {
              this.ActionButtons()
            }
            
            // Info Cards
            this.UserInfoCard()
            
            // Tabs Section
            this.TabsSection()
          }
          .padding({ left: 16, right: 16, bottom: 16 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Auto)

      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F8FA')
  }

  @Builder
  HeaderArea() {
    Column() {
      Column() {
        // Avatar with semi-transparent ring
        Stack() {
          if (this.userAvatar) {
            Image(this.userAvatar)
              .width(76)
              .height(76)
              .borderRadius(38)
              .objectFit(ImageFit.Cover)
          } else {
            Image($r('app.media.icon'))
              .width(76)
              .height(76)
              .borderRadius(38)
          }
        }
        .backgroundColor('rgba(255,255,255,0.35)')
        .borderRadius(40)
        .padding(3)

        // Nickname
        Text(this.nickname !== '未设置' ? this.nickname : this.targetUsername)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#222222')
          .margin({ top: 12 })

        if (this.nickname !== '未设置' && this.nickname !== this.targetUsername) {
          Text(`@${this.targetUsername}`)
            .fontSize(13)
            .fontColor('#666666')
            .margin({ top: 4 })
        }

        // Tag Pills
        Row() {
          this.TagPill(`LV${this.memberLevel}`, '#FFE7F1', '#FF5A99')
          this.TagPill(`积分 ${this.points}`, '#D8F6FF', '#38B0E8')
        }
        .margin({ top: 10 })
      }
      .margin({ top: 56 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 20, bottom: 24 })
    .backgroundImage($r('app.media.ic_app_background'))
    .backgroundImageSize(ImageSize.Cover)
    .backgroundImagePosition(Alignment.Center)
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }

  @Builder
  TagPill(text: string, bg: string, color: string) {
    Text(text)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(color)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .backgroundColor(bg)
      .borderRadius(12)
      .margin({ right: 8 })
  }

  @Builder
  StatsCard() {
    Row() {
      // 粉丝 - #FFF3F8
      Column() {
        Text(`${this.followerCount}`)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Text('粉丝')
          .fontSize(12)
          .fontColor('#777777')
          .margin({ top: 4 })
      }
      .width('28%')
      .padding({ top: 14, bottom: 14 })
      .backgroundColor('#FFF3F8')
      .borderRadius(14)
      .shadow({ color: 'rgba(0,0,0,0.05)', radius: 12, offsetY: 6 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      // 评论 - #EAF7FF
      Column() {
        Text(`${this.allComments.length}`)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Text('评论')
          .fontSize(12)
          .fontColor('#777777')
          .margin({ top: 4 })
      }
      .width('28%')
      .padding({ top: 14, bottom: 14 })
      .backgroundColor('#EAF7FF')
      .borderRadius(14)
      .shadow({ color: 'rgba(0,0,0,0.05)', radius: 12, offsetY: 6 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      // 收藏 - #FFF6E5
      Column() {
        Text(`${this.allFavorites.length}`)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        Text('收藏')
          .fontSize(12)
          .fontColor('#777777')
          .margin({ top: 4 })
      }
      .width('28%')
      .padding({ top: 14, bottom: 14 })
      .backgroundColor('#FFF6E5')
      .borderRadius(14)

      .shadow({ color: 'rgba(0,0,0,0.05)', radius: 12, offsetY: 6 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 14, bottom: 6 })
    .justifyContent(FlexAlign.SpaceEvenly)
    .margin({ top: 16 })
  }

  @Builder
  StatBubble(label: string, value: string, bgColor: string) {
    Column() {
      Text(value)
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
      Text(label)
        .fontSize(12)
        .fontColor('#777777')
        .margin({ top: 4 })
    }
    .width('28%')
    .padding({ top: 14, bottom: 14 })
    .backgroundColor(bgColor)
    .borderRadius(14)
    .shadow({ color: 'rgba(0,0,0,0.05)', radius: 12, offsetY: 6 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  ActionButtons() {
    Row() {
      Button('发送消息')
        .layoutWeight(1)
        .height(42)
        .backgroundColor('#FF6B9D')
        .fontColor(Color.White)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .borderRadius(12)
        .shadow({ color: 'rgba(255, 107, 157, 0.3)', radius: 8, offsetY: 4 })
        .onClick(() => this.handleSendMessage())

      Button(this.isFollowing ? '已关注' : '+ 关注')
        .layoutWeight(1)
        .height(42)
        .backgroundColor(this.isFollowing ? '#E8E8E8' : Color.White)
        .fontColor(this.isFollowing ? '#666666' : '#FF6B9D')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .borderRadius(12)
        .border({ width: this.isFollowing ? 0 : 1, color: '#FF6B9D' })
        .margin({ left: 12 })
        .onClick(() => this.handleFollowUser())
    }
    .width('100%')
    .margin({ top: 16 })
  }

  @Builder
  UserInfoCard() {
    Column() {
      Text('基本资料')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .width('100%')
        .padding({ left: 16, top: 14, bottom: 10 })

      this.InfoRow('用户名', this.targetUsername)
      this.InfoRow('性别', this.gender)
      this.InfoRow('生日', this.birthday)
      this.InfoRow('所在地', this.location)
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(18)
    .shadow({ color: 'rgba(0,0,0,0.06)', radius: 14, offsetY: 8 })
    .margin({ top: 16 })
  }

  @Builder
  InfoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor('#666666')
        .layoutWeight(1)
      Text(value)
        .fontSize(14)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  }

  @Builder
  MemberCard() {
    Column() {
      Text('会员信息')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .width('100%')
        .padding({ left: 16, top: 14, bottom: 10 })

      Row() {
        Column() {
          Text(`${this.memberLevel}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#BA68C8')
          Text('等级')
            .fontSize(12)
            .fontColor('#999999')
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)

        Column() {
          Text(`${this.points}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#BA68C8')
          Text('积分')
            .fontSize(12)
            .fontColor('#999999')
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)

        Column() {
          Text(`${this.followerCount}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#BA68C8')
          Text('粉丝')
            .fontSize(12)
            .fontColor('#999999')
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 16 })
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(18)
    .shadow({ color: 'rgba(0,0,0,0.06)', radius: 14, offsetY: 8 })
    .margin({ top: 16 })
  }

  @Builder
  TabsSection() {
    Column() {
      // Tab Buttons
      Row() {
        Text('评论')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.selectedTab === 1 ? Color.White : '#333333')
          .padding({ left: 24, right: 24, top: 10, bottom: 10 })
          .backgroundColor(this.selectedTab === 1 ? '#FF6B9D' : '#F0F0F0')
          .borderRadius(20)
          .onClick(() => {
            this.selectedTab = 1;
            this.loadUserComments();
          })

        Text('收藏')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.selectedTab === 2 ? Color.White : '#333333')
          .padding({ left: 24, right: 24, top: 10, bottom: 10 })
          .backgroundColor(this.selectedTab === 2 ? '#FF6B9D' : '#F0F0F0')
          .borderRadius(20)
          .margin({ left: 12 })
          .onClick(() => {
            this.selectedTab = 2;
            this.loadUserFavorites();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: 16, bottom: 12 })

      // Content based on selected tab
      if (this.selectedTab === 1) {
        this.CommentsContent()
      } else if (this.selectedTab === 2) {
        this.FavoritesContent()
      }
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(18)
    .shadow({ color: 'rgba(0,0,0,0.06)', radius: 14, offsetY: 8 })
    .margin({ top: 16 })
  }

  @Builder
  CommentsContent() {
    if (this.commentsLoading) {
      LoadingProgress()
        .width(30)
        .height(30)
        .margin({ top: 20, bottom: 20 })
    } else if (this.allComments.length === 0) {
      Text('暂无评论')
        .fontSize(14)
        .fontColor('#999999')
        .margin({ top: 20, bottom: 20 })
        .width('100%')
        .textAlign(TextAlign.Center)
    } else {
      Column() {
        ForEach(this.userComments, (comment: IComment, index: number) => {
          Column() {
            Row() {
              Text(comment.username)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333333')
              
              Text(new Date(comment.timestamp ?? 0).toLocaleDateString())
                .fontSize(12)
                .fontColor('#999999')
                .layoutWeight(1)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .margin({ bottom: 8 })

            Text(comment.content)
              .fontSize(13)
              .fontColor('#666666')
              .lineHeight(20)
              .width('100%')

            Row() {
              Text(`👍 ${comment.likes ?? 0}`)
                .fontSize(12)
                .fontColor('#999999')
                .margin({ right: 12 })

              Text(`💬 ${(comment.replies?.length ?? 0)}`)
                .fontSize(12)
                .fontColor('#999999')
            }
            .width('100%')
            .margin({ top: 8 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FAFAFA')
          .borderRadius(12)
          .margin({ bottom: 8 })
          .onClick(() => {
            this.handleProductClick(comment.productId);
          })
        }, (comment: IComment, index: number) => `comment_${comment.timestamp}_${index}`)
        
        // 加载更多按钮
        if (this.hasMoreComments) {
          Row() {
            if (this.loadingMoreComments) {
              LoadingProgress()
                .width(20)
                .height(20)
                .margin({ right: 8 })
            }
            Text(this.loadingMoreComments ? '加载中...' : `加载更多 (${this.allComments.length - this.commentsLoaded})`)
              .fontSize(13)
              .fontColor('#FF6B9D')
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 16 })
          .onClick(() => {
            this.loadMoreComments();
          })
        } else if (this.userComments.length > 0) {
          Text('已加载全部评论')
            .fontSize(12)
            .fontColor('#CCCCCC')
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 16 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
    }
  }

  @Builder
  FavoritesContent() {
    if (this.favoritesLoading) {
      LoadingProgress()
        .width(30)
        .height(30)
        .margin({ top: 20, bottom: 20 })
    } else if (this.allFavorites.length === 0) {
      Text('暂无收藏')
        .fontSize(14)
        .fontColor('#999999')
        .margin({ top: 20, bottom: 20 })
        .width('100%')
        .textAlign(TextAlign.Center)
    } else {
      Column() {
        ForEach(this.userFavorites, (favorite: IFavorite, index: number) => {
          Row() {
            Image(this.getProduct(favorite.productId)?.image_url || this.resolveImage(favorite.imageUrl))
              .width(60)
              .height(60)
              .borderRadius(8)
              .objectFit(ImageFit.Contain)
              .margin({ right: 12 })
              .backgroundColor('#F5F5F5')

            Column() {
              Text(this.getProduct(favorite.productId)?.name || favorite.productName)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333333')
                .maxLines(2)

              Text(this.getProduct(favorite.productId)?.price || favorite.price)
                .fontSize(14)
                .fontColor('#FF6B9D')
                .fontWeight(FontWeight.Bold)
                .margin({ top: 4 })

              Text(new Date(favorite.timestamp).toLocaleDateString())
                .fontSize(11)
                .fontColor('#999999')
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(12)
          .backgroundColor('#FAFAFA')
          .borderRadius(12)
          .margin({ bottom: 8 })
          .onClick(() => {
            this.handleProductClick(favorite.productId);
          })
        }, (favorite: IFavorite, index: number) => `fav_${favorite.productId}_${index}`)
        
        // 加载更多按钮
        if (this.hasMoreFavorites) {
          Row() {
            if (this.loadingMoreFavorites) {
              LoadingProgress()
                .width(20)
                .height(20)
                .margin({ right: 8 })
            }
            Text(this.loadingMoreFavorites ? '加载中...' : `加载更多 (${this.allFavorites.length - this.favoritesLoaded})`)
              .fontSize(13)
              .fontColor('#FF6B9D')
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 16 })
          .onClick(() => {
            this.loadMoreFavorites();
          })
        } else if (this.userFavorites.length > 0) {
          Text('已加载全部收藏')
            .fontSize(12)
            .fontColor('#CCCCCC')
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 12, bottom: 16 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
    }
  }
}
