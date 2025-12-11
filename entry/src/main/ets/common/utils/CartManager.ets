
import CartItem from '../../viewmodel/CartItem';
import ProductItem, { IProductItem } from '../../viewmodel/ProductItem';

// CartItem 数据接口（用于 AppStorage 中的普通对象）
export interface ICartItemData {
  cartId: number;
  quantity: number;
  selectedColor: string;
  selectedCapacity: string;
  isSelected: boolean;
  // ProductItem 属性
  id?: string;
  image_url: Resource;
  name: string;
  discount: string;
  price: string;
  promotion: string;
  bonus_points: string;
  categoryId: number;
  description?: string;
  colors?: string[];
  capacities?: string[];
  originalPrice?: string;
}

/**
 * Manages Shopping Cart state using AppStorage.
 */
export class CartManager {
  private static readonly STORAGE_KEY = 'shopping_cart_list';

  /**
   * Initialize and validate cart data.
   * Call this on app startup to ensure data integrity.
   */
  static initialize(): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    console.log(`CartManager.initialize: found ${cartList.length} items`);
    
    // 验证并修复数据
    let validList: ICartItemData[] = [];
    let hasInvalidData = false;
    
    for (let i = 0; i < cartList.length; i++) {
      let item = cartList[i];
      console.log(`CartManager.initialize: item ${i}, cartId=${item.cartId}, price=${item.price}, isSelected=${item.isSelected}, quantity=${item.quantity}`);
      
      // 检查必要字段是否存在
      if (item.cartId && item.name && item.price && item.quantity > 0) {
        // 将浮点数 cartId 转换为整数，避免比较问题
        let fixedCartId = Math.floor(item.cartId);
        if (fixedCartId !== item.cartId) {
          console.log(`CartManager.initialize: fixing cartId from ${item.cartId} to ${fixedCartId}`);
          hasInvalidData = true;
        }
        
        // 确保 isSelected 有默认值
        let validItem: ICartItemData = {
          cartId: fixedCartId,
          quantity: item.quantity,
          selectedColor: item.selectedColor || '默认',
          selectedCapacity: item.selectedCapacity || '默认',
          isSelected: item.isSelected !== undefined ? item.isSelected : true,
          id: item.id,
          image_url: item.image_url,
          name: item.name,
          discount: item.discount || '',
          price: item.price,
          promotion: item.promotion || '',
          bonus_points: item.bonus_points || '',
          categoryId: item.categoryId || 0,
          description: item.description,
          colors: item.colors,
          capacities: item.capacities,
          originalPrice: item.originalPrice
        };
        validList.push(validItem);
      } else {
        console.log(`CartManager.initialize: removing invalid item ${i}, missing required fields`);
        hasInvalidData = true;
      }
    }
    
