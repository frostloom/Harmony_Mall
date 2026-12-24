/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * ...
 */

import router from '@ohos.router';
import inputMethod from '@ohos.inputMethod';
import promptAction from '@ohos.promptAction';
import { IComment, IReply } from '../common/bean/Comment';
import { CommentManager } from '../common/utils/CommentManager';
import { UserManager } from '../common/utils/UserManager';

/**
 * 回复头像组件 - 动态获取用户最新头像
 */
@Component
struct ReplyAvatarComponent {
  @Prop username: string = '';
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

@Entry
@Component
struct CommentDetailPage {
  @State comment: IComment | null = null;
  @State productId: string = '';
  @State currentUsername: string = '';
  @State currentUserAvatar: string = '';
  @State replyInput: string = '';
  @State replyingToUsername: string = '';
  @State replyingToReplyId: string = '';
  @State refreshCounter: number = 0;
  @StorageLink('topRectHeight') topRectHeight: number = 0;

  // 获取安全区域顶部高度
  getSafeTop(): number {
    return this.getUIContext().px2vp(this.topRectHeight || 0);
  }

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      this.comment = params.comment as IComment;
      this.productId = (params.productId as string) || '';
      this.currentUsername = (params.currentUsername as string) || '';
      this.currentUserAvatar = (params.currentUserAvatar as string) || '';
    }
    
