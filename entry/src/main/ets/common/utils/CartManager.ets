
import CartItem from '../../viewmodel/CartItem';
import ProductItem, { IProductItem } from '../../viewmodel/ProductItem';
import { preferences } from '@kit.ArkData';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { CartApi } from '../network/ApiService';
import { CartItemInfo } from '../network/ApiModels';

// CartItem 数据接口（用于持久化存储的普通对象）
export interface ICartItemData {
  cartId: number;
  quantity: number;
  selectedColor: string;
  selectedCapacity: string;
  isSelected: boolean;
  // ProductItem 属性
  id?: string;
  image_url: string; // 改为 string 以支持 JSON 序列化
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

// 模块级变量
let cartPreferences: preferences.Preferences | null = null;
let currentCartUsername: string = '';
let cachedCartList: ICartItemData[] = [];

/**
 * Manages Shopping Cart state using Preferences (账号绑定持久化存储).
 */
export class CartManager {
  private static readonly PREFERENCE_NAME = 'cart_preferences';

  /**
   * Initialize cart manager with context
   */
  static async init(context: Context): Promise<void> {
    try {
      cartPreferences = await preferences.getPreferences(context, CartManager.PREFERENCE_NAME);
      console.info('CartManager: Preferences initialized');
    } catch (err) {
      console.error('CartManager: Failed to init preferences', err);
    }
  }

  /**
   * Load cart data for specific user
   */
  static async loadUserCart(username: string): Promise<void> {
    if (!cartPreferences || !username) {
      cachedCartList = [];
      return;
    }
    
    currentCartUsername = username;
    const key = `cart_${username}`;
    
    try {
      const cartJson = await cartPreferences.get(key, '[]') as string;
      const cartList: ICartItemData[] = JSON.parse(cartJson);
      
      // 验证并修复数据
      let validList: ICartItemData[] = [];
      for (let i = 0; i < cartList.length; i++) {
        let item = cartList[i];
        if (item.cartId && item.name && item.price && item.quantity > 0) {
          let fixedCartId = Math.floor(item.cartId);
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
        }
      }
      
      cachedCartList = validList;
      // 同步到 AppStorage 供 UI 响应式更新
      AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
      console.info(`CartManager: Loaded ${cachedCartList.length} items for user ${username}`);
    } catch (err) {
      console.error('CartManager: Failed to load cart', err);
      cachedCartList = [];
    }
  }

  /**
   * Save cart data to persistent storage
   */
  private static async saveCart(): Promise<boolean> {
    if (!cartPreferences || !currentCartUsername) return false;
    
    // 强制服务器模式：必须服务器确认后才保存本地
    if (SERVER_ENABLED) {
      const syncResult = await CartManager.syncToServer();
      if (!syncResult) {
        console.error('CartManager: Server sync failed, not saving locally');
        return false;
      }
    }
    
    const key = `cart_${currentCartUsername}`;
    try {
      await cartPreferences.put(key, JSON.stringify(cachedCartList));
      await cartPreferences.flush();
      // 同步到 AppStorage 供 UI 响应式更新
      AppStorage.setOrCreate('shopping_cart_list', [...cachedCartList]);
      return true;
    } catch (err) {
      console.error('CartManager: Failed to save cart', err);
      return false;
    }
  }

  /**
   * 同步购物车到服务器（返回是否成功）
   */
  private static async syncToServer(): Promise<boolean> {
    try {
      const items: CartItemInfo[] = [];
      for (let i = 0; i < cachedCartList.length; i++) {
        const item = cachedCartList[i];
        const cartItem = new CartItemInfo();
        // 从 item.id 中提取数字（如 "product_003" -> 3）
        let productIdNum = 0;
        if (item.id) {
          const numMatch = item.id.match(/\d+/);
          if (numMatch) {
            productIdNum = parseInt(numMatch[0]);
          }
        }
        cartItem.productId = productIdNum;
        cartItem.productName = item.name;
        cartItem.productImage = item.image_url;
        cartItem.price = parseFloat(item.price.replace('¥', '').replace(',', ''));
        if (item.originalPrice) {
          cartItem.originalPrice = parseFloat(item.originalPrice.replace('¥', '').replace(',', ''));
        }
        cartItem.quantity = item.quantity;
        cartItem.isSelected = item.isSelected;
        cartItem.specs = item.selectedColor + '/' + item.selectedCapacity;
        items.push(cartItem);
      }
      
      const response = await CartApi.syncCart(items);
      if (response.code === 200 || response.code === 201) {
        console.info('CartManager: Synced to server successfully');
        return true;
      } else {
        console.error('CartManager: Server returned error', response.message);
        return false;
      }
    } catch (err) {
      console.error('CartManager: Failed to sync to server', err);
      return false;
    }
  }