    if (hasInvalidData) {
      AppStorage.SetOrCreate(CartManager.STORAGE_KEY, validList);
      console.log(`CartManager.initialize: cleaned up invalid data, ${validList.length} items remaining`);
    }
  }

  /**
   * Clear all cart data - useful for debugging.
   */
  static clearCart(): void {
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, []);
    console.log('CartManager: cart cleared');
  }

  /**
   * Add item to cart.
   * If same product+specs exists, update quantity.
   * 支持 ProductItem 类和 IProductItem 接口（普通对象）
   */
  static addToCart(product: IProductItem, quantity: number, color: string, capacity: string): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    
    console.log(`CartManager.addToCart: product.name=${product.name}, product.price=${product.price}, quantity=${quantity}`);
    
    // Check for duplicate (same id, color, capacity)
    let existingIndex = -1;
    for (let i = 0; i < cartList.length; i++) {
      if (cartList[i].id === product.id && 
          cartList[i].selectedColor === color && 
          cartList[i].selectedCapacity === capacity) {
        existingIndex = i;
        break;
      }
    }

    // 创建新数组以触发响应式更新
    let newCartList: ICartItemData[] = [];
    
    if (existingIndex >= 0) {
      // 有重复项，更新数量
      for (let i = 0; i < cartList.length; i++) {
        if (i === existingIndex) {
          let newItem: ICartItemData = {
            cartId: cartList[i].cartId,
            quantity: cartList[i].quantity + quantity,
            selectedColor: cartList[i].selectedColor,
            selectedCapacity: cartList[i].selectedCapacity,
            isSelected: cartList[i].isSelected,
            id: cartList[i].id,
            image_url: cartList[i].image_url,
            name: cartList[i].name,
            discount: cartList[i].discount,
            price: cartList[i].price,
            promotion: cartList[i].promotion,
            bonus_points: cartList[i].bonus_points,
            categoryId: cartList[i].categoryId,
            description: cartList[i].description,
            colors: cartList[i].colors,
            capacities: cartList[i].capacities,
            originalPrice: cartList[i].originalPrice
          };
          newCartList.push(newItem);
        } else {
          newCartList.push(cartList[i]);
        }
      }
    } else {
      // 无重复，添加新商品
      for (let i = 0; i < cartList.length; i++) {
        newCartList.push(cartList[i]);
      }
      // 生成唯一的整数 cartId
      let newCartId = new Date().getTime() * 1000 + Math.floor(Math.random() * 1000);
      console.log(`CartManager.addToCart: generating new cartId=${newCartId}`);
      
      let newItem: ICartItemData = {
        cartId: newCartId,
        quantity: quantity,
        selectedColor: color,
        selectedCapacity: capacity,
        isSelected: true,
        id: product.id,
        image_url: product.image_url,
        name: product.name,
        discount: product.discount,
        price: product.price,
        promotion: product.promotion,
        bonus_points: product.bonus_points,
        categoryId: product.categoryId,
        description: product.description,
        colors: product.colors,
        capacities: product.capacities,
        originalPrice: product.originalPrice
      };
      console.log(`CartManager.addToCart: newItem.price=${newItem.price}`);
      newCartList.push(newItem);
    }

    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Get all items.
   */
  static getCartItems(): ICartItemData[] {
    return AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
  }

  /**
   * Remove item by cartId.
   */
  static removeFromCart(cartId: number): void {
    console.log(`CartManager.removeFromCart: trying to remove cartId=${cartId}`);
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    console.log(`CartManager.removeFromCart: current cart has ${cartList.length} items`);
    
    // 打印所有现有的 cartId 便于调试
    for (let i = 0; i < cartList.length; i++) {
      console.log(`CartManager.removeFromCart: existing item[${i}].cartId=${cartList[i].cartId}`);
    }
    
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cartList.length; i++) {
      if (cartList[i].cartId !== cartId) {
        newCartList.push(cartList[i]);
      } else {
        console.log(`CartManager.removeFromCart: found and removing item at index ${i}`);
      }
    }
    console.log(`CartManager.removeFromCart: new cart has ${newCartList.length} items`);
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Update item quantity.
   */
  static updateQuantity(cartId: number, newQuantity: number): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cartList.length; i++) {
      if (cartList[i].cartId === cartId) {
        let newItem: ICartItemData = {
          cartId: cartList[i].cartId,
          quantity: newQuantity,
          selectedColor: cartList[i].selectedColor,
          selectedCapacity: cartList[i].selectedCapacity,
          isSelected: cartList[i].isSelected,
          id: cartList[i].id,
          image_url: cartList[i].image_url,
          name: cartList[i].name,
          discount: cartList[i].discount,
          price: cartList[i].price,
          promotion: cartList[i].promotion,
          bonus_points: cartList[i].bonus_points,
          categoryId: cartList[i].categoryId,
          description: cartList[i].description,
          colors: cartList[i].colors,
          capacities: cartList[i].capacities,
          originalPrice: cartList[i].originalPrice
        };
        newCartList.push(newItem);
      } else {
        newCartList.push(cartList[i]);
      }
    }
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Toggle selection status.
   */
  static toggleSelection(cartId: number): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cartList.length; i++) {
      if (cartList[i].cartId === cartId) {
        let newItem: ICartItemData = {
          cartId: cartList[i].cartId,
          quantity: cartList[i].quantity,
          selectedColor: cartList[i].selectedColor,
          selectedCapacity: cartList[i].selectedCapacity,
          isSelected: !cartList[i].isSelected,
          id: cartList[i].id,
          image_url: cartList[i].image_url,
          name: cartList[i].name,
          discount: cartList[i].discount,
          price: cartList[i].price,
          promotion: cartList[i].promotion,
          bonus_points: cartList[i].bonus_points,
          categoryId: cartList[i].categoryId,
          description: cartList[i].description,
          colors: cartList[i].colors,
          capacities: cartList[i].capacities,
          originalPrice: cartList[i].originalPrice
        };
        newCartList.push(newItem);
      } else {
        newCartList.push(cartList[i]);
      }
    }
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Set selection status directly (not toggle).
   */
  static setSelection(cartId: number, isSelected: boolean): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cartList.length; i++) {
      if (cartList[i].cartId === cartId) {
        // 只有当状态真正变化时才更新
        if (cartList[i].isSelected !== isSelected) {
          let newItem: ICartItemData = {
            cartId: cartList[i].cartId,
            quantity: cartList[i].quantity,
            selectedColor: cartList[i].selectedColor,
            selectedCapacity: cartList[i].selectedCapacity,
            isSelected: isSelected,
            id: cartList[i].id,
            image_url: cartList[i].image_url,
            name: cartList[i].name,
            discount: cartList[i].discount,
            price: cartList[i].price,
            promotion: cartList[i].promotion,
            bonus_points: cartList[i].bonus_points,
            categoryId: cartList[i].categoryId,
            description: cartList[i].description,
            colors: cartList[i].colors,
            capacities: cartList[i].capacities,
            originalPrice: cartList[i].originalPrice
          };
          newCartList.push(newItem);
        } else {
          newCartList.push(cartList[i]);
        }
      } else {
        newCartList.push(cartList[i]);
      }
    }
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Select/Deselect All.
   */
  static setAllSelection(isSelected: boolean): void {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cartList.length; i++) {
      let newItem: ICartItemData = {
        cartId: cartList[i].cartId,
        quantity: cartList[i].quantity,
        selectedColor: cartList[i].selectedColor,
        selectedCapacity: cartList[i].selectedCapacity,
        isSelected: isSelected,
        id: cartList[i].id,
        image_url: cartList[i].image_url,
        name: cartList[i].name,
        discount: cartList[i].discount,
        price: cartList[i].price,
        promotion: cartList[i].promotion,
        bonus_points: cartList[i].bonus_points,
        categoryId: cartList[i].categoryId,
        description: cartList[i].description,
        colors: cartList[i].colors,
        capacities: cartList[i].capacities,
        originalPrice: cartList[i].originalPrice
      };
      newCartList.push(newItem);
    }
    AppStorage.SetOrCreate(CartManager.STORAGE_KEY, newCartList);
  }

  /**
   * Calculate total price of SELECTED items.
   */
  static getTotalPrice(): number {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let total = 0;
    for (let i = 0; i < cartList.length; i++) {
      let item = cartList[i];
      if (item.isSelected) {
        let priceStr = item.price || '';
        let priceNum = parseFloat(priceStr.replace('¥', '').replace(',', ''));
        let qty = item.quantity || 0;
        console.log(`CartManager: item ${i}, price=${priceStr}, priceNum=${priceNum}, qty=${qty}, isSelected=${item.isSelected}`);
        if (!isNaN(priceNum)) {
          total += priceNum * qty;
        }
      }
    }
    console.log(`CartManager: getTotalPrice = ${total}`);
    return total;
  }
  
  /**
   * Get total count of SELECTED items.
   */
  static getSelectedCount(): number {
    let cartList: ICartItemData[] = AppStorage.Get<ICartItemData[]>(CartManager.STORAGE_KEY) || [];
    let count = 0;
    for (let i = 0; i < cartList.length; i++) {
      let item = cartList[i];
      if (item.isSelected) {
        count += item.quantity || 0;
      }
    }
    console.log(`CartManager: getSelectedCount = ${count}`);
    return count;
  }
}
