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
export default struct CouponDialog {
  @StorageProp('careMode') careMode: boolean = false;
  controller: CustomDialogController;
  onReceive: () => void = () => {};

  build() {
    Column() {
      Text('恭喜发现隐藏优惠！')
        .fontSize(T.font(20, this.careMode))
        .fontWeight(FontWeight.Bold)
        .fontColor('#D94838')
        .margin({ top: 24 })
      
      Image($r('app.media.ic_red_packet'))
        .width(80)
        .height(80)
        .margin({ top: 16, bottom: 16 })
      
      Text('¥200')
        .fontSize(T.font(40, this.careMode))
        .fontWeight(FontWeight.Bold)
        .fontColor('#D94838')
      
      Text('数码产品专属优惠券')
        .fontSize(T.font(14, this.careMode))
        .fontColor(Color.Gray)
        .margin({ bottom: 24 })
        
      Button('立即领取')
        .backgroundColor('#D94838')
        .width('80%')
        .height(this.careMode ? 52 : 44)
        .fontSize(T.font(16, this.careMode))
        .onClick(() => {
          this.onReceive();
          this.controller.close();
        })
        .margin({ bottom: 24 })
    }
    .width(300)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}
