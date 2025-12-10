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

  onClickAction: () => void = () => {};

  aboutToAppear() {
    this.startBreathingAnimation();
  }

  // --- Animations ---

  /**
   * Continuous breathing animation (Sine-like via EaseInOut)
   */
  startBreathingAnimation() {
    if (this.isPressed) return; 
    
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

  build() {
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
        this.triggerHaptic();
        this.onClickAction();
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.isPressed = true;
        this.stopBreathingAnimation();
      } else if (event.type === TouchType.Up) {
        this.isPressed = false;
        this.startBreathingAnimation();
      }
    })
  }
}
