
import ProductItem from './ProductItem';

/**
 * Cart Item extending ProductItem to include quantity and selection details.
 */
export default class CartItem extends ProductItem {
  cartId: number; // Unique ID for list rendering (timestamp)
  quantity: number;
  selectedColor: string;
  selectedCapacity: string;
  isSelected: boolean; // For checkbox in cart

  constructor(product: ProductItem, quantity: number, color: string, capacity: string) {
    super(product);
    this.cartId = new Date().getTime() + Math.random();
    this.quantity = quantity;
    this.selectedColor = color;
    this.selectedCapacity = capacity;
    this.isSelected = true; // Default selected
  }
}
