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

@CustomDialog
export default struct AIChatDialog {
  controller: CustomDialogController;
  @State messages: ChatMessage[] = [
    { content: '您好！我是您的智能导购助手。想买点什么？\n试试输入：“推荐手机” 或 “电脑”', isUser: false }
  ];
  @State inputText: string = '';
  scroller: Scroller = new Scroller();

  aboutToAppear() {
    const initPrompt = AppStorage.Get<string>('ai_init_prompt');
    if (initPrompt && initPrompt.length > 0) {
      this.inputText = initPrompt;
      // Delay slightly to ensure UI build? No, modify state is fine. 
      // Need to execute sendMessage.
      // Since aboutToAppear is before build, we can just push to messages directly or wait.
      // But sendMessage uses this.inputText.
      // Let's call sendMessage() but we might need a small delay if it relies on Scroller (which needs build).
      // Scroller needs UI.
      // Better: Use setTimeout.
      setTimeout(() => {
        this.sendMessage();
      }, 100);
      
      // Clear storage
      AppStorage.SetOrCreate('ai_init_prompt', '');
    }
  }

  sendMessage() {
    if (this.inputText.trim().length === 0) {
      return;
    }
    const userMsg: ChatMessage = { content: this.inputText, isUser: true };
    this.messages.push(userMsg);
    
    // Call Real API
    AIService.sendMessage(this.inputText).then((aiResponse) => {
      this.messages.push(aiResponse);
      this.scroller.scrollEdge(Edge.Bottom);
    }).catch((err: object) => {
        const errorMsg: ChatMessage = { content: '网络错误，请稍后重试', isUser: false };
        this.messages.push(errorMsg);
        this.scroller.scrollEdge(Edge.Bottom);
    });

    this.inputText = '';
    this.scroller.scrollEdge(Edge.Bottom);
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('智能助手')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
        Blank()
        Text('X') // Use text 'X' as close button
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
                    .borderRadius(16)
                    .margin({ bottom: 8 })
                }
                .width('100%')
              } else {
                // AI Message (Left)
                Column() {
                  Row() {
                    Text(msg.content)
                      .backgroundColor('#F1F3F5')
                      .fontColor(Color.Black)
                      .padding(12)
                      .borderRadius(16)
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.Start)

                  // Recommendations
                  if (msg.recommendations && msg.recommendations.length > 0) {
                     List({ space: 10 }) {
                       ForEach(msg.recommendations, (item: ProductItem) => {
                         ListItem() {
                           Column() {
                             Image(item.image_url)
                               .width(80)
                               .height(80)
                               .objectFit(ImageFit.Contain)
                             Text(item.name)
                               .fontSize(12)
                               .maxLines(1)
                               .textOverflow({ overflow: TextOverflow.Ellipsis })
                               .width(80)
                             Text(item.price)
                               .fontSize(12)
                               .fontColor(Color.Red)
                           }
                           .padding(8)
                           .backgroundColor(Color.White)
                           .borderRadius(8)
                           .shadow({ radius: 4, color: '#20000000' })
                           .onClick(() => {
                             this.controller.close();
                             router.pushUrl({
                               url: 'pages/ProductDetailPage',
                               params: { product: item }
                             });
                           })
                         }
                       })
                     }
                     .listDirection(Axis.Horizontal)
                     .width('100%')
                     .height(140)
                     .margin({ top: 8 })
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
        TextInput({ text: this.inputText, placeholder: '你想买什么？' })
          .layoutWeight(1)
          .onChange((value) => {
            this.inputText = value;
          })
          .onSubmit(() => {
            this.sendMessage();
          })
        
        Button('发送')
          .margin({ left: 8 })
          .onClick(() => {
            this.sendMessage();
          })
      }
      .width('100%')
      .padding(8)
      .backgroundColor(Color.White)
      .border({ width: { top: 1 }, color: '#F1F3F5' })

    }
    .width('90%')
    .height('70%')
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}
