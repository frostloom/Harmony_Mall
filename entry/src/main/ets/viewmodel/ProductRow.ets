import ProductItem from './ProductItem';

export interface ProductRow {
  first: ProductItem;
  second?: ProductItem;
  key: string;
}