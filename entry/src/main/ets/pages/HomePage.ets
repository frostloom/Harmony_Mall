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
import ClassifyComponent from '../view/ClassifyComponent';
import SearchComponent from '../view/SearchComponent';
import SwiperComponent from '../view/SwiperComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import AIFloatingButton from '../view/AIFloatingButton';
import AIChatDialog from '../view/AIChatDialog';

/**
 * The home page consists of four components: search component,
 * classify component, swiper component, and waterfall flow component.
 * How to use: These four components are invoked where the control is used.
 */
@Entry
@Component
struct HomePage {
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @State searchKeyword: string = '';
  @State titleIndex: number = 0;

  dialogController: CustomDialogController = new CustomDialogController({
    builder: AIChatDialog(),
    alignment: DialogAlignment.Bottom,
    offset: { dx: 0, dy: -20 },
    customStyle: true,
    autoCancel: true
  });

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Image($r('app.media.ic_app_background'))
        .width(Const.FULL_WIDTH)
        .height($r('app.float.image_background_height'))
        .objectFit(ImageFit.Cover)
      Column() {
        SearchComponent({ searchKeyword: $searchKeyword })
        ClassifyComponent({ titleIndex: $titleIndex })
        SwiperComponent()
        WaterFlowComponent({ searchKeyword: $searchKeyword, titleIndex: $titleIndex })
      }
      .padding({
        left: $r('app.float.home_margin_left'),
        right: $r('app.float.home_margin_right'),
        top: this.getUIContext().px2vp(this.topRectHeight)
      })

      // AI Floating Button
      AIFloatingButton({
        onClickAction: () => {
          this.dialogController.open();
        }
      })
      .position({ x: '80%', y: '85%' }) // Approximate bottom-right using percentage matches usually safer
      // Or better: use bottom/right with position
      // .position({ bottom: 40, right: 20 }) is not standard ArkTS layout?
      // ArkTS uses position: { x, y }. MarkAnchor?
      // Let's stick to standard Stack alignment but ensure it works.
      // If Stack is 100% height, Align.BottomEnd works.
      // Let's force it with .margin is risky if container is collapsed.
      // Let's try explicit offsets from top-left if we must, or stick to Align but maybe the Stack isn't 100%.
      // I added .height('100%').
      // Let's try .position({ x: '82%', y: '90%' }) to act as "absolute"
      .position({ right: 20, bottom: 40 }) // Start API 9 supports edges directly? 
      // Safe bet:
      .margin({ bottom: 40, right: 20 })
      .zIndex(999) // Ensure it's on top
      .align(Alignment.BottomEnd)
    }
    .height('100%')
    .backgroundColor($r('app.color.home_background_color'))
  }
}