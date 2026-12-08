import ProductItem from '../viewmodel/ProductItem';
import { ProductRow } from '../viewmodel/ProductRow';
import { ProductFeed, queryProducts } from '../viewmodel/ProductFeed';
import { WaterFlowDataSource } from '../viewmodel/WaterFlowDataSource';
import { waterFlowData } from '../viewmodel/HomeViewModel';
import FlowItemComponent from './FlowItemComponent';
import { Theme as T } from '../common/constants/Theme';

@Builder function EmptyListHeader(): void {}

/** Shared two-column lazy List. The historic filename is kept for existing callers. */
@Component
export default struct WaterFlowComponent {
  @Link @Watch('onSearchUpdated') searchKeyword: string;
  @Link @Watch('onSearchUpdated') titleIndex: number;
  @Prop @Watch('onSearchUpdated') sortOrder: string = '';
  @Prop @Watch('onSearchUpdated') channelIndex: number = 0;
  @Prop showHeader: boolean = false;
  @BuilderParam headerContent: () => void = EmptyListHeader;
  scroller: Scroller = new Scroller();
  private datasource: WaterFlowDataSource = new WaterFlowDataSource();
  private feed: ProductFeed = new ProductFeed();
  private generation: number = 0;
  private refreshTimer: number = -1;
  private loadTimer: number = -1;
  private refreshInFlight: boolean = false;
  @State private isRefreshing: boolean = false;
  @State private isLoadingMore: boolean = false;
  @State private hasMore: boolean = false;
  @State private resultCount: number = 0;
  @State private refreshLabel: string = '下拉刷新好物';

  aboutToAppear(): void { this.resetData(); }

  aboutToDisappear(): void {
    this.cancelPending();
  }

  private cancelPending(): void {
    this.generation += 1;
    if (this.refreshTimer >= 0) clearTimeout(this.refreshTimer);
    if (this.loadTimer >= 0) clearTimeout(this.loadTimer);
    this.refreshTimer = -1;
    this.loadTimer = -1;
    this.refreshInFlight = false;
    this.isRefreshing = false;
    this.isLoadingMore = false;
  }

  onSearchUpdated(): void {
    this.resetData();
    if (!this.showHeader) this.scroller.scrollTo({ xOffset: 0, yOffset: 0 });
  }

  private resetData(): void {
    this.cancelPending();
    const products = queryProducts(waterFlowData, {
      keyword: this.searchKeyword, category: this.titleIndex, sort: this.sortOrder, channel: this.channelIndex
    });
    this.datasource.setDataArray(this.feed.reset(products));
    this.resultCount = this.feed.totalCount();
    this.hasMore = this.feed.hasMore();
    this.datasource.notifyDataReload();
  }

  private refreshData(): void {
    if (this.refreshInFlight) return;
    if (this.loadTimer >= 0) clearTimeout(this.loadTimer);
    this.isLoadingMore = false;
    this.refreshInFlight = true;
    this.isRefreshing = true;
    const refreshGeneration = ++this.generation;
    this.refreshTimer = setTimeout(() => {
      if (refreshGeneration !== this.generation) return;
      this.resetData();
      this.refreshLabel = '已更新，继续发现好物';
    }, 500);
  }

  private loadNextPage(): void {
    if (this.isRefreshing || this.isLoadingMore || !this.hasMore) return;
    this.isLoadingMore = true;
    const loadGeneration = this.generation;
    this.loadTimer = setTimeout(() => {
      if (loadGeneration !== this.generation) return;
      this.datasource.appendData(this.feed.nextPage());
      this.datasource.notifyDataReload();
      this.hasMore = this.feed.hasMore();
      this.isLoadingMore = false;
      this.loadTimer = -1;
    }, 250);
  }

  private openProduct(item: ProductItem): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/ProductDetailPage', params: { product: item } });
  }

  build() {
    Refresh({ refreshing: $$this.isRefreshing, promptText: this.refreshLabel }) {
      List({ scroller: this.scroller }) {
        if (this.showHeader) {
          ListItem() {
            Column() { this.headerContent() }.width('100%')
          }.width('100%')
        }
        LazyForEach(this.datasource, (row: ProductRow) => {
          ListItem() {
            Row({ space: 10 }) {
              FlowItemComponent({ item: row.first }).layoutWeight(1)
                .onClick(() => this.openProduct(row.first))
              if (row.second) {
                FlowItemComponent({ item: row.second }).layoutWeight(1)
                  .onClick(() => this.openProduct(row.second as ProductItem))
              } else {
                Blank().layoutWeight(1)
              }
            }.width('100%').alignItems(VerticalAlign.Top)
          }.width('100%').padding({ left: 12, right: 12, bottom: 10 })
        }, (row: ProductRow) => row.key)
        ListItem() { this.itemFoot() }.width('100%')
      }
      .width('100%').height('100%').scrollBar(BarState.Off).cachedCount(2)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
      .onReachEnd(() => this.loadNextPage())
    }
    .width('100%').height('100%').backgroundColor(T.background)
    .onRefreshing(() => this.refreshData())
  }

  @Builder
  itemFoot() {
    Column() {
      if (this.resultCount === 0) {
        Text('没有找到相关商品').fontSize(13).fontColor(T.muted).height(84)
      } else if (this.isLoadingMore) {
        Row({ space: 8 }) {
          LoadingProgress().width(16).height(16).color(T.accent)
          Text('正在加载更多好物').fontSize(12).fontColor(T.muted)
        }.height(48).justifyContent(FlexAlign.Center)
      } else if (this.hasMore) {
        Text('上拉加载更多').fontSize(12).fontColor(T.subtle).height(48)
          .textAlign(TextAlign.Center).onClick(() => this.loadNextPage())
      } else {
        Text('已经到底了').fontSize(12).fontColor(T.subtle).height(48)
          .textAlign(TextAlign.Center)
      }
    }.width('100%').padding({ bottom: 12 })
  }
}
