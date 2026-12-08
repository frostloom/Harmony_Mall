import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import SearchComponent from '../view/SearchComponent';
import WaterFlowComponent from '../view/WaterFlowComponent';
import FilterDialog from '../view/FilterDialog';
import { categoryNames } from '../viewmodel/CategoryItem';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import { queryProducts } from '../viewmodel/ProductFeed';

@Entry
@Component
struct SearchResultPage {
  @State searchKeyword: string = '';
  @State selectedCategoryIndex: number = 0;
  @State sortOrder: string = '';
  @StorageLink('topRectHeight') topRectHeight: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @StorageProp('careMode') careMode: boolean = false;
  private waterFlowScroller: Scroller = new Scroller();
  private filterDialogController: CustomDialogController = new CustomDialogController({
    builder: FilterDialog({ selectedIndex: $selectedCategoryIndex }), alignment: DialogAlignment.Bottom,
    customStyle: true, autoCancel: true
  });

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, string | number>;
    if (params?.keyword) this.searchKeyword = params.keyword as string;
    if (params?.categoryIndex !== undefined) this.selectedCategoryIndex = params.categoryIndex as number;
    if (params && ['asc', 'desc', 'new'].includes(params.sort as string)) this.sortOrder = params.sort as string;
  }

  private count(): number {
    return queryProducts(waterFlowData, { keyword: this.searchKeyword, category: this.selectedCategoryIndex, sort: this.sortOrder, channel: 0 }).length;
  }

  @Builder
  private sortTab(label: string, selected: boolean, action: () => void) {
    Button(label, { type: ButtonType.Normal }).layoutWeight(1).height(this.careMode ? 56 : 48)
      .padding({ left: 4, right: 4 })
      .fontSize(this.careMode ? 19 : 14).fontWeight(selected ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(selected ? T.accent : T.muted).backgroundColor(Color.Transparent).borderRadius(12)
      .accessibilityText(label + (selected ? '，已选中' : '')).onClick(action)
  }

  build() {
    Column() {
      Column() {
        SearchComponent({ searchKeyword: $searchKeyword, isResultPage: true, showBackButton: true })
      }.width('100%').padding({ top: this.getUIContext().px2vp(this.topRectHeight) + 8, left: 4, right: 12, bottom: 4 })
        .backgroundColor(T.white)
      Row() {
        this.sortTab('综合', this.sortOrder === '', () => this.sortOrder = '')
        this.sortTab('新品', this.sortOrder === 'new', () => this.sortOrder = 'new')
        this.sortTab(this.sortOrder === 'desc' ? '价格 ↓' : '价格 ↑', this.sortOrder === 'asc' || this.sortOrder === 'desc',
          () => this.sortOrder = this.sortOrder === 'asc' ? 'desc' : 'asc')
        this.sortTab('筛选' + (this.selectedCategoryIndex > 0 ? ' · 1' : ''), this.selectedCategoryIndex > 0,
          (): void => { this.filterDialogController.open(); })
      }.width('100%').backgroundColor(T.white)
      Row({ space: 10 }) {
        Text(this.count() + '件相关好物').fontSize(this.careMode ? 17 : 12).fontColor(T.muted)
        Blank()
        if (this.selectedCategoryIndex > 0) {
          Button(categoryNames[this.selectedCategoryIndex] + '  ×', { type: ButtonType.Normal })
            .height(this.careMode ? 48 : 40).fontSize(this.careMode ? 17 : 12).fontColor(T.accent)
            .backgroundColor(T.accentSoft).borderRadius(12).accessibilityText('清除' + categoryNames[this.selectedCategoryIndex] + '筛选')
            .onClick(() => this.selectedCategoryIndex = 0)
        }
      }.height(this.careMode ? 60 : 48).width('100%').padding({ left: 14, right: 12 })
      WaterFlowComponent({
        searchKeyword: $searchKeyword, titleIndex: $selectedCategoryIndex,
        scroller: this.waterFlowScroller, sortOrder: this.sortOrder
      }).layoutWeight(1)
    }.width('100%').height('100%').padding({ bottom: this.getUIContext().px2vp(this.bottomInset) }).backgroundColor(T.background)
  }
}
