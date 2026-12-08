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
  onReceive: () => Promise<boolean> = async () => false;
  @State receiving: boolean = false;
  @State error: string = '';

  private async receive(): Promise<void> {
    if (this.receiving) return;
    this.receiving = true;
    this.error = '';
    try {
      if (await this.onReceive()) this.controller.close();
      else this.error = '暂未领取成功，请重试';
    } catch (_) { this.error = '暂未领取成功，请重试'; }
    finally { this.receiving = false; }
  }

  build() {
    Column() {
      Row() {
        Text('数码好物专享').layoutWeight(1)
          .fontSize(T.font(20, this.careMode)).fontWeight(FontWeight.Bold).fontColor(T.text)
        Button('×', { type: ButtonType.Normal }).width(44).height(44).padding(0).fontSize(26)
          .backgroundColor(Color.Transparent).fontColor(T.muted).accessibilityText('关闭领券弹窗')
          .enabled(!this.receiving).onClick(() => this.controller.close())
      }.width('100%').padding({ left: 20, right: 10, top: 8 })
      Text('满3000元可用')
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
        .margin({ bottom: 8 })
      Text('仅限手机、数码 · 领取后7天有效').fontSize(this.careMode ? 17 : 12)
        .fontColor(T.muted).textAlign(TextAlign.Center).padding({ left: 20, right: 20, bottom: 16 })
      if (this.error) { Text(this.error).fontSize(14).fontColor(T.accent).padding({ bottom: 12 }) }
        
      Button(this.receiving ? '正在领取…' : '立即领取')
        .backgroundColor('#D94838')
        .width('80%')
        .height(this.careMode ? 52 : 44)
        .fontSize(T.font(16, this.careMode))
        .enabled(!this.receiving).onClick(() => this.receive())
        .margin({ bottom: 24 })
    }
    .width('90%').constraintSize({ maxWidth: 420 })
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}