  /**
   * 从服务器加载购物车（登录后调用）
   */
  static async loadFromServer(): Promise<void> {
    if (!SERVER_ENABLED) return;
    
    try {
      const response = await CartApi.getCart();
      if (response.code === 200 && response.data.length > 0) {
        // 将服务器数据转换为本地格式
        const serverItems = response.data;
        cachedCartList = [];
        for (let i = 0; i < serverItems.length; i++) {
          const item = serverItems[i];
          const specParts = item.specs.split('/');
          const localItem: ICartItemData = {
            cartId: item.id > 0 ? item.id : (Date.now() * 1000 + i),
            quantity: item.quantity,
            selectedColor: specParts.length > 0 ? specParts[0] : '默认',
            selectedCapacity: specParts.length > 1 ? specParts[1] : '默认',
            isSelected: item.isSelected,
            id: String(item.productId),
            image_url: item.productImage,
            name: item.productName,
            discount: '',
            price: '¥' + item.price,
            promotion: '',
            bonus_points: '',
            categoryId: 0,
            originalPrice: item.originalPrice > 0 ? '¥' + item.originalPrice : undefined
          };
          cachedCartList.push(localItem);
        }
        
        AppStorage.setOrCreate('shopping_cart_list', [...cachedCartList]);
        // 保存到本地
        if (cartPreferences && currentCartUsername) {
          const key = `cart_${currentCartUsername}`;
          await cartPreferences.put(key, JSON.stringify(cachedCartList));
          await cartPreferences.flush();
        }
        console.info('CartManager: Loaded from server successfully');
      }
    } catch (err) {
      console.warn('CartManager: Failed to load from server', err);
    }
  }

  /**
   * Initialize and validate cart data (同步方法，用于兼容旧代码)
   */
  static initialize(): void {
    // 从 AppStorage 初始化缓存（兼容旧代码）
    const cartList = AppStorage.get<ICartItemData[]>('shopping_cart_list') || [];
    cachedCartList = cartList;
    console.log(`CartManager.initialize: found ${cachedCartList.length} items`);
  }

  /**
   * Clear all cart data for current user
   */
  static async clearCart(): Promise<void> {
    cachedCartList = [];
    AppStorage.setOrCreate('shopping_cart_list', []);
    await CartManager.saveCart();
    console.log('CartManager: cart cleared');
  }

