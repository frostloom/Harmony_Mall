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
import display from '@ohos.display';
import { preferences } from '@kit.ArkData';

@Component
export default struct AIFloatingButton {
  @Prop reservedBottom: number = 72;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  private active: boolean = false;
  @State isPressed: boolean = false;
  @State scaleRatio: number = 1.0;
  @State shadowRadius: number = 10;
  
  // Panel State
  @State isExpanded: boolean = false;
  
  // Floating & Drag State
  @State positionX: number = 300;
  @State positionY: number = 600;
  @State isDragging: boolean = false;
  @State idleOpacity: number = 1.0;
  @State isDocked: boolean = false;  // Track if button is docked at edge
  private screenWidth: number = 360;
  private screenHeight: number = 780;
  private buttonSize: number = 56;
  private startX: number = 0;
  private startY: number = 0;
  
  // Track which side the button is on
  @State isOnLeftSide: boolean = false;
  
  // 当前用户名，用于位置存储绑定
  @StorageLink('currentUsername') currentUsername: string = '';
  
  // Get the appropriate icon based on current state
  getButtonIcon(): Resource {
    if (this.hasCoupon) {
      return $r('app.media.ic_coupon_dog');
    }
    if (this.isDocked && !this.isDragging && !this.isExpanded) {
      if (this.isOnLeftSide) {
        return $r('app.media.ic_dog_dock_left');
      } else {
        return $r('app.media.ic_dog_dock_right');
      }
    }
    return $r('app.media.haowu_brand_mark');
  }
  
  // Props
  @Prop showSummarize: boolean = false;
  @Prop @Watch('onCouponChange') hasCoupon: boolean = false;

  onCouponChange() {
    this.updateAnimationState();
    if (this.hasCoupon) {
        this.idleOpacity = 1.0; 
    } else {
        this.idleOpacity = 0.6;
    }
  }

  // Callbacks
  onChatAction: () => void = () => {};
  onSummarizeAction: () => void = () => {};
  onCouponAction: () => void = () => {};
  onBackToTopAction: () => void = () => {};

  @State shakeAngle: number = 0;

  aboutToAppear() {
    this.active = true;
    this.updateAnimationState();
    
    try {
       const d = display.getDefaultDisplaySync();
       if (d && d.width > 0 && d.height > 0) {
         this.screenWidth = this.getUIContext().px2vp(d.width);
         this.screenHeight = this.getUIContext().px2vp(d.height);
         // 默认停靠在右边缘，隐藏一半
         this.positionX = this.screenWidth - this.buttonSize / 2; 
         this.positionY = this.screenHeight - 250;
       }
       // 默认停靠在右侧
       this.isDocked = true;
       this.isOnLeftSide = false;
       this.idleOpacity = 0.5;
       
       // 从Preferences读取保存的位置（绑定用户）
       this.loadSavedPosition();
    } catch (err) {
       console.error('Get display failed', err);
       // Keep default values: positionX=300, positionY=600
    }
  }

  aboutToDisappear(): void {
    this.active = false;
  }

  private maxY(): number {
    return Math.max(50, this.screenHeight - this.reservedBottom - this.getUIContext().px2vp(this.bottomInset) - this.buttonSize - 12);
  }
  
  // 加载保存的位置（绑定用户）
  async loadSavedPosition() {
    try {
      const context = getContext(this);
      const store = await preferences.getPreferences(context, 'ai_button_position');
      
      // 使用用户名作为键前缀
      const userPrefix = this.currentUsername || 'default';
      const savedX = await store.get(`${userPrefix}_positionX`, -1) as number;
      const savedY = await store.get(`${userPrefix}_positionY`, -1) as number;
      const savedIsLeft = await store.get(`${userPrefix}_isOnLeftSide`, false) as boolean;
      
      if (savedX !== -1 && savedY !== -1) {
        // 验证位置是否在有效范围内
        let validY = savedY;
        if (validY < 50) validY = 50;
        if (validY > this.maxY()) validY = this.maxY();
        
        if (!this.active) return;
        this.positionX = savedIsLeft ? -this.buttonSize / 2 : this.screenWidth - this.buttonSize / 2;
        this.positionY = validY;
        this.isOnLeftSide = savedIsLeft;
        this.isDocked = true;
      }
    } catch (err) {
      console.error('Load position failed', err);
    }
  }
  
  // 保存位置到Preferences（绑定用户）
  async savePosition(x: number, y: number, isLeft: boolean) {
    try {
      const context = getContext(this);
      const store = await preferences.getPreferences(context, 'ai_button_position');
      
      // 使用用户名作为键前缀
      const userPrefix = this.currentUsername || 'default';
      await store.put(`${userPrefix}_positionX`, x);
      await store.put(`${userPrefix}_positionY`, y);
      await store.put(`${userPrefix}_isOnLeftSide`, isLeft);
      await store.flush();
    } catch (err) {
      console.error('Save position failed', err);
    }
  }

  startShakeAnimation() {
      animateTo({
        duration: 150,
        curve: Curve.Linear,
        iterations: -1,
        playMode: PlayMode.Alternate
      }, () => {
        this.shakeAngle = 10;
      })
  }
  
  stopShakeAnimation() {
      animateTo({ duration: 100 }, () => {
          this.shakeAngle = 0;
      })
  }

  updateAnimationState() {
     if (!this.active || this.careMode) { this.isBreathing = false; this.shakeAngle = 0; return; }
     if (this.hasCoupon) {
         this.stopBreathingAnimation();
         animateTo({
            duration: 800,
            curve: Curve.Smooth,
            iterations: -1,
            playMode: PlayMode.Alternate
         }, () => {
            this.shakeAngle = 15;
         })
     } else {
         this.stopShakeAnimation();
         this.startBreathingAnimation();
     }
  }

