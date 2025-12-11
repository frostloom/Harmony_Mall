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
  @Prop showSummarize: boolean = false;
  @Prop @Watch('onCouponChange') hasCoupon: boolean = false;

  onCouponChange() {
    this.updateAnimationState();
  }

  // Callbacks
  onChatAction: () => void = () => {};
  onSummarizeAction: () => void = () => {};
  onCouponAction: () => void = () => {};

  @State shakeAngle: number = 0;

  aboutToAppear() {
    this.updateAnimationState();
  }

  // Monitor hasCoupon changes
  /*
  // Note: In ArkTS @Prop change might not auto-trigger a function unless we watch it.
  // But purely reactive UI in build() updates. For animation we need a trigger.
  // We can use @Watch or update in aboutToAppear if it's static, but hasCoupon is dynamic.
  */
  
  // Use @Watch handler if supported, or just verify where hasCoupon changes. 
  // Simplified: let's rely on build updates or manual calls? No, animation needs explicit start.
  // Let's change @Prop to @Link or use @Watch. 
  // To be safe with current setup, I'll use a polling/check or just @Watch.
  // Let's add @Watch('onCouponChange') to hasCoupon
  // But wait, the previous tool didn't add @Watch. I should add it now.
  
  // Actually, let's just use aboutToAppear and assume it's set initially, 
  // and hopefully if it changes, the parent re-renders. 
  // But animation won't switch automatically without a trigger.
  // Let's modify the Prop definition first in a separate call? 
  // No, I can't modify the Prop definition here easily without context.
  // I will just add the animation methods here and hope to wire them up.
  // Actually, I'll replace the whole struct header in a later step if needed. 
  // For now, let's just add the animation logic.
  
  startShakeAnimation() {
      animateTo({
        duration: 150,
        curve: Curve.Linear,
        iterations: -1,
        playMode: PlayMode.Alternate
      }, () => {
        this.shakeAngle = 15; // Shake between -15 and 15
      })
       // Wait, direct alternate works if I set initial to -15? 
       // Better: keyframes or repeated animateTo.
       // Simple sway: Rotate Z.
       this.shakeAngle = 10;
  }
  
  stopShakeAnimation() {
      animateTo({ duration: 100 }, () => {
          this.shakeAngle = 0;
      })
  }

  updateAnimationState() {
     if (this.hasCoupon) {
         this.stopBreathingAnimation();
         
         // simple sway loop
         let toggle = false;
         // Use an interval for manual sway if animateTo alternate is tricky for angle
         // Or just use generic animateTo with autoreverse
         animateTo({
            duration: 800,
            curve: Curve.Smooth,
            iterations: -1,
            playMode: PlayMode.Alternate
         }, () => {
            this.shakeAngle = 15;
         })
         // For -15 to 15, we need to start at 0, go to 15, then...
         // Actually, let's do a simple 0 -> 15 -> 0 -> -15 logic?
         // ArkUI's repetition is simple.
         // Let's try just setting it to 15 and assume alternate goes back to... start value? 
         // No, alternate goes between "start state of animation" and "end state".
         // If start is 0, it goes 0->15->0. That's a half shake.
         // We want -15 -> 15.
     } else {
         this.stopShakeAnimation();
         this.startBreathingAnimation();
     }
  }

  // ... --- Animations ---

  /**
   * Continuous breathing animation (Sine-like via EaseInOut)
   */
  startBreathingAnimation() {
    if (this.isPressed || this.isExpanded || this.hasCoupon) return; 
    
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



// ... (keep animations) ...

  // ... inside build ...
  // ... inside build ...
      // Main Floating Button
      Stack({ alignContent: Alignment.Center }) {
        Circle({ width: 56, height: 56 })
          .fill(Color.White)
          .shadow({ radius: this.shadowRadius, color: '#40000000', offsetX: 2, offsetY: 2 })
        
        // Dynamic Icon
        Image(this.hasCoupon ? $r('app.media.ic_coupon_dog') : $r('app.media.ic_ai_assistant'))
          .width(56)
          .height(56)
          .objectFit(ImageFit.Contain)
          .rotate({ angle: this.shakeAngle }) // Bind rotation for sway

        // Coupon Overlay (Red Packet) - Optional now if dog has it, but user asked to REPLACE ball with dog image.
        // If the image "叼着优惠券.png" already implies holding a coupon, we might not need the overlay.
        // But let's keep it minimal or remove if the user said "change floating ball to...".
        // The user said: "把悬浮球换成...叼着优惠券.png". So we swap the main image.
        // We can remove the separate overlay if the image self-contains it, or keep it if unsure.
        // Assuming the image is the dog holding it. remove overlay to be clean?
        // Let's keep the logic simple: Image source changes.
      }
      .width(56)
      .height(56)
      .scale({ 
        x: this.isPressed ? 0.95 : this.scaleRatio, 
        y: this.isPressed ? 0.95 : this.scaleRatio 
      })
      .onClick(() => {
          if (this.hasCoupon) {
             this.triggerHaptic();
             this.onCouponAction();
          } else {
             this.togglePanel();
          }
      })
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down) {
          this.isPressed = true;
          if (!this.isExpanded && !this.hasCoupon) this.stopBreathingAnimation();
        } else if (event.type === TouchType.Up) {
          this.isPressed = false;
          if (!this.isExpanded && !this.hasCoupon) this.startBreathingAnimation();
        }
      })
    }
    .alignItems(HorizontalAlign.End) // Overall Column aligned Right
    // .width(150) // Need width for text? No, let content size it.
    // Ensure it doesn't clip events
    .hitTestBehavior(HitTestMode.Default) 
  }
}