  /**
   * Add item to cart.
   * If same product+specs exists, update quantity.
   * 支持 ProductItem 类和 IProductItem 接口（普通对象）
   */
  static async addToCart(product: IProductItem, quantity: number, color: string, capacity: string): Promise<boolean> {
    if (!cartPreferences || !currentCartUsername || !Number.isInteger(quantity) || quantity < 1) return false;
    console.log(`CartManager.addToCart: product.name=${product.name}, product.price=${product.price}, quantity=${quantity}`);
    
    // Check for duplicate (same id, color, capacity)
    let existingIndex = -1;
    for (let i = 0; i < cachedCartList.length; i++) {
      if (cachedCartList[i].id === product.id && 
          cachedCartList[i].selectedColor === color && 
          cachedCartList[i].selectedCapacity === capacity) {
        existingIndex = i;
        break;
      }
    }

    // 创建新数组以触发响应式更新
    let newCartList: ICartItemData[] = [];
    
    if (existingIndex >= 0) {
      // 有重复项，更新数量
      for (let i = 0; i < cachedCartList.length; i++) {
        if (i === existingIndex) {
          let newItem: ICartItemData = {
            cartId: cachedCartList[i].cartId,
            quantity: cachedCartList[i].quantity + quantity,
            selectedColor: cachedCartList[i].selectedColor,
            selectedCapacity: cachedCartList[i].selectedCapacity,
            isSelected: cachedCartList[i].isSelected,
            id: cachedCartList[i].id,
            image_url: cachedCartList[i].image_url,
            name: cachedCartList[i].name,
            discount: cachedCartList[i].discount,
            price: cachedCartList[i].price,
            promotion: cachedCartList[i].promotion,
            bonus_points: cachedCartList[i].bonus_points,
            categoryId: cachedCartList[i].categoryId,
            description: cachedCartList[i].description,
            colors: cachedCartList[i].colors,
            capacities: cachedCartList[i].capacities,
            originalPrice: cachedCartList[i].originalPrice
          };
          newCartList.push(newItem);
        } else {
          newCartList.push(cachedCartList[i]);
        }
      }
    } else {
      // 无重复，添加新商品
      for (let i = 0; i < cachedCartList.length; i++) {
        newCartList.push(cachedCartList[i]);
      }
      // 生成唯一的整数 cartId
      let newCartId = new Date().getTime() * 1000 + Math.floor(Math.random() * 1000);
      console.log(`CartManager.addToCart: generating new cartId=${newCartId}`);
      
      // 处理 image_url，将 Resource 转为 string
      let imageUrlStr = '';
      if (typeof product.image_url === 'string') {
        imageUrlStr = product.image_url;
      } else if (product.image_url) {
        // Resource 类型，存储一个标识
        imageUrlStr = product.id || '';
      }
      
      let newItem: ICartItemData = {
        cartId: newCartId,
        quantity: quantity,
        selectedColor: color,
        selectedCapacity: capacity,
        isSelected: true,
        id: product.id,
        image_url: imageUrlStr,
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

    const previousCartList = cachedCartList;
    cachedCartList = newCartList;
    const saved = await CartManager.saveCart();
    if (!saved && cachedCartList === newCartList) {
      cachedCartList = previousCartList;
      AppStorage.setOrCreate('shopping_cart_list', [...cachedCartList]);
    }
    return saved;
  }

  /**
   * Get all items.
   */
  static getCartItems(): ICartItemData[] {
    return cachedCartList;
  }

  /**
   * Remove item by cartId.
   */
  static async removeFromCart(cartId: number): Promise<void> {
    console.log(`CartManager.removeFromCart: trying to remove cartId=${cartId}`);
    console.log(`CartManager.removeFromCart: current cart has ${cachedCartList.length} items`);
    
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cachedCartList.length; i++) {
      if (cachedCartList[i].cartId !== cartId) {
        newCartList.push(cachedCartList[i]);
      } else {
        console.log(`CartManager.removeFromCart: found and removing item at index ${i}`);
      }
    }
    console.log(`CartManager.removeFromCart: new cart has ${newCartList.length} items`);
    
    cachedCartList = newCartList;
    AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
    await CartManager.saveCart();
  }

  /**
   * Update item quantity.
   */
  static async updateQuantity(cartId: number, newQuantity: number): Promise<void> {
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cachedCartList.length; i++) {
      if (cachedCartList[i].cartId === cartId) {
        let newItem: ICartItemData = {
          cartId: cachedCartList[i].cartId,
          quantity: newQuantity,
          selectedColor: cachedCartList[i].selectedColor,
          selectedCapacity: cachedCartList[i].selectedCapacity,
          isSelected: cachedCartList[i].isSelected,
          id: cachedCartList[i].id,
          image_url: cachedCartList[i].image_url,
          name: cachedCartList[i].name,
          discount: cachedCartList[i].discount,
          price: cachedCartList[i].price,
          promotion: cachedCartList[i].promotion,
          bonus_points: cachedCartList[i].bonus_points,
          categoryId: cachedCartList[i].categoryId,
          description: cachedCartList[i].description,
          colors: cachedCartList[i].colors,
          capacities: cachedCartList[i].capacities,
          originalPrice: cachedCartList[i].originalPrice
        };
        newCartList.push(newItem);
      } else {
        newCartList.push(cachedCartList[i]);
      }
    }
    
    cachedCartList = newCartList;
    AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
    await CartManager.saveCart();
  }

  /**
   * Toggle selection status.
   */
  static async toggleSelection(cartId: number): Promise<void> {
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cachedCartList.length; i++) {
      if (cachedCartList[i].cartId === cartId) {
        let newItem: ICartItemData = {
          cartId: cachedCartList[i].cartId,
          quantity: cachedCartList[i].quantity,
          selectedColor: cachedCartList[i].selectedColor,
          selectedCapacity: cachedCartList[i].selectedCapacity,
          isSelected: !cachedCartList[i].isSelected,
          id: cachedCartList[i].id,
          image_url: cachedCartList[i].image_url,
          name: cachedCartList[i].name,
          discount: cachedCartList[i].discount,
          price: cachedCartList[i].price,
          promotion: cachedCartList[i].promotion,
          bonus_points: cachedCartList[i].bonus_points,
          categoryId: cachedCartList[i].categoryId,
          description: cachedCartList[i].description,
          colors: cachedCartList[i].colors,
          capacities: cachedCartList[i].capacities,
          originalPrice: cachedCartList[i].originalPrice
        };
        newCartList.push(newItem);
      } else {
        newCartList.push(cachedCartList[i]);
      }
    }
    