  // Flag to control breathing animation
  @State isBreathing: boolean = false;

  startBreathingAnimation() {
    if (!this.active || this.careMode || this.isPressed || this.isExpanded || this.hasCoupon || this.isBreathing) return;
    this.isBreathing = true;
    this.breatheIn();
  }

  private breatheIn() {
    if (!this.active || !this.isBreathing) return;
    animateTo({
      duration: 1500,
      curve: Curve.EaseInOut,
      onFinish: () => {
        if (this.isBreathing) {
          this.breatheOut();
        }
      }
    }, () => {
      this.scaleRatio = 1.08; 
      this.shadowRadius = 15;
    });
  }

  private breatheOut() {
    if (!this.active || !this.isBreathing) return;
    animateTo({
      duration: 1500,
      curve: Curve.EaseInOut,
      onFinish: () => {
        if (this.isBreathing) {
          this.breatheIn();
        }
      }
    }, () => {
      this.scaleRatio = 1.0; 
      this.shadowRadius = 10;
    });
  }

  stopBreathingAnimation() {
    this.isBreathing = false;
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
      if (this.isOnLeftSide) {
        // Left side: Icon first, then text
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
        
        Text(text)
          .fontSize(14)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ radius: 4, color: '#10000000', offsetY: 1 })
          .margin({ left: 12 })
      } else {
        // Right side: Text first, then icon
        Text(text)
          .fontSize(14)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ radius: 4, color: '#10000000', offsetY: 1 })
          .margin({ right: 12 })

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
    }
    .height(48)
    .margin({ bottom: 12 })
    .justifyContent(this.isOnLeftSide ? FlexAlign.Start : FlexAlign.End) 
    .onClick(() => {
       this.triggerHaptic();
       this.togglePanel();
       onClick();
    })
    .transition({ type: TransitionType.All, opacity: 0, translate: { y: 20 } })
  }

  build() {
    // Simple Column layout: Menu above, Button below
    Column() {
      // Menu Panel - only shown when expanded
      if (this.isExpanded) {
        Column() {
           if (this.showSummarize) {
             this.MenuButton($r('app.media.ic_corgi'), '总结评论', this.onSummarizeAction)
           }
           this.MenuButton($r('app.media.ic_corgi'), '聊天: 选购小助手', this.onChatAction)
           this.MenuButton($r('app.media.ic_arrow_up'), '回到顶部', this.onBackToTopAction)
        }
        .alignItems(this.isOnLeftSide ? HorizontalAlign.Start : HorizontalAlign.End)
        .margin({ bottom: 8 })
      }

      // Main Floating Button
      Stack({ alignContent: Alignment.Center }) {
        Circle({ width: this.buttonSize, height: this.buttonSize })
          .fill(Color.Transparent) 
          
        Image(this.getButtonIcon())
          .width(this.buttonSize)
          .height(this.buttonSize)
          .objectFit(ImageFit.Contain)
          .rotate({ angle: this.shakeAngle })
      }
      .clip(this.isDocked && !this.isExpanded)
      .width(56)
      .height(56)
      .scale({ 
        x: this.isPressed ? 0.95 : this.scaleRatio, 
        y: this.isPressed ? 0.95 : this.scaleRatio 
      })
      .opacity(this.isDragging || this.isExpanded || this.hasCoupon ? 1.0 : this.idleOpacity)
      .onClick(() => {
          if (this.isDragging) return;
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
    .alignItems(this.isOnLeftSide ? HorizontalAlign.Start : HorizontalAlign.End)
    // Position offset: move right when on left side, move left when on right side
    .position({ 
      x: this.isExpanded ? (this.isOnLeftSide ? 10 : this.positionX - 150) : this.positionX, 
      y: Math.max(this.getUIContext().px2vp(this.topInset) + 12, Math.min(this.positionY, this.maxY()) -
        (this.isExpanded ? (this.showSummarize ? 188 : 128) : 0))
    })
    .zIndex(9999)
    .gesture(
      PanGesture({ fingers: 1 })
      .onActionStart(() => {
         this.isDragging = true;
         // Save the actual starting position (including docked offset)
         this.startX = this.positionX;
         this.startY = this.positionY;
         this.isDocked = false;
         animateTo({ duration: 200 }, () => {
             this.idleOpacity = 1.0;
         })
      })
      .onActionUpdate((event: GestureEvent) => {
         if (event) {
             this.positionX = this.startX + event.offsetX;
             this.positionY = this.startY + event.offsetY;
         }
      })
      .onActionEnd(() => {
         this.isDragging = false;
         const centerX = this.positionX + this.buttonSize / 2;
         const screenMid = this.screenWidth / 2;
         let targetX = 0;
         const isDockedLeft = centerX < screenMid;
         if (isDockedLeft) {
             targetX = -(this.buttonSize / 2); // Hide 50% on left
         } else {
             targetX = this.screenWidth - this.buttonSize / 2; // Hide 50% on right
         }
         
         let targetY = this.positionY;
         if (targetY < 50) targetY = 50;
         if (targetY > this.maxY()) targetY = this.maxY();

         animateTo({
             duration: 400,
             curve: Curve.Smooth,
             onFinish: () => {
                 if (!this.active) return;
                 this.isDocked = true;
                 this.isOnLeftSide = isDockedLeft; // Update which side we're on
                 // 保存位置到Preferences
                 this.savePosition(targetX, targetY, isDockedLeft);
                 if (!this.isExpanded && !this.hasCoupon) {
                     animateTo({ duration: 500 }, () => {
                        this.idleOpacity = 0.5;
                     })
                 }
             }
         }, () => {
             this.positionX = targetX;
             this.positionY = targetY;
         })
      })
    )
  }
}
