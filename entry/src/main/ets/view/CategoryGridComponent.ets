import { Theme as T } from '../common/constants/Theme';
import { CategoryItem, marketCategories } from '../viewmodel/CategoryItem';

@Component
export default struct CategoryGridComponent {
  @StorageProp('careMode') careMode: boolean = false;
  onSelect: (category: CategoryItem) => void = (_category: CategoryItem): void => {};

  build() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
      ForEach(marketCategories, (category: CategoryItem) => {
        Button({ type: ButtonType.Normal }) {
          Column({ space: 6 }) {
            Image(category.icon).width(this.careMode ? 48 : 40).height(this.careMode ? 48 : 40).padding(9)
              .backgroundColor(category.background).borderRadius(14).objectFit(ImageFit.Contain)
            Text(category.name).fontSize(this.careMode ? 17 : 11).fontColor(T.text).maxLines(1)
              .width('100%').textAlign(TextAlign.Center)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }.width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        }.width(this.careMode ? '33.33%' : '25%').height(this.careMode ? 90 : 70)
          .backgroundColor(Color.Transparent).borderRadius(14).padding(0)
          .accessibilityText(category.name).onClick(() => this.onSelect(category))
      }, (category: CategoryItem) => category.name)
    }.width('100%').margin({ top: 2, bottom: 2 })
  }
}