    // 重新从服务器加载评论以获取最新回复
    await this.reloadComment();
  }

  async reloadComment(): Promise<void> {
    if (this.comment && this.productId) {
      const comments = await CommentManager.getCommentsByProductId(this.productId);
      const updated = comments.find(c => c.id === this.comment?.id);
      if (updated) {
        this.comment = updated;
        this.refreshCounter++;
      }
    }
  }

  formatTimestamp(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();

    if (diff < 60000) {
      return '刚刚';
    } else if (diff < 3600000) {
      return Math.floor(diff / 60000) + '分钟前';
    } else if (diff < 86400000) {
      return Math.floor(diff / 3600000) + '小时前';
    } else if (diff < 604800000) {
      return Math.floor(diff / 86400000) + '天前';
    } else {
      return `${date.getMonth() + 1}-${date.getDate()}`;
    }
  }

  async handleSendReply(): Promise<void> {
    if (!this.replyInput.trim()) {
      promptAction.showToast({ message: '请输入回复内容' });
      return;
    }

    if (!this.comment) return;

    const replyContent = this.replyInput;
    const replyingTo = this.replyingToUsername;
    const replyingToReplyId = this.replyingToReplyId;
    
    this.replyInput = '';
    this.replyingToUsername = '';
    this.replyingToReplyId = '';
    inputMethod.getController().stopInputSession();

    const success = await CommentManager.addReply(
      this.comment.id,
      this.currentUsername,
      replyContent,
      this.currentUserAvatar,
      replyingTo || undefined,
      replyingToReplyId.length > 0 ? replyingToReplyId : undefined
    );

    if (success) {
      await this.reloadComment();
      promptAction.showToast({ message: '回复成功' });
    } else {
      this.replyInput = replyContent;
      this.replyingToUsername = replyingTo;
      this.replyingToReplyId = replyingToReplyId;
      promptAction.showToast({ message: CommentManager.lastError && CommentManager.lastError.length > 0
        ? CommentManager.lastError : '回复失败，请重试' });
    }
  }

  async handleLikeReply(replyId: string): Promise<void> {
    const success = await CommentManager.toggleReplyLike(this.comment ? this.comment.id : '', replyId, this.currentUsername);
    if (success) {
      await this.reloadComment();
    } else {
      promptAction.showToast({ message: '操作失败，请重试' });
    }
  }

  async handleDislikeReply(replyId: string): Promise<void> {
    const success = await CommentManager.toggleReplyDislike(this.comment ? this.comment.id : '', replyId, this.currentUsername);
    if (success) {
      await this.reloadComment();
    } else {
      promptAction.showToast({ message: '操作失败，请重试' });
    }
  }

  async handleDeleteReply(replyId: string): Promise<void> {
    const success = await CommentManager.deleteReply(this.comment ? this.comment.id : '', replyId);
    if (success) {
      await this.reloadComment();
      promptAction.showToast({ message: '删除成功' });
    } else {
      promptAction.showToast({ message: '删除失败，请重试' });
    }
  }

  build() {
    Column() {
      // Navigation Bar with pastel macaron style - 与商品详情页保持一致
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

          Text('评论详情')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#5A3E5E')
            .margin({ left: 8 })

          Blank()
        }
        .width('100%')
        .height(48)
        .alignItems(VerticalAlign.Center)
        .padding({ bottom: 12 })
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

      // 评论内容区域
      if (this.comment) {
        Scroll() {
          Column() {
            // 主评论
            Row() {
              ReplyAvatarComponent({ username: this.comment.username })
                .width(44)
                .height(44)
                .margin({ right: 12 })
                .onClick(() => {
                  if (this.comment && this.comment.username !== this.currentUsername) {
                    router.pushUrl({
                      url: 'pages/UserProfilePage',
                      params: { username: this.comment.username }
                    });
                  }
                })

              Column() {
                Row() {
                  Text(this.comment.nickname || this.comment.username)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#333333')
                  Blank()
                  Text(this.formatTimestamp(this.comment.timestamp))
                    .fontSize(12)
                    .fontColor('#999999')
                }
                .width('100%')
                .margin({ bottom: 8 })

                Text(this.comment.content)
                  .fontSize(15)
                  .fontColor('#333333')
                  .lineHeight(22)
                  .width('100%')
                  .margin({ bottom: 12 })

                // 主评论操作栏
                Row() {
                  Row({ space: 4 }) {
                    Text(this.comment.userVote === 'like' ? '👍' : '👍🏻')
                      .fontSize(14)
                    Text(this.comment.likes > 0 ? `${this.comment.likes}` : '赞')
                      .fontSize(13)
                      .fontColor(this.comment.userVote === 'like' ? '#FF6B00' : '#999999')
                  }
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(12)
                  .backgroundColor(this.comment.userVote === 'like' ? '#FFD9E8' : '#FFE7F1')

                  Row({ space: 4 }) {
                    Text(this.comment.userVote === 'dislike' ? '👎' : '👎🏻')
                      .fontSize(14)
                    Text(this.comment.dislikes > 0 ? `${this.comment.dislikes}` : '踩')
                      .fontSize(13)
                      .fontColor(this.comment.userVote === 'dislike' ? '#FF6B00' : '#999999')
                  }
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(12)
                  .backgroundColor(this.comment.userVote === 'dislike' ? '#E8E8E8' : '#F6F6F6')
                  .margin({ left: 8 })

                  Text('回复')
                    .fontSize(13)
                    .fontColor('#FF6F92')
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .borderRadius(12)
                    .backgroundColor('#FFE7F1')
                    .margin({ left: 8 })
                    .onClick(() => {
                      if (this.comment) {
                        this.replyingToUsername = '';
                      }
                    })
                }
                .width('100%')
              }
              .layoutWeight(1)
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#FFFFFF')
            .alignItems(VerticalAlign.Top)

            // 回复列表标题
            Row() {
              Text(`全部回复 (${this.comment.replies?.length || 0})`)
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333333')
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor('#F5F5F5')

            // 回复列表
            if (this.comment.replies && this.comment.replies.length > 0) {
              ForEach(this.comment.replies, (reply: IReply) => {
                Row() {
                  ReplyAvatarComponent({ username: reply.username })
                    .width(36)
                    .height(36)
                    .margin({ right: 10 })
                    .onClick(() => {
                      if (reply.username !== this.currentUsername) {
                        router.pushUrl({
                          url: 'pages/UserProfilePage',
                          params: { username: reply.username }
                        });
                      }
                    })

                  Column() {
                    Row() {
                      Text(reply.nickname || reply.username)
                        .fontSize(14)
                        .fontWeight(FontWeight.Medium)
                        .fontColor('#333333')
                      if (reply.replyToUsername) {
                        Text(' 回复 ')
                          .fontSize(13)
                          .fontColor('#999999')
                        Text(reply.replyToNickname || reply.replyToUsername)
                          .fontSize(14)
                          .fontWeight(FontWeight.Medium)
                          .fontColor('#333333')
                          .onClick(() => {
                            if (reply.replyToUsername && reply.replyToUsername !== this.currentUsername) {
                              router.pushUrl({
                                url: 'pages/UserProfilePage',
                                params: { username: reply.replyToUsername }
                              });
                            }
                          })
                      }
                      Blank()
                      Text(this.formatTimestamp(reply.timestamp))
                        .fontSize(12)
                        .fontColor('#999999')
                    }
                    .width('100%')
                    .margin({ bottom: 6 })

                    Text(reply.content)
                      .fontSize(14)
                      .fontColor('#333333')
                      .lineHeight(20)
                      .width('100%')
                      .margin({ bottom: 10 })

                    // 回复操作栏
                    Row() {
                      Row({ space: 4 }) {
                        Text(reply.userVote === 'like' ? '👍' : '👍🏻')
                          .fontSize(13)
                        Text(reply.likes > 0 ? `${reply.likes}` : '赞')
                          .fontSize(12)
                          .fontColor(reply.userVote === 'like' ? '#FF6B00' : '#999999')
                      }
                      .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                      .borderRadius(10)
                      .backgroundColor(reply.userVote === 'like' ? '#FFD9E8' : '#FFE7F1')
                      .onClick(() => {
                        this.handleLikeReply(reply.id);
                      })

                      Row({ space: 4 }) {
                        Text(reply.userVote === 'dislike' ? '👎' : '👎🏻')
                          .fontSize(13)
                        Text(reply.dislikes > 0 ? `${reply.dislikes}` : '踩')
                          .fontSize(12)
                          .fontColor(reply.userVote === 'dislike' ? '#FF6B00' : '#999999')
                      }
                      .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                      .borderRadius(10)
                      .backgroundColor(reply.userVote === 'dislike' ? '#E8E8E8' : '#F6F6F6')
                      .margin({ left: 6 })
                      .onClick(() => {
                        this.handleDislikeReply(reply.id);
                      })

                      Text('回复')
                        .fontSize(12)
                        .fontColor('#FF6F92')
                        .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                        .borderRadius(10)
                        .backgroundColor('#FFE7F1')
                        .margin({ left: 6 })
                        .onClick(() => {
                          this.replyingToUsername = reply.nickname || reply.username;
                          this.replyingToReplyId = reply.id.toString();
                        })

                      Blank()

                      if (reply.username === this.currentUsername) {
                        Text('删除')
                          .fontSize(12)
                          .fontColor('#FF6B6B')
                          .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                          .borderRadius(10)
                          .backgroundColor('#FFF0F0')
                          .onClick(() => {
                            this.handleDeleteReply(reply.id);
                          })
                      }
                    }
                    .width('100%')
                  }
                  .layoutWeight(1)
                }
                .width('100%')
                .padding(16)
                .backgroundColor('#FFFFFF')
                .alignItems(VerticalAlign.Top)
                .border({ width: { bottom: 0.5 }, color: '#F0F0F0' })
              }, (reply: IReply) => reply.id + '_' + this.refreshCounter)
            } else {
              Column() {
                Text('暂无回复')
                  .fontSize(14)
                  .fontColor('#999999')
              }
              .width('100%')
              .padding(40)
              .justifyContent(FlexAlign.Center)
            }
          }
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }

      // 底部回复输入框
      Column() {
        if (this.replyingToUsername) {
          Row() {
            Text(`回复 ${this.replyingToUsername}`)
              .fontSize(13)
              .fontColor('#666666')
            Blank()
            Text('取消')
              .fontSize(13)
              .fontColor('#FF6B00')
              .onClick(() => {
                this.replyingToUsername = '';
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .backgroundColor('#FFF8F0')
        }

        Row() {
          Image(this.currentUserAvatar || $r('app.media.icon'))
            .width(36)
            .height(36)
            .borderRadius(18)
            .margin({ right: 8 })

          TextInput({
            placeholder: this.replyingToUsername ? `回复 ${this.replyingToUsername}` : '说点什么...',
            text: this.replyInput
          })
            .layoutWeight(1)
            .height(40)
            .backgroundColor('#F5F5F5')
            .borderRadius(20)
            .padding({ left: 16, right: 16 })
            .enableKeyboardOnFocus(false)
            .onChange((value: string) => {
              this.replyInput = value;
            })

          Button('发送')
            .fontSize(14)
            .height(40)
            .backgroundColor('#FF6B00')
            .margin({ left: 8 })
            .onClick(() => {
              this.handleSendReply();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 12 })
      }
      .width('100%')
      .backgroundColor('#FFFFFF')
      .border({ width: { top: 0.5 }, color: '#E8E8E8' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
