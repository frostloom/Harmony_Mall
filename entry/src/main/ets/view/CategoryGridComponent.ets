import { Theme as T } from '../common/constants/Theme';
import { CategoryItem, marketCategories } from '../viewmodel/CategoryItem';

@Component
export default struct CategoryGridComponent {
  onSelect: (category: CategoryItem) => void = (_category: CategoryItem): void => {};

  build() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
      ForEach(marketCategories, (category: CategoryItem) => {
        Column({ space: 5 }) {
          Image(category.icon).width(41).height(41).padding(9)
            .backgroundColor(category.background).borderRadius(14).objectFit(ImageFit.Contain)
          Text(category.name).fontSize(10).fontColor(T.text).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }.width('20%').height(67).justifyContent(FlexAlign.Center)
          .accessibilityText(category.name).onClick(() => this.onSelect(category))
      }, (category: CategoryItem) => category.name)
    }.width('100%').margin({ top: 2, bottom: 2 })
  }
}