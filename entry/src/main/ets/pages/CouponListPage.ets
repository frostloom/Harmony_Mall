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
  @StorageProp('careMode') careMode: boolean = false;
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
    
    // Group coupons by name + amount + minSpend + productCategory + expired status
    // 按过期状态分开分组，保证过期的和未过期的不混在一起
    const groups = new Map<string, GroupedCoupon>();
    
    for (const coupon of allCoupons) {
      const isExpiredCoupon = this.isExpired(coupon.expiryDate);
      // 加入过期状态作为分组key的一部分
      const key = `${coupon.name}-${coupon.amount}-${coupon.minSpend}-${coupon.productCategory}-${isExpiredCoupon}`;
      
      if (groups.has(key)) {
        const group = groups.get(key)!;
        group.count++;
        if (!coupon.isUsed && !isExpiredCoupon) {
          group.unusedCount++;
        }
      } else {
        groups.set(key, {
          coupon: coupon,
          count: 1,
          unusedCount: (!coupon.isUsed && !isExpiredCoupon) ? 1 : 0
        });
      }
    }
    
    // 排序：可用的在前，已用完的次之，过期的最后
    const sortedGroups = Array.from(groups.values()).sort((a, b) => {
      const aExpired = this.isExpired(a.coupon.expiryDate);
      const bExpired = this.isExpired(b.coupon.expiryDate);
      
      // 过期的排最后
      if (aExpired && !bExpired) return 1;
      if (!aExpired && bExpired) return -1;
      
      // 同为过期或不过期时，可用的排前面
      if (a.unusedCount > 0 && b.unusedCount === 0) return -1;
      if (a.unusedCount === 0 && b.unusedCount > 0) return 1;
      
      return 0;
    });
    
    this.groupedCoupons = sortedGroups;
    this.isLoading = false;
  }

  formatDate(isoString: string): string {
    const date = new Date(isoString);
    return `${date.getFullYear()}.${(date.getMonth() + 1).toString().padStart(2, '0')}.${date.getDate().toString().padStart(2, '0')}`;
  }

  isExpired(expiryDate: string): boolean {
    return new Date(expiryDate) < new Date();
  }

  // 获取优惠券颜色：可用粉色，已使用灰色，已过期红灰色
  getCouponColor(group: GroupedCoupon): string {
    if (this.isExpired(group.coupon.expiryDate)) {
      return '#BDBDBD'; // 已过期 - 灰色
    } else if (group.unusedCount === 0) {
      return '#BDBDBD'; // 已使用 - 灰色
    }
    return T.accent; // 可用 - 粉色
  }

  // 获取左侧背景颜色
  getLeftBgColor(group: GroupedCoupon): string {
    if (this.isExpired(group.coupon.expiryDate)) {
      return T.photo; // 已过期
    } else if (group.unusedCount === 0) {
      return T.photo; // 已使用
    }
    return T.header; // 可用 - 淡粉色
  }

  @Builder
  StackedCouponCard(group: GroupedCoupon, index: number) {
    Stack() {
      // Background cards for stacked effect (show max 2 behind)
      if (group.count >= 3) {
        Row()
          .width('94%')
          .height(110)
          .backgroundColor(this.isExpired(group.coupon.expiryDate) ? 'rgba(200, 200, 200, 0.4)' : 'rgba(255, 229, 241, 0.6)')
          .borderRadius(20)
          .position({ x: '3%', y: 12 })
      }
      if (group.count >= 2) {
        Row()
          .width('97%')
          .height(110)
          .backgroundColor(this.isExpired(group.coupon.expiryDate) ? 'rgba(220, 220, 220, 0.6)' : 'rgba(255, 246, 230, 0.8)')
          .borderRadius(20)
          .position({ x: '1.5%', y: 6 })
      }
      
      // Main coupon card
      Row() {
        // Left side - Amount
        Column() {
          Row() {
            Text('¥')
              .fontSize(T.font(18, this.careMode))
              .fontColor(this.getCouponColor(group))
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: 4 })
            Text(`${group.coupon.amount}`)
              .fontSize(T.font(40, this.careMode))
              .fontColor(this.getCouponColor(group))
              .fontWeight(FontWeight.Bold)
          }
          .alignItems(VerticalAlign.Bottom)
          
          Text(`满${group.coupon.minSpend}可用`)
            .fontSize(T.font(12, this.careMode))
            .fontColor(this.getCouponColor(group))
            .opacity(0.8)
            .margin({ top: 2 })
        }
        .width(110)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(this.getLeftBgColor(group))
        .borderRadius({ topLeft: 20, bottomLeft: 20 })
        .border({ width: { right: 1 }, color: T.border, style: BorderStyle.Dashed })

        // Right side - Details
        Column() {
          Row() {
            Text(group.coupon.name)
              .fontSize(T.font(17, this.careMode))
              .fontWeight(FontWeight.Bold)
              .fontColor(this.isExpired(group.coupon.expiryDate) || group.unusedCount === 0 ? '#BDBDBD' : T.text)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            
            // Count badge - 只显示可用的数量
            if (group.unusedCount > 1) {
              Text(`x${group.unusedCount}`)
                .fontSize(T.font(11, this.careMode))
                .fontColor(Color.White)
                .fontWeight(FontWeight.Bold)
                .backgroundColor(T.accent) // Pastel Orange
                .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                .borderRadius(12)
                .margin({ left: 8 })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text(`${this.formatDate(group.coupon.expiryDate)} 到期`)
            .fontSize(T.font(12, this.careMode))
            .fontColor(this.isExpired(group.coupon.expiryDate) ? '#E57373' : '#9E9E9E')
            .margin({ top: 8 })

          Row() {
             Text(group.coupon.productCategory)
              .fontSize(T.font(10, this.careMode))
              .fontColor(T.accent)
              .backgroundColor(T.header)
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
          if (this.isExpired(group.coupon.expiryDate)) {
            // 已过期状态
            Text('已过期')
              .fontSize(T.font(12, this.careMode))
              .fontColor('#E57373')
              .fontWeight(FontWeight.Medium)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor('#FFEBEE')
          } else if (group.unusedCount === 0) {
            // 全部已使用
            Text('已使用')
              .fontSize(T.font(12, this.careMode))
              .fontColor('#BDBDBD')
              .fontWeight(FontWeight.Medium)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor(T.border)
          } else {
            Column() {
              Button('去使用')
                .fontSize(T.font(12, this.careMode))
                .fontColor(Color.White)
                .fontWeight(FontWeight.Bold)
                .backgroundEffect({ radius: 0 }) // Reset
                .linearGradient({
                  angle: 135,
                  colors: [[T.accent, 0], [T.accent, 1]] // Gradient pink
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
                  .fontSize(T.font(10, this.careMode))
                  .fontColor(T.accent)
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
            .fontSize(T.font(24, this.careMode))
            .fontColor(T.text)
            .fontWeight(FontWeight.Bold)
            .textAlign(TextAlign.Center)
        }
        .width(40)
        .height(this.careMode ? 48 : 40)
        .backgroundColor('rgba(255,255,255,0.5)')
        .onClick(() => {
          router.back();
        })
        .margin({ left: 16 })
        
        Text('我的优惠券')
          .fontSize(T.font(20, this.careMode))
          .fontWeight(FontWeight.Bold)
          .fontColor(T.text)
          .margin({ left: 12 })
        
        if (this.totalCount > 0) {
          Text(`${this.totalCount}`)
            .fontSize(T.font(12, this.careMode))
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .backgroundColor(T.accent)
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
            .height(this.careMode ? 48 : 40)
            .color(T.accent)
          Text('正在获取优惠...')
            .fontSize(T.font(14, this.careMode))
            .fontColor(T.muted)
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
            .fillColor(T.accent) // Tint it pink if possible, or just opacity
          
          Text('还没有优惠券哦')
            .fontSize(T.font(18, this.careMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(T.text)
            .margin({ top: 20 })
          
          Text('快去商城逛逛，发现 hidden gems!')
            .fontSize(T.font(14, this.careMode))
            .fontColor(T.muted)
            .margin({ top: 8 })
          
          Button('去 逛 逛')
            .fontSize(T.font(16, this.careMode))
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .width(140)
            .height(this.careMode ? 52 : 44)
            .linearGradient({
              angle: 90,
              colors: [[T.accent, 0], [T.accent, 1]]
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
