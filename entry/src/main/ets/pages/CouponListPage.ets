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
import { getAllCoupons } from '../common/utils/CouponManager';
import { CouponGroup, CouponState, groupCoupons, couponCategoryLabel, couponExpiryLabel } from '../viewmodel/CouponPresentation';
import { categoryNames } from '../viewmodel/CategoryItem';

@Component
export struct CouponListView {
  @StorageProp('careMode') careMode: boolean = false;
  @Prop embedded: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State groups: CouponGroup[] = [];
  @State loading: boolean = true;
  @State opening: boolean = false;
  @State filter: string = 'available';
  @State error: string = '';
  private request: number = 0;

  aboutToAppear(): void { this.load(); }
  onPageShow(): void { this.load(); }
  aboutToDisappear(): void { this.request += 1; }

  private async load(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const coupons = await getAllCoupons();
      if (request === this.request) this.groups = groupCoupons(coupons);
    } catch (_) { if (request === this.request) this.error = '优惠券暂未加载，请重试'; }
    finally { if (request === this.request) this.loading = false; }
  }

  private matches(group: CouponGroup, filter: string): boolean {
    return filter === 'unavailable' ? ['expired', 'invalid'].includes(group.state) : group.state === filter;
  }
  private visible(): CouponGroup[] { return this.groups.filter(group => this.matches(group, this.filter)); }
  private count(filter: string): number {
    return this.groups.filter(group => this.matches(group, filter)).reduce((sum, group) => sum + group.count, 0);
  }
  private statusLabel(state: CouponState): string {
    return state === 'available' ? '未使用' : (state === 'used' ? '已使用' : (state === 'expired' ? '已过期' : '信息异常'));
  }
  private async browse(category: string = ''): Promise<void> {
    if (this.opening) return;
    this.opening = true;
    try {
      const label = couponCategoryLabel(category);
      const index = Math.max(0, categoryNames.indexOf(label));
      await router.pushUrl({ url: 'pages/SearchResultPage', params: { keyword: '', categoryIndex: index } });
    } catch (_) { this.getUIContext().getPromptAction().showToast({ message: '商品页暂未打开，请重试' }); }
    finally { this.opening = false; }
  }

  @Builder
  private filterButton(label: string, value: string) {
    Button(label + ' ' + this.count(value), { type: ButtonType.Normal }).layoutWeight(1)
      .height(this.careMode ? 52 : 44).fontSize(this.careMode ? 18 : 14).padding({ left: 4, right: 4 })
      .fontColor(this.filter === value ? T.accent : T.muted)
      .backgroundColor(this.filter === value ? T.accentSoft : T.white).borderRadius(12)
      .accessibilityText(label + (this.filter === value ? '，已选中' : '')).onClick(() => this.filter = value)
  }

  @Builder
  private amount(group: CouponGroup) {
    Row({ space: 3 }) {
      Text('¥').fontSize(this.careMode ? 22 : 18)
      Text(group.coupon.amount.toString()).fontSize(this.careMode ? 40 : 34).fontWeight(FontWeight.Bold)
    }.constraintSize({ minHeight: 48 }).alignItems(VerticalAlign.Center)
      .foregroundColor(group.state === 'available' ? T.accent : T.muted)
  }

  @Builder
  private card(group: CouponGroup) {
    Column({ space: 12 }) {
      if (this.careMode) {
        Row() { this.amount(group); Blank(); Text(this.statusLabel(group.state)).fontSize(17).fontColor(T.muted) }.width('100%')
        Text(group.coupon.name).fontSize(22).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%').maxLines(2)
      } else {
        Row({ space: 16 }) {
          this.amount(group)
          Column({ space: 6 }) {
            Text(group.coupon.name).fontSize(17).fontWeight(FontWeight.Bold).fontColor(T.text).maxLines(2).width('100%')
            Text(this.statusLabel(group.state)).fontSize(12).fontColor(T.muted)
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
      }
      Text('满' + group.coupon.minSpend + '元可用 · ' + couponCategoryLabel(group.coupon.productCategory))
        .fontSize(this.careMode ? 18 : 13).fontColor(T.text).width('100%')
      Text(couponExpiryLabel(group.coupon.expiryDate)).fontSize(this.careMode ? 17 : 12).fontColor(T.muted).width('100%')
      Row({ space: 10 }) {
        Text(group.count > 1 ? '同条件共 ' + group.count + ' 张' : '单笔订单限用一张')
          .fontSize(this.careMode ? 17 : 12).fontColor(T.muted).layoutWeight(1)
        if (group.state === 'available') {
          Button('去挑好物').height(this.careMode ? 48 : 44).padding({ left: 12, right: 12 })
            .fontSize(this.careMode ? 18 : 14).fontColor(T.white).backgroundColor(T.accent)
            .enabled(!this.opening).onClick(() => this.browse(group.coupon.productCategory))
        }
      }.width('100%')
    }.width('100%').padding(16).backgroundColor(T.white).borderRadius(18)
      .border({ width: 0.5, color: group.state === 'available' ? '#F0D5C1' : T.border })
  }

  build() {
    Column() {
      if (!this.embedded) {
        Row({ space: 8 }) {
          Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
            .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
          Text('我的优惠券').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
        }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
          .backgroundColor(T.header)
      }
      Row({ space: 8 }) {
        this.filterButton('可使用', 'available')
        this.filterButton('已使用', 'used')
        this.filterButton('已失效', 'unavailable')
      }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 8 })
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载优惠券…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.error) {
        Column({ space: 16 }) {
          Text(this.error).fontColor(T.muted).fontSize(17)
          Button('重试').onClick(() => this.load())
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (!this.visible().length) {
        Column({ space: 14 }) {
          Image($r('app.media.orange_ic_coupon')).width(72).height(72).objectFit(ImageFit.Contain).opacity(0.65)
          Text(this.filter === 'available' ? '暂无可用优惠券' : (this.filter === 'used' ? '暂无已使用优惠券' : '暂无失效优惠券'))
            .fontSize(this.careMode ? 23 : 18).fontColor(T.text)
          if (this.filter === 'available') {
            Button('去逛逛').height(48).padding({ left: 28, right: 28 }).fontSize(this.careMode ? 20 : 16)
              .fontColor(T.white).backgroundColor(T.accent).enabled(!this.opening).onClick(() => this.browse())
          }
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        List({ space: 12 }) {
          ForEach(this.visible(), (group: CouponGroup) => { ListItem() { this.card(group) } }, (group: CouponGroup) => group.key)
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 8, bottom: 16 }).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
      .padding({ bottom: this.embedded ? 0 : this.getUIContext().px2vp(this.bottomInset) })
  }
}

@Entry
@Component
struct CouponListPage {
  build() { Column() { CouponListView() }.width('100%').height('100%') }
}
