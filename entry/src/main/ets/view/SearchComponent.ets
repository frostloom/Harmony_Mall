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

import { CommonConstants as Const } from '../common/constants/CommonConstants';
import router from '@ohos.router';

/**
 * Search component.
 *
 * Usage: Directly reference SearchComponent().
 */
@Component
export default struct SearchComponent {
  @Link searchKeyword: string;
  @Prop isResultPage: boolean = false;
  @Prop showBackButton: boolean = false;

  private onSearch() {
    if (!this.isResultPage) {
      router.pushUrl({
        url: 'pages/SearchResultPage',
        params: {
          keyword: this.searchKeyword
        }
      });
    }
  }

  build() {
    Row() {
      if (this.showBackButton) {
        Text('←')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .margin({ right: 12 })
          .onClick(() => {
            router.back();
          })
      }

      Search({ value: this.searchKeyword, placeholder: $r('app.string.search_text') })
        .width(Const.FULL_WIDTH)
        .layoutWeight(1)
        .height($r('app.float.search_swiper_height'))
        .borderRadius($r('app.float.search_radius'))
        .backgroundColor(Color.White)
        .margin({ right: 8 })
        .onChange((value: string) => {
          this.searchKeyword = value;
        })
        .onSubmit((value: string) => {
          this.searchKeyword = value;
          this.onSearch();
        })
      
      Button('搜索')
        .type(ButtonType.Normal)
        .height($r('app.float.search_swiper_height'))
        .borderRadius($r('app.float.search_radius'))
        .fontSize(16)
        .fontColor(Color.White)
        .backgroundColor('#007DFF') // Standard Blue
        .onClick(() => {
           this.onSearch();
        })
    }
    .width(Const.FULL_WIDTH)
    .margin({ top: $r('app.float.search_margin_top') })
    .padding({ left: $r('app.float.search_margin_left'), right: $r('app.float.search_margin_right') })
  }
}