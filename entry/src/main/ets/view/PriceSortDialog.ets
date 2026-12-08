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
export default struct PriceSortDialog {
  controller: CustomDialogController;
  @Link sortOrder: string; // 'asc', 'desc', or ''

  build() {
    Column() {
      // Option: Low to High
      Text('价格从低到高')
        .fontSize(16)
        .fontColor(this.sortOrder === 'asc' ? T.accent : T.text)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 16, bottom: 16 })
        .onClick(() => {
          this.sortOrder = 'asc';
          this.controller.close();
        })

      Divider().color(T.background)

      // Option: High to Low
      Text('价格从高到低')
        .fontSize(16)
        .fontColor(this.sortOrder === 'desc' ? T.accent : T.text)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 16, bottom: 16 })
        .onClick(() => {
          this.sortOrder = 'desc';
          this.controller.close();
        })
        
      Divider().color(T.background)
        
      // Cancel / Close
      Text('取消')
        .fontSize(16)
        .fontColor(T.subtle)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 16, bottom: 16 })
        .onClick(() => {
          this.controller.close();
        })

    }
    .width('80%')
    .backgroundColor(Color.White)
    .borderRadius(16)
    .padding(12)
  }
}