    cachedCartList = newCartList;
    AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
    await CartManager.saveCart();
  }

  /**
   * Set selection status directly (not toggle).
   */
  static async setSelection(cartId: number, isSelected: boolean): Promise<void> {
    let newCartList: ICartItemData[] = [];
    let changed = false;
    
    for (let i = 0; i < cachedCartList.length; i++) {
      if (cachedCartList[i].cartId === cartId) {
        if (cachedCartList[i].isSelected !== isSelected) {
          changed = true;
          let newItem: ICartItemData = {
            cartId: cachedCartList[i].cartId,
            quantity: cachedCartList[i].quantity,
            selectedColor: cachedCartList[i].selectedColor,
            selectedCapacity: cachedCartList[i].selectedCapacity,
            isSelected: isSelected,
            id: cachedCartList[i].id,
            image_url: cachedCartList[i].image_url,
            name: cachedCartList[i].name,
            discount: cachedCartList[i].discount,
            price: cachedCartList[i].price,
            promotion: cachedCartList[i].promotion,
            bonus_points: cachedCartList[i].bonus_points,
            categoryId: cachedCartList[i].categoryId,
            description: cachedCartList[i].description,
            colors: cachedCartList[i].colors,
            capacities: cachedCartList[i].capacities,
            originalPrice: cachedCartList[i].originalPrice
          };
          newCartList.push(newItem);
        } else {
          newCartList.push(cachedCartList[i]);
        }
      } else {
        newCartList.push(cachedCartList[i]);
      }
    }
    
    if (changed) {
      cachedCartList = newCartList;
      AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
      await CartManager.saveCart();
    }
  }

  /**
   * Select/Deselect All.
   */
  static async setAllSelection(isSelected: boolean): Promise<void> {
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cachedCartList.length; i++) {
      let newItem: ICartItemData = {
        cartId: cachedCartList[i].cartId,
        quantity: cachedCartList[i].quantity,
        selectedColor: cachedCartList[i].selectedColor,
        selectedCapacity: cachedCartList[i].selectedCapacity,
        isSelected: isSelected,
        id: cachedCartList[i].id,
        image_url: cachedCartList[i].image_url,
        name: cachedCartList[i].name,
        discount: cachedCartList[i].discount,
        price: cachedCartList[i].price,
        promotion: cachedCartList[i].promotion,
        bonus_points: cachedCartList[i].bonus_points,
        categoryId: cachedCartList[i].categoryId,
        description: cachedCartList[i].description,
        colors: cachedCartList[i].colors,
        capacities: cachedCartList[i].capacities,
        originalPrice: cachedCartList[i].originalPrice
      };
      newCartList.push(newItem);
    }
    
    cachedCartList = newCartList;
    AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
    await CartManager.saveCart();
  }

  /**
   * Calculate total price of SELECTED items.
   */
  static getTotalPrice(): number {
    let total = 0;
    for (let i = 0; i < cachedCartList.length; i++) {
      let item = cachedCartList[i];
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
    let count = 0;
    for (let i = 0; i < cachedCartList.length; i++) {
      let item = cachedCartList[i];
      if (item.isSelected) {
        count += item.quantity || 0;
      }
    }
    console.log(`CartManager: getSelectedCount = ${count}`);
    return count;
  }

  /**
   * Remove selected items from cart (after checkout)
   */
  static async removeSelectedItems(cartIds: number[]): Promise<void> {
    let newCartList: ICartItemData[] = [];
    for (let i = 0; i < cachedCartList.length; i++) {
      if (!cartIds.includes(cachedCartList[i].cartId)) {
        newCartList.push(cachedCartList[i]);
      }
    }
    cachedCartList = newCartList;
    AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
    await CartManager.saveCart();
  }

  /**
   * Get current username
   */
  static getCurrentUsername(): string {
    return currentCartUsername;
  }
}
