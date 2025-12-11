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

import vibrator from '@ohos.vibrator';

@Component
export default struct AIFloatingButton {
  @State isPressed: boolean = false;
  @State scaleRatio: number = 1.0;
  @State shadowRadius: number = 10;
  
  // Panel State
  @State isExpanded: boolean = false;
  
  // Props
  @Prop showSummarize: boolean;

  // Callbacks
  onChatAction: () => void = () => {};
  onSummarizeAction: () => void = () => {};

  aboutToAppear() {
    this.startBreathingAnimation();
  }

  // --- Animations ---

  /**
   * Continuous breathing animation (Sine-like via EaseInOut)
   */
  startBreathingAnimation() {
    if (this.isPressed || this.isExpanded) return; 
    
    animateTo({
      duration: 1500, // 3s cycle
      curve: Curve.EaseInOut,
      iterations: -1, 
      playMode: PlayMode.Alternate
    }, () => {
      this.scaleRatio = 1.08; 
      this.shadowRadius = 15;
    })
  }

  stopBreathingAnimation() {
    animateTo({ duration: 100, curve: Curve.EaseOut }, () => {
      this.scaleRatio = 1.0;
      this.shadowRadius = 10;
    });
  }

  triggerHaptic() {
    try {
      vibrator.startVibration({
        type: 'time',
        duration: 20, 
      }, {
        id: 0,
        usage: 'touch'
      });
    } catch (e) {
      console.error('Vibration failed', e);
    }
  }

  togglePanel() {
    this.triggerHaptic();
    animateTo({ duration: 300, curve: Curve.FastOutSlowIn }, () => {
      this.isExpanded = !this.isExpanded;
    });
    
    if (this.isExpanded) {
      this.stopBreathingAnimation();
    } else {
      this.startBreathingAnimation();
    }
  }

  @Builder
  MenuButton(icon: Resource, text: string, onClick: () => void) {
    Row() {
      // Text Label (White Bubble)
      Text(text)
        .fontSize(14)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 4, color: '#10000000', offsetY: 1 })
        .margin({ right: 12 })

      // Icon Bubble
      Row() {
        Image(icon)
           .width(24)
           .height(24)
           .objectFit(ImageFit.Contain)
      }
      .width(40)
      .height(40)
      .borderRadius(20)
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#10000000', offsetY: 2 })
      .justifyContent(FlexAlign.Center)
    }
    .height(48)
    .margin({ bottom: 12 })
    .justifyContent(FlexAlign.End) // Align to right (assuming button is on right)
    .onClick(() => {
       this.triggerHaptic();
       this.togglePanel(); // Close panel
       onClick();
    })
    .transition({ type: TransitionType.All, opacity: 0, translate: { y: 20 } })
  }

  build() {
    Column() {
      // Expanded Menu (Conditional)
      if (this.isExpanded) {
        Column() {
           // Summarize Button (Optional)
           if (this.showSummarize) {
             this.MenuButton($r('app.media.ic_corgi'), '总结评论', this.onSummarizeAction)
           }
           
           // Chat Button (Always)
           this.MenuButton($r('app.media.ic_corgi'), '聊天: 选购小助手', this.onChatAction)
        }
        .alignItems(HorizontalAlign.End) // Align menu items to right
        .padding({ right: 6 }) // Align with center of main button
      }

      // Main Floating Button
      Stack({ alignContent: Alignment.Center }) {
        Circle({ width: 56, height: 56 })
          .fill(Color.White)
          .shadow({ radius: this.shadowRadius, color: '#40000000', offsetX: 2, offsetY: 2 })
        
        Image($r('app.media.ic_ai_assistant'))
          .width(56)
          .height(56)
          .objectFit(ImageFit.Contain)
      }
      .width(56)
      .height(56)
      .scale({ 
        x: this.isPressed ? 0.95 : this.scaleRatio, 
        y: this.isPressed ? 0.95 : this.scaleRatio 
      })
      .onClick(() => {
          this.togglePanel();
      })
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down) {
          this.isPressed = true;
          if (!this.isExpanded) this.stopBreathingAnimation();
        } else if (event.type === TouchType.Up) {
          this.isPressed = false;
          if (!this.isExpanded) this.startBreathingAnimation();
        }
      })
    }
    .alignItems(HorizontalAlign.End) // Overall Column aligned Right
    // .width(150) // Need width for text? No, let content size it.
    // Ensure it doesn't clip events
    .hitTestBehavior(HitTestMode.Default) 
  }
}
