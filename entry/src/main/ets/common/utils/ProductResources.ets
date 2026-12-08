import { waterFlowData } from '../../viewmodel/HomeViewModel';
import ProductItem from '../../viewmodel/ProductItem';

/** Resolve every local product from one catalogue, including persisted numeric legacy IDs. */
export function getCatalogueProduct(productId: string | undefined): ProductItem | undefined {
  const id = productId || '';
  const catalogueId = /^\d+$/.test(id) ? 'product_' + id.padStart(3, '0') : id;
  return waterFlowData.find((item: ProductItem) => item.id === catalogueId);
}

export function getCatalogueImage(productId: string | undefined): Resource {
  const product = getCatalogueProduct(productId);
  return product ? product.image_url : $r('app.media.ic_holder_50e');
}
