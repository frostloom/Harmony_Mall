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
import { getAllCoupons, getUnusedCouponCount, ICoupon } from '../common/utils/CouponManager';
import promptAction from '@ohos.promptAction';

// Grouped coupon type for stacked display
interface GroupedCoupon {
  coupon: ICoupon;
  count: number;
  unusedCount: number;
}

/**
 * CouponListPage - Display user's coupons with stacked grouping
 */
@Entry
@Component
struct CouponListPage {
  @State groupedCoupons: GroupedCoupon[] = [];
  @State isLoading: boolean = true;
  @State totalCount: number = 0;

  async aboutToAppear(): Promise<void> {
    await this.loadCoupons();
  }

  async loadCoupons(): Promise<void> {
    this.isLoading = true;
    const allCoupons = await getAllCoupons();
    this.totalCount = allCoupons.length;
    
    // Group coupons by name + amount + minSpend + productCategory
    const groups = new Map<string, GroupedCoupon>();
    
    for (const coupon of allCoupons) {
      const key = `${coupon.name}-${coupon.amount}-${coupon.minSpend}-${coupon.productCategory}`;
      
      if (groups.has(key)) {
        const group = groups.get(key)!;
        group.count++;
        if (!coupon.isUsed && !this.isExpired(coupon.expiryDate)) {
          group.unusedCount++;
        }
      } else {
        groups.set(key, {
          coupon: coupon,
          count: 1,
          unusedCount: (!coupon.isUsed && !this.isExpired(coupon.expiryDate)) ? 1 : 0
        });
      }
    }
    
    this.groupedCoupons = Array.from(groups.values());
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
  StackedCouponCard(group: GroupedCoupon, index: number) {
    Stack() {
      // Background cards for stacked effect (show max 2 behind)
      if (group.count >= 3) {
        Row()
          .width('96%')
          .height(100)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .position({ x: '2%', y: 8 })
      }
      if (group.count >= 2) {
        Row()
          .width('98%')
          .height(100)
          .backgroundColor('#FAFAFA')
          .borderRadius(8)
          .position({ x: '1%', y: 4 })
      }
      
      // Main coupon card
      Row() {
        // Left side - Amount
        Column() {
          Row() {
            Text('¥')
              .fontSize(16)
              .fontColor(group.unusedCount === 0 ? '#999999' : '#D94838')
              .fontWeight(FontWeight.Bold)
            Text(`${group.coupon.amount}`)
              .fontSize(36)
              .fontColor(group.unusedCount === 0 ? '#999999' : '#D94838')
              .fontWeight(FontWeight.Bold)
          }
          .alignItems(VerticalAlign.Bottom)
          
          Text(`满${group.coupon.minSpend}可用`)
            .fontSize(12)
            .fontColor(group.unusedCount === 0 ? '#999999' : '#D94838')
            .margin({ top: 4 })
        }
        .width(100)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(group.unusedCount === 0 ? '#F5F5F5' : '#FFF5F5')
        .borderRadius({ topLeft: 8, bottomLeft: 8 })

        // Right side - Details
        Column() {
          Row() {
            Text(group.coupon.name)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(group.unusedCount === 0 ? '#999999' : '#333333')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            
            // Count badge
            if (group.count > 1) {
              Text(`x${group.count}`)
                .fontSize(12)
                .fontColor(Color.White)
                .backgroundColor('#FF6B9D')
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(10)
                .margin({ left: 8 })
            }
          }
          .width('100%')

          Text(`${this.formatDate(group.coupon.expiryDate)} 到期`)
            .fontSize(12)
            .fontColor(this.isExpired(group.coupon.expiryDate) ? '#D94838' : '#999999')
            .margin({ top: 6 })

          Text(`${group.coupon.productCategory}可用`)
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
          if (group.unusedCount === 0) {
            Text('已用完')
              .fontSize(12)
              .fontColor('#999999')
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(4)
              .backgroundColor('#F0F0F0')
          } else {
            Column() {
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
              
              if (group.unusedCount > 1) {
                Text(`还有${group.unusedCount}张`)
                  .fontSize(10)
                  .fontColor('#D94838')
                  .margin({ top: 4 })
              }
            }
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
    }
    .width('100%')
    .height(group.count >= 3 ? 116 : (group.count >= 2 ? 112 : 108))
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
        
        if (this.totalCount > 0) {
          Text(`(${this.totalCount}张)`)
            .fontSize(14)
            .fontColor('rgba(255,255,255,0.8)')
            .margin({ left: 4 })
        }
        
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
      } else if (this.groupedCoupons.length === 0) {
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
        // Coupon List with Stacked Display
        List() {
          ForEach(this.groupedCoupons, (group: GroupedCoupon, index: number) => {
            ListItem() {
              this.StackedCouponCard(group, index)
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
