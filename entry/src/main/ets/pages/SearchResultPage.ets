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
import SearchComponent from '../view/SearchComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import FilterDialog from '../view/FilterDialog';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';

@Entry
@Component
struct SearchResultPage {
  @State searchKeyword: string = '';
  @State selectedCategoryIndex: number = 0; // Filter by category
  @State sortOrder: string = ''; // 'asc' | 'desc' | ''
  @State showPricePopup: boolean = false;
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  
  // Scroller for WaterFlow - allows scroll-to-top functionality
  private waterFlowScroller: Scroller = new Scroller();

  // Dialog Controller for Filter Popup
  filterDialogController: CustomDialogController = new CustomDialogController({
    builder: FilterDialog({ selectedIndex: $selectedCategoryIndex }),
    alignment: DialogAlignment.Bottom,
    customStyle: true,
    autoCancel: true,
    offset: { dx: 0, dy: 0 }
  });

  // Dialog Controller for AI Chat
  aiDialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(),
    alignment: DialogAlignment.Center,
    customStyle: true,
    autoCancel: true
  });

  aboutToAppear() {
    const params = router.getParams() as Record<string, string | number>;
    if (params && params.keyword) {
      this.searchKeyword = params.keyword as string;
    }
    if (params && params.categoryIndex !== undefined) {
      this.selectedCategoryIndex = params.categoryIndex as number;
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
         // Search Header
         Column() {
            SearchComponent({ 
              searchKeyword: $searchKeyword,
              isResultPage: true,
              showBackButton: true
            })
         }
         .width('100%')
         .padding({top: this.getUIContext().px2vp(this.topRectHeight)})
         .backgroundColor(Color.White)
         
         // Filter Bar
         this.FilterBar()

         // Product List
         WaterFlowComponent({
           searchKeyword: $searchKeyword,
           titleIndex: $selectedCategoryIndex,
           scroller: this.waterFlowScroller,
           sortOrder: this.sortOrder // Pass sort order
         }).layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(T.background)

      // AI Floating Button
      AIFloatingButton({
        showSummarize: false,
        onChatAction: () => {
          this.aiDialogController.open();
        },
        onBackToTopAction: () => {
          this.waterFlowScroller.scrollTo({
            xOffset: 0,
            yOffset: 0,
            animation: { duration: 500, curve: Curve.FastOutSlowIn }
          });
        }
      })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  FilterBar() {
    Row() {
      // Sort Tabs
      this.SortTab('综合', this.sortOrder === '', () => {
         this.sortOrder = '';
      })
      this.SortTab('新品', this.sortOrder === 'new', () => { this.sortOrder = 'new'; })
      
      // Price Tab with special logic
      Row() {
        Text('价格')
          .fontSize(14)
          .fontWeight(this.sortOrder === 'asc' || this.sortOrder === 'desc' ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.sortOrder === 'asc' || this.sortOrder === 'desc' ? T.accent : T.text)
          .margin({ right: 4 })
        
        // Optional: indicate sort direction icon if desired, but user didn't explicitly ask for icon changes
        // Just the ability to select options.
      }
      .margin({ right: 24 })
      .onClick(() => {
        this.showPricePopup = !this.showPricePopup;
      })
      .bindPopup(this.showPricePopup, {
        builder: this.PriceSortPopup,
        placement: Placement.Bottom,
        popupColor: Color.White,
        enableArrow: false,
        onStateChange: (e) => {
          if (!e.isVisible) {
            this.showPricePopup = false;
          }
        }
      })
      
      Blank()
      
      // Filter Trigger
      Row() {
        Text('筛选')
          .fontSize(14)
          .fontColor(this.selectedCategoryIndex > 0 ? T.accent : T.text)
        
        Image($r('app.media.ic_public_filter'))
          .width(16)
          .height(16)
          .margin({ left: 4 })
          .fillColor(this.selectedCategoryIndex > 0 ? T.accent : T.text)
      }
      .onClick(() => {
        this.filterDialogController.open();
      })
    }
    .width('100%')
    .height(48)
    .backgroundColor(Color.White)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  PriceSortPopup() {
    Column() {
      // Option: Low to High
      Text('价格从低到高')
        .fontSize(14)
        .fontColor(this.sortOrder === 'asc' ? T.accent : T.text)
        .width('100%')
        .padding({ top: 12, bottom: 12, left: 16, right: 16 })
        .onClick(() => {
          this.sortOrder = 'asc';
          this.showPricePopup = false;
        })

      Divider().color(T.background)

      // Option: High to Low
      Text('价格从高到低')
        .fontSize(14)
        .fontColor(this.sortOrder === 'desc' ? T.accent : T.text)
        .width('100%')
        .padding({ top: 12, bottom: 12, left: 16, right: 16 })
        .onClick(() => {
          this.sortOrder = 'desc';
          this.showPricePopup = false;
        })
    }
    .width(140)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .shadow({ radius: 4, color: '#1A000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  SortTab(text: string, isSelected: boolean, onClick: () => void) {
    Text(text)
      .fontSize(14)
      .fontWeight(isSelected ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(isSelected ? T.accent : T.text)
      .margin({ right: 24 })
      .onClick(onClick)
  }
}
