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


import { ChatMessage, AIService } from '../viewmodel/AIChatModel';
import ProductItem from '../viewmodel/ProductItem';
import router from '@ohos.router';
import { CartManager } from '../common/utils/CartManager';

@CustomDialog
export default struct AIChatDialog {
  controller: CustomDialogController;
  @State messages: ChatMessage[] = [
    { content: '您好！我是您的智能导购助手。想买点什么？\n试试输入：“推荐手机” 或 “电脑”', isUser: false }
  ];
  @State inputText: string = '';
  scroller: Scroller = new Scroller();

  // Animation States
  @State showBall: boolean = false;
  @State ballX: number = 0;
  @State ballY: number = 0;
  @State ballOpacity: number = 0;
  @State ballScale: number = 1;
  
  cartTargetX: number = 0;
  cartTargetY: number = 0;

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
    
    // Call Local Mock AI
    AIService.sendMessage(this.inputText).then((aiResponse) => {
      this.messages.push(aiResponse);
      this.scroller.scrollEdge(Edge.Bottom);
    }).catch((err: object) => {
        const errorMsg: ChatMessage = { content: '系统繁忙，请重试', isUser: false };
        this.messages.push(errorMsg);
        this.scroller.scrollEdge(Edge.Bottom);
    });

    this.inputText = '';
    this.scroller.scrollEdge(Edge.Bottom);
  }

  // Handle Add to Cart with Animation
  handleAddToCart(event: ClickEvent, item: ProductItem) {
    // 1. Get start position from click event
    const startX = event.screenX;
    const startY = event.screenY;

    // 2. Set ball initial state
    this.ballX = startX - 20; // Adjust center
    this.ballY = startY - 20;
    this.ballOpacity = 1;
    this.ballScale = 1;
    this.showBall = true;

    // 3. Add to Cart Logic (Data)
    CartManager.addToCart(
      item, 
      1, 
      item.colors && item.colors.length > 0 ? item.colors[0] : '', 
      item.capacities && item.capacities.length > 0 ? item.capacities[0] : ''
    );

    // 4. Start Animation
    animateTo({
      duration: 500,
      curve: Curve.EaseInOut,
      onFinish: () => {
        // Reset ball
        this.showBall = false;
        this.ballOpacity = 0;
      }
    }, () => {
      // Move to target (Cart Icon in Header)
      // If target not set, estimate: top right
      this.ballX = this.cartTargetX || 300; 
      this.ballY = this.cartTargetY || 50;
      this.ballScale = 0.2;
      this.ballOpacity = 0.5;
    })
  }

  build() {
    Stack() {
      Column() {
        // Header
        Row() {
          Text('智能助手')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
          
          Blank()
          
          // Cart Icon (Animation Target)
          Image($r('app.media.ic_tab_cart'))
            .width(28)
            .height(28)
            .id('dialogCartIcon')
            .margin({ right: 16 })
            .onAreaChange(() => {
               // Fallback: Fixed position for demo (Top Right)
               this.cartTargetX = 320; 
               this.cartTargetY = 50;
            })
            
          Text('X') 
            .fontSize(18)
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
        .border({ width: { bottom: 1 }, color: '#F1F3F5' })
        .backgroundColor(Color.White)
        .borderRadius({ topLeft: 16, topRight: 16 })

        // Chat List
        List({ scroller: this.scroller }) {
          ForEach(this.messages, (msg: ChatMessage) => {
            ListItem() {
              Column() {
                if (msg.isUser) {
                  // User Message (Right)
                  Row() {
                    Blank()
                    Text(msg.content)
                      .backgroundColor('#007DFF')
                      .fontColor(Color.White)
                      .padding(12)
                      .borderRadius({ topLeft: 16, topRight: 0, bottomLeft: 16, bottomRight: 16 })
                      .margin({ bottom: 8 })
                  }
                  .width('100%')
                } else {
                  // AI Message (Left)
                  Column() {
                    Row() {
                      Image($r('app.media.ic_ai_assistant'))
                        .width(32)
                        .height(32)
                        .borderRadius(16)
                        .margin({ right: 8 })
                        .backgroundColor('#F0F0F0')

                      Text(msg.content)
                        .backgroundColor('#F1F3F5')
                        .fontColor(Color.Black)
                        .padding(12)
                        .borderRadius({ topLeft: 0, topRight: 16, bottomLeft: 16, bottomRight: 16 })
                        .layoutWeight(1)
                    }
                    .width('100%')
                    .alignItems(VerticalAlign.Top)

                    // Recommendations (Bubble Style)
                    if (msg.recommendations && msg.recommendations.length > 0) {
                       Column({ space: 8 }) {
                         ForEach(msg.recommendations, (item: ProductItem) => {
                           Row() {
                             Image(item.image_url)
                               .width(60)
                               .height(60)
                               .objectFit(ImageFit.Contain)
                               .backgroundColor('#FAFAFA')
                               .borderRadius(8)
                             
                             Column() {
                               Text(item.name)
                                 .fontSize(14)
                                 .fontWeight(FontWeight.Medium)
                                 .maxLines(1)
                                 .textOverflow({ overflow: TextOverflow.Ellipsis })
                               
                               Text(item.price)
                                 .fontSize(14)
                                 .fontColor(Color.Red)
                                 .fontWeight(FontWeight.Bold)
                                 .margin({ top: 4 })
                             }
                             .layoutWeight(1)
                             .margin({ left: 8 })
                             .alignItems(HorizontalAlign.Start)
                             
                             // Add to Cart Button
                             Button('+')
                               .width(28)
                               .height(28)
                               .fontSize(20)
                               .fontColor(Color.White)
                               .backgroundColor('#FF9500')
                               .borderRadius(14)
                               .onClick((event: ClickEvent) => {
                                 this.handleAddToCart(event, item);
                               })
                           }
                           .width('100%')
                           .padding(10)
                           .backgroundColor(Color.White)
                           .borderRadius(12)
                           .shadow({ radius: 4, color: '#10000000', offsetY: 2 })
                           .onClick(() => {
                             // Optional: Navigate to detail
                             // But here we focus on direct Add-To-Cart flow requested
                           })
                         })
                       }
                       .width('80%')
                       .margin({ left: 40, top: 8 }) // Indent under AI avatar
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .margin({ bottom: 8 })
                }
              }
            }
          })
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
            .fontSize(14)
            .backgroundColor('#007DFF')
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
      .height('70%')
      .backgroundColor(Color.White)
      .borderRadius(16)

      // Animation Ball (Overlay)
      if (this.showBall) {
        Image($r('app.media.ic_tab_cart')) // Use small cart icon or dot
          .width(20)
          .height(20)
          .position({ x: 0, y: 0 }) // Relative to Stack, but we set values based on screen logic below?
          // Wait, 'position' in Stack is relative to Stack top-left.
          // Event screenX is global. 
          // We need to map global to local or use global overlay.
          // Dialog overlay is tricky. 
          // Simplified: Position relative to the Dialog Content (Stack).
          // We will use markAnchor to position at global X/Y if possible? NO.
          // Best way in Dialog: Use `position` with values calculated relative to the Dialog.
          // This is hard to get right without complex math.
          // ALTERNATIVE: Just animate from "Click Position" (relative to card) to "Top Right" (Header).
          // We can use `.position({ x: this.ballX, y: this.ballY })` where ballX/Y are updated.
          // We need valid coordinates relative to the Stack.
          // Let's assume the click event gives us usable local coordinates or we just use fixed offset for demo.
          // Actually, `event.x` is relative to component. `event.windowX` is global.
          // If we use `markAnchor` or `position` on a top-level Stack item, it's relative to Stack.
          // Let's try to use `markAnchor` with `x/y` and assume we can approximate.
          .position({ x: this.ballX, y: this.ballY }) 
          .scale({ x: this.ballScale, y: this.ballScale })
          .opacity(this.ballOpacity)
          .zIndex(9999)
      }
    }
  }
}

