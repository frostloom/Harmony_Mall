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
import PastelHeader from '../view/PastelHeader';

// Grouped coupon type for stacked display
interface GroupedCoupon {
  coupon: ICoupon;
  count: number;
  unusedCount: number;
}

/**
 * CouponListPage - Display user's coupons with stacked grouping
 * Style: Modern Cute (Pastel colors, rounded corners, soft shadows)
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
    
    // 只统计可用的优惠券（未使用且未过期）
    this.totalCount = allCoupons.filter(c => !c.isUsed && !this.isExpired(c.expiryDate)).length;
    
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
          .width('94%')
          .height(110)
          .backgroundColor('rgba(255, 229, 241, 0.6)') // Very light pink
          .borderRadius(20)
          .position({ x: '3%', y: 12 })
      }
      if (group.count >= 2) {
        Row()
          .width('97%')
          .height(110)
          .backgroundColor('rgba(255, 246, 230, 0.8)') // Very light orange
          .borderRadius(20)
          .position({ x: '1.5%', y: 6 })
      }
      
      // Main coupon card
      Row() {
        // Left side - Amount
        Column() {
          Row() {
            Text('¥')
              .fontSize(18)
              .fontColor(group.unusedCount === 0 ? '#BDBDBD' : '#FF6B9D') // Pink for active
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: 4 })
            Text(`${group.coupon.amount}`)
              .fontSize(40)
              .fontColor(group.unusedCount === 0 ? '#BDBDBD' : '#FF6B9D')
              .fontWeight(FontWeight.Bold)
          }
          .alignItems(VerticalAlign.Bottom)
          
          Text(`满${group.coupon.minSpend}可用`)
            .fontSize(12)
            .fontColor(group.unusedCount === 0 ? '#BDBDBD' : '#FF6B9D')
            .opacity(0.8)
            .margin({ top: 2 })
        }
        .width(110)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(group.unusedCount === 0 ? '#F5F5F5' : '#FFF0F5') // Lavender blush
        .borderRadius({ topLeft: 20, bottomLeft: 20 })
        .border({ width: { right: 1 }, color: '#F0F0F0', style: BorderStyle.Dashed })

        // Right side - Details
        Column() {
          Row() {
            Text(group.coupon.name)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(group.unusedCount === 0 ? '#BDBDBD' : '#333333')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            
            // Count badge - 只显示可用的数量
            if (group.unusedCount > 1) {
              Text(`x${group.unusedCount}`)
                .fontSize(11)
                .fontColor(Color.White)
                .fontWeight(FontWeight.Bold)
                .backgroundColor('#FFB347') // Pastel Orange
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(12)
                .margin({ left: 8 })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text(`${this.formatDate(group.coupon.expiryDate)} 到期`)
            .fontSize(12)
            .fontColor(this.isExpired(group.coupon.expiryDate) ? '#E57373' : '#9E9E9E')
            .margin({ top: 8 })

          Row() {
             Text(group.coupon.productCategory)
              .fontSize(10)
              .fontColor('#FF8BA7')
              .backgroundColor('#FFF0F5')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(4)
              .margin({ top: 6 })
          }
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
              .fontColor('#BDBDBD')
              .fontWeight(FontWeight.Medium)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor('#F0F0F0')
          } else {
            Column() {
              Button('去使用')
                .fontSize(12)
                .fontColor(Color.White)
                .fontWeight(FontWeight.Bold)
                .backgroundEffect({ radius: 0 }) // Reset
                .linearGradient({
                  angle: 135,
                  colors: [['#FF9A9E', 0], ['#FECFEF', 1]] // Gradient pink
                })
                .height(30)
                .padding({ left: 12, right: 12 })
                .onClick(() => {
                  // 设置切换到首页 Tab
                  AppStorage.setOrCreate<number>('switchToTab', 0);
                  router.back();
                  promptAction.showToast({ message: '去购物使用优惠券吧！' });
                })
                .shadow({ radius: 4, color: 'rgba(255, 107, 157, 0.4)', offsetY: 2 })
              
              if (group.unusedCount > 1) {
                Text(`剩 ${group.unusedCount} 张`)
                  .fontSize(10)
                  .fontColor('#FF6B9D')
                  .margin({ top: 6 })
              }
            }
          }
        }
        .width(80)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .padding({ right: 8 })
      }
      .width('100%')
      .height(110)
      .backgroundColor(Color.White)
      .borderRadius(20)
      .shadow({ radius: 10, color: 'rgba(255, 229, 241, 0.5)', offsetY: 4 }) // Soft pink shadow
    }
    .width('100%')
    .height(group.count >= 3 ? 122 : (group.count >= 2 ? 116 : 110))
    .margin({ bottom: 16 })
  }

  @Builder
  PageContent() {
    Column() {
      // Header Content (Title + Back)
      Row() {
        Button({ type: ButtonType.Circle, stateEffect: true }) {
          Text('<')
            .fontSize(24)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)
            .textAlign(TextAlign.Center)
        }
        .width(40)
        .height(40)
        .backgroundColor('rgba(255,255,255,0.5)')
        .onClick(() => {
          router.back();
        })
        .margin({ left: 16 })
        
        Text('我的优惠券')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .margin({ left: 12 })
        
        if (this.totalCount > 0) {
          Text(`${this.totalCount}`)
            .fontSize(12)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .backgroundColor('#FFB347')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(10)
            .margin({ left: 6, top: 4 })
        }
        
        Blank()
      }
      .width('100%')
      .height(56)
      .alignItems(VerticalAlign.Center)

      // Content List
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#FF6B9D')
          Text('正在获取优惠...')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.groupedCoupons.length === 0) {
        // Empty State
        Column() {
          // Placeholder for cute empty image
          Image($r('app.media.ic_coupon')) // Reusing existing reference
            .width(100)
            .height(100)
            .opacity(0.3)
            .fillColor('#FF6B9D') // Tint it pink if possible, or just opacity
          
          Text('还没有优惠券哦')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .margin({ top: 20 })
          
          Text('快去商城逛逛，发现 hidden gems!')
            .fontSize(14)
            .fontColor('#999999')
            .margin({ top: 8 })
          
          Button('去 逛 逛')
            .fontSize(16)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .width(140)
            .height(44)
            .linearGradient({
              angle: 90,
              colors: [['#FF9A9E', 0], ['#FECFEF', 1]]
            })
            .margin({ top: 32 })
            .shadow({ radius: 8, color: 'rgba(255, 154, 158, 0.4)', offsetY: 4 })
            .onClick(() => {
              // 和有优惠券时的"去使用"跳转一样
              AppStorage.setOrCreate<number>('switchToTab', 0);
              router.back();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        // Coupon List
        List() {
          ForEach(this.groupedCoupons, (group: GroupedCoupon, index: number) => {
            ListItem() {
              this.StackedCouponCard(group, index)
            }
          }, (group: GroupedCoupon) => `${group.coupon.id}_${group.count}_${group.unusedCount}`)
          
          // Bottom padding
          ListItem() {
             Row().height(20)
          }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 8 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Column() {
      PastelHeader({
        content: () => {
          this.PageContent()
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}
