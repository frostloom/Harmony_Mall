import ProductItem from './ProductItem';

export interface ProductQuery {
  keyword: string;
  category: number;
  sort: string;
  channel: number;
  preferredCategories?: number[];
  recommendationIds?: string[];
}

/** Shuffle locally, keeping the next batch visibly different from the current one. */
function shuffleRecommendationGroup(products: ProductItem[], random: () => number): ProductItem[] {
  const result = products.slice();
  for (let index = result.length - 1; index > 0; index--) {
    const target = Math.floor(random() * (index + 1));
    const item = result[index];
    result[index] = result[target];
    result[target] = item;
  }
  if (result.length > 1 && result[0].id === products[0].id) {
    const first = result[0];
    result[0] = result[result.length - 1];
    result[result.length - 1] = first;
  }
  // With more than one page, don't merely reorder the same eight visible products.
  const previousPage = products.slice(0, 8).map((item: ProductItem) => item.id);
  if (result.length > 8 && result.slice(0, 8).every((item: ProductItem) => previousPage.includes(item.id))) {
    const first = result[0];
    result[0] = result[8];
    result[8] = first;
  }
  return result;
}

export function refreshRecommendationOrder(products: ProductItem[], preferredCategories: number[] = [],
  random: () => number = Math.random): string[] {
  const preferred = products.filter((item: ProductItem) => preferredCategories.includes(item.categoryId));
  const remaining = products.filter((item: ProductItem) => !preferredCategories.includes(item.categoryId));
  return shuffleRecommendationGroup(preferred, random).concat(shuffleRecommendationGroup(remaining, random))
    .map((item: ProductItem) => item.id || '').filter((id: string) => id.length > 0);
}

/** Query a copy so price sorting never changes the shared catalogue. */
export function queryProducts(catalogue: ProductItem[], query: ProductQuery): ProductItem[] {
  const keyword = query.keyword.trim().toLowerCase();
  let result = catalogue.filter((item: ProductItem) => {
    const matchesCategory = query.category <= 0 || item.categoryId === query.category;
    const matchesKeyword = keyword.length === 0 ||
      (item.name + item.discount + (item.description || '')).toLowerCase().includes(keyword);
    return matchesCategory && matchesKeyword;
  });
  if (query.channel === 1) {
    result = result.filter((item: ProductItem) => parseFloat(item.price.replace('¥', '')) >= 200);
  }
  if (query.channel === 2 || query.sort === 'new') {
    result = result.filter((item: ProductItem) => item.promotion.includes('新品'));
  }
  const order = query.sort === 'asc' || query.channel === 3 ? 'asc' : query.sort;
  if (order === 'asc' || order === 'desc') {
    result.sort((left: ProductItem, right: ProductItem) => {
      const difference = parseFloat(left.price.replace('¥', '')) - parseFloat(right.price.replace('¥', ''));
      return order === 'asc' ? difference : -difference;
    });
  } else {
    if (query.recommendationIds && query.recommendationIds.length > 0) {
      const ids = query.recommendationIds;
      result.sort((left: ProductItem, right: ProductItem) => {
        const leftIndex = ids.indexOf(left.id || '');
        const rightIndex = ids.indexOf(right.id || '');
        return (leftIndex < 0 ? ids.length : leftIndex) - (rightIndex < 0 ? ids.length : rightIndex);
      });
    }
    if (query.channel === 0 && query.sort === '' && query.preferredCategories && query.preferredCategories.length > 0) {
      const preferred = query.preferredCategories;
      result = result.filter((item: ProductItem) => preferred.includes(item.categoryId))
        .concat(result.filter((item: ProductItem) => !preferred.includes(item.categoryId)));
    }
  }
  return result;
}

/** Flat product pages work with both masonry and compact list layouts. */
export class ProductFeed {
  private products: ProductItem[] = [];
  private loaded: number = 0;
  private readonly pageSize: number = 8;

  public reset(products: ProductItem[]): ProductItem[] {
    this.products = products.slice();
    this.loaded = 0;
    return this.nextPage();
  }

  public totalCount(): number { return this.products.length; }
  public loadedCount(): number { return this.loaded; }
  public hasMore(): boolean { return this.loaded < this.products.length; }

  public nextPage(): ProductItem[] {
    const page = this.products.slice(this.loaded, this.loaded + this.pageSize);
    this.loaded += page.length;
    return page;
  }
}
