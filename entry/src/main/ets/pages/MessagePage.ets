
import router from '@ohos.router';
import { CommonConstants as Const } from '../common/constants/CommonConstants';

@Entry
@Component
export struct MessagePage {
  build() {
    Column() {
      // Header
      Row() {
        Text('消息')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
      }
      .width(Const.FULL_WIDTH)
      .height(56)
      .backgroundColor('#FFFFFF')
      .padding({ left: 16 })
      .shadow({ radius: 2, color: 'rgba(0,0,0,0.05)', offsetY: 2 })

      // Content Placeholder
      Column() {
        Image($r('app.media.ic_tab_message'))
          .width(80)
          .height(80)
          .opacity(0.3)
          .margin({ bottom: 16 })
          
        Text('消息功能暂未开启')
          .fontSize(16)
          .fontColor(Color.Gray)
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width(Const.FULL_WIDTH)
    .height(Const.FULL_HEIGHT)
    .backgroundColor('#F1F3F5')
  }
}
