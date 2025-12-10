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

@Entry
@Component
struct ProductDetailPage {
  @State product: ProductItem | undefined = undefined;
  @State comments: IComment[] = [];
  @State commentInput: string = '';
  @State currentUsername: string = '';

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

  build() {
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
              Text(this.product.price)
                .fontSize(24)
                .fontColor(Color.Red)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 16 })

              Text(this.product.name)
                .fontSize(18)
                .fontColor(Color.Black)
                .fontWeight(FontWeight.Medium)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ top: 8 })

              if (this.product.discount) {
                Text(this.product.discount)
                  .fontSize(14)
                  .fontColor(Color.Red)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .border({ width: 1, color: Color.Red, radius: 4 })
                  .margin({ top: 8 })
              }

              if (this.product.promotion) {
                 Text(this.product.promotion)
                  .fontSize(14)
                  .fontColor(Color.Blue)
                  .margin({ top: 8 })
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
    .backgroundColor('#F1F3F5')
  }
}
