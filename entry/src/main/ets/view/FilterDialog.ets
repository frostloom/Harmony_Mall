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

import { classifyTitle } from '../viewmodel/HomeViewModel';

@CustomDialog
export default struct FilterDialog {
  controller: CustomDialogController;
  @Link selectedIndex: number; // 0 for All, 1+ for specific categories
  @State tempSelectedIndex: number = 0;

  aboutToAppear() {
    this.tempSelectedIndex = this.selectedIndex;
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('全部筛选')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
        Blank()
        Image($r('app.media.ic_public_cancel'))
          .width(20)
          .height(20)
          .onClick(() => {
            this.controller.close();
          })
      }
      .width('100%')
      .padding(16)
      .alignItems(VerticalAlign.Center)

      // Content
      Scroll() {
        Column() {
          Text('分类')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .width('100%')
            .margin({ top: 12, bottom: 12 })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(classifyTitle, (item: Resource, index: number) => {
              // Skip "All" (index 0) if we treat filter as specific options, or keep it?
              // Usually filters have "Brand", "Color" etc. Here we map Category to Filter.
              // Let's exclude "Homepage/All" (index 0) from the specific filter list if it's redundant,
              // or keep it as "All Categories". Let's keep it but maybe style differently?
              // Actually classifyTitle[0] is '首页' (Home) which effectively means All.
              
              if (index > 0) {
                Text(item)
                  .fontSize(14)
                  .fontColor(this.tempSelectedIndex === index ? T.accent : T.muted)
                  .backgroundColor(this.tempSelectedIndex === index ? T.accentSoft : T.background)
                  .padding({ top: 8, bottom: 8, left: 16, right: 16 })
                  .borderRadius(16)
                  .margin({ right: 12, bottom: 12 })
                  .onClick(() => {
                    if (this.tempSelectedIndex === index) {
                       this.tempSelectedIndex = 0; // Toggle off -> All
                    } else {
                       this.tempSelectedIndex = index;
                    }
                  })
                  .border({ width: 1, color: this.tempSelectedIndex === index ? T.accent : 'transparent' })
              }
            }, (item: Resource) => JSON.stringify(item))
          }
        }
        .padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)

      // Footer Buttons
      Row() {
        Button('清空筛选')
          .type(ButtonType.Normal)
          .backgroundColor(T.background)
          .fontColor(T.muted)
          .fontSize(16)
          .layoutWeight(1)
          .height(44)
          .borderRadius(22)
          .margin({ right: 12 })
          .onClick(() => {
            this.tempSelectedIndex = 0;
          })

        Button('确定')
          .type(ButtonType.Normal)
          .backgroundColor(T.accent) // Orange-ish
          .fontColor(Color.White)
          .fontSize(16)
          .layoutWeight(1)
          .height(44)
          .borderRadius(22)
          .onClick(() => {
            this.selectedIndex = this.tempSelectedIndex;
            this.controller.close();
          })
      }
      .padding(16)
      .width('100%')
      .backgroundColor(Color.White)
    }
    .width('100%')
    .height('60%') // Half screen height
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 24, topRight: 24 })
    .alignItems(HorizontalAlign.Start)
  }
}
