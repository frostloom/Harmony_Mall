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

@Entry
@Component
struct ProductDetailPage {
  @State product: ProductItem | undefined = undefined;

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object>;
    if (params && params.product) {
      this.product = params.product as ProductItem;
    }
  }

  build() {
    Column() {
      // Navigation Bar
      Row() {
        Image($r('app.media.ic_more'))
          .width(24)
          .height(24)
          .onClick(() => {
            router.back();
          })
          .margin({ left: 16 })
        
        Text('商品详情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 16 })
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .alignItems(VerticalAlign.Center)

      if (this.product) {
        Column() {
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
        }
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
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
