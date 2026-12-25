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


import { ChatMessage, AIService, PendingActionCard } from '../viewmodel/AIChatModel';
import ProductItem, { IProductItem } from '../viewmodel/ProductItem';
import router from '@ohos.router';
import { CartManager } from '../common/utils/CartManager';

import promptAction from '@ohos.promptAction';

@CustomDialog
export default struct AIChatDialog {
  @StorageProp('careMode') careMode: boolean = false;
  controller: CustomDialogController;
  @State messages: ChatMessage[] = [
    { content: '您好！我是好物商城智能导购。想买点什么？\n可以让我推荐商品，确认后加入购物车。', isUser: false }
  ];
  @State inputText: string = '';
  @State isThinking: boolean = false;
  @State resolvingActionId: string = '';
  scroller: Scroller = new Scroller();

  aboutToAppear() {
    const initPrompt = AppStorage.Get<string>('ai_init_prompt');
    if (initPrompt && initPrompt.length > 0) {
      this.inputText = initPrompt;
      setTimeout(() => {
        this.sendMessage();
      }, 100);
      AppStorage.SetOrCreate('ai_init_prompt', '');
    }
  }

  sendMessage() {
    if (this.inputText.trim().length === 0) {
      return;
    }
    const userMsg: ChatMessage = { content: this.inputText, isUser: true };
    this.messages.push(userMsg);
    this.inputText = '';
    this.isThinking = true;
    this.scroller.scrollEdge(Edge.Bottom);
    
    // Call AI Service
    AIService.sendMessage(userMsg.content).then((aiResponse) => {
      this.messages.push(aiResponse);
      this.isThinking = false;
      this.scroller.scrollEdge(Edge.Bottom);
    }).catch((err: object) => {
        const errorMsg: ChatMessage = { content: '系统繁忙，请重试', isUser: false };
        this.messages.push(errorMsg);
        this.isThinking = false;
        this.scroller.scrollEdge(Edge.Bottom);
    });
  }

  handlePendingAction(messageIndex: number, action: PendingActionCard, decision: string): void {
    if (this.resolvingActionId.length > 0) return;
    const message = this.messages[messageIndex];
    if (!message) return;
    this.resolvingActionId = action.actionId;
    const sessionId = message.pendingSessionId || '';
    AIService.resolveAction(sessionId, action.actionId, decision).then(async (reply: string) => {
      const updated: ChatMessage = {
        content: message.content,
        isUser: false,
        recommendations: message.recommendations,
        pendingActions: [],
        pendingSessionId: message.pendingSessionId
      };
      this.messages.splice(messageIndex, 1, updated);
      this.messages.push({ content: reply, isUser: false });
      if (decision === 'confirm') {
        if (action.tool.indexOf('cart') >= 0 || action.tool.indexOf('after_sale') < 0) {
          await CartManager.loadFromServer();
        }
        promptAction.showToast({ message: action.tool.indexOf('cart') >= 0 ? '已加入购物车' : '操作已完成' });
      } else {
        promptAction.showToast({ message: '已取消' });
      }
      this.resolvingActionId = '';
      this.scroller.scrollEdge(Edge.Bottom);
    }).catch(() => {
      this.resolvingActionId = '';
      promptAction.showToast({ message: '操作失败，请重试' });
    });
  }

  // Handle Add to Cart (No Animation, just Toast)
  // 支持 ProductItem 类和 IProductItem 接口
  async handleAddToCart(event: ClickEvent, item: IProductItem) {
    // Add to Cart Logic (Data)
    await CartManager.addToCart(
      item, 
      1, 
      item.colors && item.colors.length > 0 ? item.colors[0] : '', 
      item.capacities && item.capacities.length > 0 ? item.capacities[0] : ''
    );

    // Show Toast
    promptAction.showToast({
       message: '已加入购物车',
       duration: 2000
    });
  }

