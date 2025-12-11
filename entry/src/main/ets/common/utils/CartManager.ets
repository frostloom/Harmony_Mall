
import CartItem from '../../viewmodel/CartItem';
import ProductItem from '../../viewmodel/ProductItem';

/**
 * Manages Shopping Cart state using AppStorage.
 */
export class CartManager {
  private static readonly STORAGE_KEY = 'shopping_cart_list';

  /**
   * Add item to cart.
   * If same product+specs exists, update quantity.
   */
  static addToCart(product: ProductItem, quantity: number, color: string, capacity: string): void {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    
    // Check for duplicate (same id, color, capacity)
    let existingIndex = cartList.findIndex(item => 
      item.id === product.id && 
      item.selectedColor === color && 
      item.selectedCapacity === capacity
    );

    if (existingIndex >= 0) {
      cartList[existingIndex].quantity += quantity;
    } else {
      cartList.push(new CartItem(product, quantity, color, capacity));
    }

    // 创建新数组引用以触发 @StorageLink 响应式更新
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, cartList.slice());
  }

  /**
   * Get all items.
   */
  static getCartItems(): CartItem[] {
    return AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
  }

  /**
   * Remove item by cartId.
   */
  static removeFromCart(cartId: number): void {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    cartList = cartList.filter(item => item.cartId !== cartId);
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, cartList);
  }

  /**
   * Update item quantity.
   */
  static updateQuantity(cartId: number, newQuantity: number): void {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    let index = cartList.findIndex(i => i.cartId === cartId);
    if (index >= 0) {
      cartList[index].quantity = newQuantity;
      // 创建新数组引用以触发 @StorageLink 响应式更新
      AppStorage.SetOrCreate(CartManager.STORAGE_KEY, cartList.slice());
    }
  }

  /**
   * Toggle selection status.
   */
  static toggleSelection(cartId: number): void {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    let index = cartList.findIndex(i => i.cartId === cartId);
    if (index >= 0) {
      cartList[index].isSelected = !cartList[index].isSelected;
      // 创建新数组引用以触发 @StorageLink 响应式更新
      AppStorage.SetOrCreate(CartManager.STORAGE_KEY, cartList.slice());
    }
  }

  /**
   * Select/Deselect All.
   */
  static setAllSelection(isSelected: boolean): void {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    cartList.forEach(item => item.isSelected = isSelected);
    // 创建新数组引用以触发 @StorageLink 响应式更新
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, cartList.slice());
  }

  /**
   * Calculate total price of SELECTED items.
   */
  static getTotalPrice(): number {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    let total = 0;
    cartList.forEach(item => {
      if (item.isSelected) {
        // Price string is like "¥3988", need to parse
        let priceNum = parseFloat(item.price.replace('¥', '').replace(',', ''));
        if (!isNaN(priceNum)) {
          total += priceNum * item.quantity;
        }
      }
    });
    return total;
  }
  
  /**
   * Get total count of SELECTED items.
   */
  static getSelectedCount(): number {
    let cartList: CartItem[] = AppStorage.Get<CartItem[]>(CartManager.STORAGE_KEY) || [];
    return cartList.filter(item => item.isSelected).reduce((sum, item) => sum + item.quantity, 0);
  }
}
