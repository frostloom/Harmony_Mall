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

@CustomDialog
export default struct PriceDetailDialog {
  controller: CustomDialogController;
  
  // Props
  totalPrice: number = 0;
  totalDiscount: number = 0;
  productTotal: number = 0; // Original Sum

  build() {
    Column() {
      // Header
      Row() {
        Text('优惠明细')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          
        Text('✕')
          .fontSize(20)
          .fontColor(Color.Gray)
          .onClick(() => {
            this.controller.close();
          })
      }
      .width('100%')
      .padding({ top: 16, bottom: 16, left: 16, right: 16 })
      
      // Rows
      Row() {
        Text('商品合计')
          .fontSize(16)
        Blank()
        Text(`¥${this.productTotal}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8, left: 16, right: 16 })
      
      Row() {
        Text('优惠合计')
          .fontSize(16)
        Blank()
        Text(`-¥${this.totalDiscount}`)
          .fontSize(16)
          .fontColor(Color.Red)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8, left: 16, right: 16 })

      Row() {
        Image($r('app.media.ic_red_packet')) // Reuse red packet icon
          .width(16).height(16)
          .margin({ right: 4 })
        Text('平台红包')
          .fontSize(14)
          .fontColor(Color.Gray)
        Blank()
        Text(`¥${this.totalDiscount}`) // Assuming all discount comes from red packet for now
          .fontSize(14)
          .fontColor(Color.Red)
      }
      .width('100%')
      .padding({ top: 4, bottom: 16, left: 16, right: 16 })

      Divider().color(T.background).margin({ left: 16, right: 16 })
      
      // Footer
      Row() {
        Text('合计')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
        Blank()
        Text(`¥${this.totalPrice}`)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .padding({ top: 16, bottom: 24, left: 16, right: 16 })

    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 16, topRight: 16 })
  }
}