  build() {
    Stack() {
      Column() {
        // Header
        Row() {
          Text('智能助手')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
          
          Blank()
          
          // Cart Icon (Animation Target -> Navigation)
          Image($r('app.media.ic_tab_cart'))
            .width(28)
            .height(28)
            .id('dialogCartIcon')
            .margin({ right: 16 })
            .onClick(() => {
               // Close dialog first? Optional. Usually yes.
               this.controller.close();
               router.pushUrl({
                 url: 'pages/CartPage'
               });
            })
            
          Text('X') 
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .width(24)
            .height(24)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.controller.close();
            })
        }
        .width('100%')
        .padding(16)
        .border({ width: { bottom: 1 }, color: T.accentSoft })
        .backgroundColor(T.accentSoft)
        .borderRadius({ topLeft: 16, topRight: 16 })

        // Chat List
        List({ scroller: this.scroller }) {
          ForEach(this.messages, (msg: ChatMessage, messageIndex: number) => {
            ListItem() {
              Column() {
                if (msg.isUser) {
                  // User Message (Right)
                  Row() {
                    Blank()
                    Text(msg.content)
                      .backgroundColor(T.accentSoft)
                      .fontColor(T.text)
                      .padding(12)
                      .borderRadius({ topLeft: 16, topRight: 0, bottomLeft: 16, bottomRight: 16 })
                      .margin({ bottom: 8 })
                  }
                  .width('100%')
                } else {
                  // AI Message (Left)
                  Column() {
                    Row() {
                      Image($r('app.media.haowu_brand_mark'))
                        .width(32)
                        .height(32)
                        .borderRadius(16)
                        .margin({ right: 8 })
                        .backgroundColor(T.background)

                      Text(msg.content)
                        .backgroundColor(T.background)
                        .fontColor(T.muted)
                        .padding(12)
                        .borderRadius({ topLeft: 0, topRight: 16, bottomLeft: 16, bottomRight: 16 })
                        .layoutWeight(1)
                    }
                    .width('100%')
                    .alignItems(VerticalAlign.Top)

                    // Pending write-action confirmation card
                    if (msg.pendingActions && msg.pendingActions.length > 0) {
                      Column({ space: 10 }) {
                        ForEach(msg.pendingActions, (action: PendingActionCard) => {
                          Column({ space: 8 }) {
                            Text(action.displayName || '待确认操作')
                              .fontSize(T.font(14, this.careMode))
                              .fontWeight(FontWeight.Bold)
                              .fontColor(T.text)
                              .width('100%')
                            Text(action.preview)
                              .fontSize(T.font(13, this.careMode))
                              .fontColor(T.muted)
                              .width('100%')
                            Row({ space: 10 }) {
                              Button('取消')
                                .layoutWeight(1)
                                .height(38)
                                .fontSize(T.font(13, this.careMode))
                                .fontColor(T.text)
                                .backgroundColor(T.background)
                                .borderRadius(19)
                                .enabled(this.resolvingActionId.length === 0)
                                .onClick(() => { this.handlePendingAction(messageIndex, action, 'cancel'); })
                              Button(this.resolvingActionId === action.actionId ? '处理中…' : '确认')
                                .layoutWeight(1)
                                .height(38)
                                .fontSize(T.font(13, this.careMode))
                                .fontColor(Color.White)
                                .backgroundColor(T.accent)
                                .borderRadius(19)
                                .enabled(this.resolvingActionId.length === 0)
                                .onClick(() => { this.handlePendingAction(messageIndex, action, 'confirm'); })
                            }.width('100%')
                          }
                          .width('100%')
                          .padding(12)
                          .backgroundColor(Color.White)
                          .borderRadius(12)
                          .border({ width: 1, color: T.accentSoft })
                        }, (action: PendingActionCard) => action.actionId)
                      }
                      .width('85%')
                      .margin({ left: 40, top: 8 })
                    }

                    // Recommendations (Bubble Style)
                    if (msg.recommendations && msg.recommendations.length > 0) {
                       Column({ space: 12 }) {
                         ForEach(msg.recommendations, (item: IProductItem) => {
                           Row() {
                             // 1. Image (Left)
                             Image(item.image_url)
                               .width(60)
                               .height(60)
                               .objectFit(ImageFit.Contain)
                               .backgroundColor(Color.White)
                               .borderRadius(8)
                               .border({ width: 0.5, color: '#E5E5E5' }) // Light gray border
                             
                             // 2. Info (Middle)
                             Column() {
                               // Name
                               Text(item.name)
                                 .fontSize(T.font(14, this.careMode))
                                 .fontWeight(FontWeight.Bold)
                                 .fontColor(Color.Black)
                                 .maxLines(1)
                                 .textOverflow({ overflow: TextOverflow.Ellipsis })
                                 .width('100%')
                               
                               // Tags
                               Row({ space: 4 }) {
                                 if (item.promotion) {
                                   Text(item.promotion)
                                     .fontSize(T.font(10, this.careMode))
                                     .fontColor('#999999')
                                     .backgroundColor('#F5F5F5')
                                     .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                                     .borderRadius(4)
                                 }
                                 Text('现货') // Example static tag
                                   .fontSize(T.font(10, this.careMode))
                                   .fontColor('#999999')
                                   .backgroundColor('#F5F5F5')
                                   .padding({ left: 4, right: 4, top: 2, bottom: 2 })
                                   .borderRadius(4)
                               }
                               .margin({ top: 4, bottom: 4 })

                               // Price
                               Text(item.price)
                                 .fontSize(T.font(16, this.careMode))
                                 .fontColor('#FF4040') // Red
                                 .fontWeight(FontWeight.Bold)
                             }
                             .layoutWeight(1)
                             .margin({ left: 12 })
                             .alignItems(HorizontalAlign.Start)
                             
                             // 3. Action Button (Right) - Circular Light Red with White Cart Icon
                             Button({ type: ButtonType.Circle }) {
                               Image($r('app.media.ic_tab_cart'))
                                 .width(16)
                                 .height(16)
                                 .fillColor(Color.White) 
                             }
                             .width(32)
                             .height(32)
                             .backgroundColor('#FF6B6B') // Light Red / Salmon
                             .onClick((event: ClickEvent) => {
                               this.handleAddToCart(event, item);
                             })
                           }
                           .width('100%')
                           .padding(12)
                           .backgroundColor(Color.White)
                           .borderRadius(12)
                           .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 2 }) // Elevation
                           .alignItems(VerticalAlign.Center)
                           .onClick(() => {
                             // Optional: Navigate to detail
                           })
                         })
                       }
                       .width('85%') // Slightly narrower to fit bubble feel
                       .margin({ left: 40, top: 12 }) // Indent under AI avatar
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .margin({ bottom: 8 })
                }
              }
            }
          })

          // Thinking Indicator
          if (this.isThinking) {
             ListItem() {
               Row() {
                 Image($r('app.media.haowu_brand_mark'))
                   .width(32)
                   .height(32)
                   .borderRadius(16)
                   .margin({ right: 8 })
                   .backgroundColor(T.background)
                 
                 Text('AI 正在思考中...')
                   .fontSize(T.font(14, this.careMode))
                   .fontColor(Color.Gray)
                   .backgroundColor('#F1F3F5')
                   .padding(12)
                   .borderRadius({ topLeft: 0, topRight: 16, bottomLeft: 16, bottomRight: 16 })
               }
               .width('100%')
               .alignItems(VerticalAlign.Center)
               .margin({ bottom: 8 })
             }
          }
        }
        .layoutWeight(1)
        .width('100%')
        .padding(16)

        // Input Area
        Row() {
          TextInput({ text: this.inputText, placeholder: '想买点什么？(试试 "推荐手机")' })
            .layoutWeight(1)
            .height(40)
            .backgroundColor('#F5F5F5')
            .borderRadius(20)
            .padding({ left: 16 })
            .onChange((value) => {
               this.inputText = value;
            })
            .onSubmit(() => {
              this.sendMessage();
            })
          
          Button('发送')
            .height(36)
            .fontSize(T.font(14, this.careMode))
            .backgroundColor('#FF9CAD')
            .borderRadius(18)
            .margin({ left: 8 })
            .onClick(() => {
              this.sendMessage();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor(Color.White)
        .border({ width: { top: 1 }, color: '#F1F3F5' })

      }
      .width('90%')
      .height('55%')
      .backgroundColor('#FFFAF0')
      .borderRadius(16)


    }
  }
}

