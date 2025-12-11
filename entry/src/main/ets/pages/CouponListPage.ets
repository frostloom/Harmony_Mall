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
import { getAllCoupons, ICoupon } from '../common/utils/CouponManager';
import promptAction from '@ohos.promptAction';

/**
 * CouponListPage - Display user's coupons
 */
@Entry
@Component
struct CouponListPage {
  @State coupons: ICoupon[] = [];
  @State isLoading: boolean = true;

  async aboutToAppear(): Promise<void> {
    await this.loadCoupons();
  }

  async loadCoupons(): Promise<void> {
    this.isLoading = true;
    this.coupons = await getAllCoupons();
    this.isLoading = false;
  }

  formatDate(isoString: string): string {
    const date = new Date(isoString);
    return `${date.getFullYear()}.${(date.getMonth() + 1).toString().padStart(2, '0')}.${date.getDate().toString().padStart(2, '0')}`;
  }

  isExpired(expiryDate: string): boolean {
    return new Date(expiryDate) < new Date();
  }

  @Builder
  CouponCard(coupon: ICoupon, index: number) {
    Row() {
      // Left side - Amount
      Column() {
        Row() {
          Text('¥')
            .fontSize(16)
            .fontColor(coupon.isUsed || this.isExpired(coupon.expiryDate) ? '#999999' : '#D94838')
            .fontWeight(FontWeight.Bold)
          Text(`${coupon.amount}`)
            .fontSize(36)
            .fontColor(coupon.isUsed || this.isExpired(coupon.expiryDate) ? '#999999' : '#D94838')
            .fontWeight(FontWeight.Bold)
        }
        .alignItems(VerticalAlign.Bottom)
        
        Text(`满${coupon.minSpend}可用`)
          .fontSize(12)
          .fontColor(coupon.isUsed || this.isExpired(coupon.expiryDate) ? '#999999' : '#D94838')
          .margin({ top: 4 })
      }
      .width(100)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor(coupon.isUsed || this.isExpired(coupon.expiryDate) ? '#F5F5F5' : '#FFF5F5')
      .borderRadius({ topLeft: 8, bottomLeft: 8 })

      // Right side - Details
      Column() {
        Text(coupon.name)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(coupon.isUsed || this.isExpired(coupon.expiryDate) ? '#999999' : '#333333')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(`${this.formatDate(coupon.expiryDate)} 到期`)
          .fontSize(12)
          .fontColor(this.isExpired(coupon.expiryDate) ? '#D94838' : '#999999')
          .margin({ top: 6 })

        Text(`${coupon.productCategory}可用`)
          .fontSize(12)
          .fontColor('#999999')
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .height('100%')
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Start)

      // Status/Action
      Column() {
        if (coupon.isUsed) {
          Text('已使用')
            .fontSize(12)
            .fontColor('#999999')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(4)
            .backgroundColor('#F0F0F0')
        } else if (this.isExpired(coupon.expiryDate)) {
          Text('已过期')
            .fontSize(12)
            .fontColor('#999999')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(4)
            .backgroundColor('#F0F0F0')
        } else {
          Button('使用')
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#D94838')
            .height(28)
            .padding({ left: 16, right: 16 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/MainPage' });
              promptAction.showToast({ message: '去购物使用优惠券吧！' });
            })
        }
      }
      .width(70)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height(100)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .shadow({ radius: 4, color: '#10000000', offsetY: 2 })
    .margin({ bottom: 12 })
  }

  build() {
    Column() {
      // Navigation Bar
      Row() {
        Text('<')
          .fontSize(24)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Bold)
          .onClick(() => {
            router.back();
          })
        
        Text('我的优惠券')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .margin({ left: 16 })
        
        Blank()
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .backgroundColor($r('app.color.focus_color'))
      .alignItems(VerticalAlign.Center)
      .padding({ left: 16, right: 16 })

      // Content
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
          Text('加载中...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.coupons.length === 0) {
        // Empty State
        Column() {
          Image($r('app.media.ic_coupon'))
            .width(80)
            .height(80)
            .opacity(0.5)
          Text('暂无优惠券')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ top: 16 })
          Text('去逛逛商品，发现隐藏优惠吧~')
            .fontSize(14)
            .fontColor('#CCCCCC')
            .margin({ top: 8 })
          
          Button('去发现')
            .fontSize(14)
            .fontColor(Color.White)
            .backgroundColor($r('app.color.focus_color'))
            .margin({ top: 24 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/MainPage' });
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // Coupon List
        List() {
          ForEach(this.coupons, (coupon: ICoupon, index: number) => {
            ListItem() {
              this.CouponCard(coupon, index)
            }
          })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
