
import { IProductItem } from '../../viewmodel/ProductItem';
import { preferences } from '@kit.ArkData';
import { SERVER_ENABLED } from '../constants/ServerConfig';
import { CartApi } from '../network/ApiService';
import { CartItemInfo } from '../network/ApiModels';
import { CheckoutItem, checkoutTotals } from '../../viewmodel/CheckoutSummary';
import { CatalogManager, formatYuan, parseProductNumericId } from './CatalogManager';
import { getCatalogueProduct } from './ProductResources';

// CartItem 数据接口（用于持久化存储的普通对象）
export interface ICartItemData extends CheckoutItem {
  cartId: number;
  skuId?: number;
  productId?: number;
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
let cartSaveInProgress: boolean = false;
let cartSession: number = 0;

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
    const session = ++cartSession;
    currentCartUsername = username;
    if (!cartPreferences || !username) {
      cachedCartList = [];
      AppStorage.setOrCreate('shopping_cart_list', []);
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
            skuId: item.skuId || item.productId || 0,
            productId: item.productId || 0,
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
      
      if (session !== cartSession) return;
      cachedCartList = validList;
      // 同步到 AppStorage 供 UI 响应式更新
      AppStorage.setOrCreate('shopping_cart_list', cachedCartList);
      console.info(`CartManager: Loaded ${cachedCartList.length} items for user ${username}`);
    } catch (err) {
      console.error('CartManager: Failed to load cart', err);
      if (session !== cartSession) return;
      cachedCartList = [];
      AppStorage.setOrCreate('shopping_cart_list', []);
    }
  }

  /**
   * Save cart data to persistent storage
   */
  private static async commitCart(next: ICartItemData[]): Promise<boolean> {
    if (cartSaveInProgress || !cartPreferences || !currentCartUsername) return false;
    cartSaveInProgress = true;
    AppStorage.setOrCreate('cartSaving', true);
    const session = cartSession;
    const username = currentCartUsername;
    const previous = JSON.stringify(cachedCartList);
    try {
      if (SERVER_ENABLED && !await CartManager.syncToServer(next)) return false;
      if (session !== cartSession) return false;
      await cartPreferences.put('cart_' + username, JSON.stringify(next));
      await cartPreferences.flush();
      if (session === cartSession) {
        cachedCartList = next;
        AppStorage.setOrCreate('shopping_cart_list', next.slice());
      }
      return true;
    } catch (err) {
      // Preferences has a memory cache too: restore it when flush fails.
      try { await cartPreferences.put('cart_' + username, previous); } catch (_) {}
      console.error('CartManager: Failed to save cart', err);
      return false;
    } finally {
      cartSaveInProgress = false;
      AppStorage.setOrCreate('cartSaving', false);
    }
  }

  static clearSession(): void {
    cartSession += 1;
    currentCartUsername = '';
    cachedCartList = [];
    AppStorage.setOrCreate('shopping_cart_list', []);
  }

  /**
   * 同步购物车到服务器（返回是否成功）
   */
  private static skuIdForCartItem(item: ICartItemData): number {
    if (item.skuId && item.skuId > 0) return item.skuId;
    const product = getCatalogueProduct(item.id);
    if (product) return CatalogManager.skuIdFor(product, item.selectedColor, item.selectedCapacity);
    if (item.productId && item.productId > 0) return item.productId;
    const match = item.id ? item.id.match(/\d+/) : null;
    return match ? parseInt(match[0]) : 0;
  }

  private static async syncToServer(cartList: ICartItemData[]): Promise<boolean> {
    try {
      const items: CartItemInfo[] = [];
      for (let i = 0; i < cartList.length; i++) {
        const item = cartList[i];
        const cartItem = new CartItemInfo();
        const skuId = CartManager.skuIdForCartItem(item);
        if (skuId <= 0) continue;
        let productIdNum = item.productId && item.productId > 0 ? item.productId : 0;
        if (productIdNum <= 0) {
          const product = getCatalogueProduct(item.id);
          productIdNum = product && product.productId ? product.productId : 0;
        }
        if (productIdNum <= 0) {
          const numMatch = item.id ? item.id.match(/\d+/) : null;
          if (numMatch) productIdNum = parseInt(numMatch[0]);
        }
        if (productIdNum <= 0) productIdNum = skuId;
        cartItem.skuId = skuId;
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
        console.error('CartManager: Server returned error ' + response.code + ' ' + response.message);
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
      if (response.code !== 200) return;
      const nextList: ICartItemData[] = [];
      const serverItems = response.data;
      for (let i = 0; i < serverItems.length; i++) {
        const item = serverItems[i];
        const skuId = item.skuId > 0 ? item.skuId : item.productId;
        const product = getCatalogueProduct('product_' + item.productId.toString());
        const variant = product?.variants?.find(v => v.skuId === skuId);
        const localItem: ICartItemData = {
          cartId: skuId > 0 ? skuId : (Date.now() + i),
          skuId: skuId,
          productId: item.productId,
          quantity: item.quantity,
          selectedColor: variant ? variant.name : (product?.colors?.[0] || '默认'),
          selectedCapacity: '默认',
          isSelected: true,
          id: product ? product.id : ('product_' + item.productId.toString()),
          image_url: product ? product.id || '' : ('product_' + item.productId.toString()),
          name: item.productName || product?.name || '',
          discount: product?.discount || '',
          price: formatYuan(Math.round(item.price * 100)),
          promotion: '',
          bonus_points: '',
          categoryId: product?.categoryId || 0,
          description: product?.description,
          colors: product?.colors,
          capacities: [],
          originalPrice: item.originalPrice > 0 ? formatYuan(Math.round(item.originalPrice * 100)) : undefined
        };
        nextList.push(localItem);
      }
      cachedCartList = nextList;
      AppStorage.setOrCreate('shopping_cart_list', [...cachedCartList]);
      if (cartPreferences && currentCartUsername) {
        const key = `cart_${currentCartUsername}`;
        await cartPreferences.put(key, JSON.stringify(cachedCartList));
        await cartPreferences.flush();
      }
      console.info('CartManager: Loaded from server successfully, lines=' + cachedCartList.length);
    } catch (err) {
      console.warn('CartManager: Failed to load from server', err);
    }
  }

  /**
   * Initialize and validate cart data (同步方法，用于兼容旧代码)
   */
  static initialize(): void {
    if (cartSaveInProgress) return;
    // 从 AppStorage 初始化缓存（兼容旧代码）
    const cartList = AppStorage.get<ICartItemData[]>('shopping_cart_list') || [];
    cachedCartList = cartList;
    console.log(`CartManager.initialize: found ${cachedCartList.length} items`);
  }

  /**
   * Clear all cart data for current user
   */
  static async clearCart(): Promise<boolean> {
    return CartManager.commitCart([]);
  }

  /**
   * Add item to cart.
   * If same product+specs exists, update quantity.
   * 支持 ProductItem 类和 IProductItem 接口（普通对象）
   */
  static async addToCart(product: IProductItem, quantity: number, color: string, capacity: string): Promise<boolean> {
    if (cartSaveInProgress || !cartPreferences || !currentCartUsername || !Number.isInteger(quantity) || quantity < 1 || quantity > 99) return false;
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
    
    if (existingIndex >= 0 && cachedCartList[existingIndex].quantity + quantity > 99) return false;

    if (existingIndex >= 0) {
      // 有重复项，更新数量
      for (let i = 0; i < cachedCartList.length; i++) {
        if (i === existingIndex) {
          let newItem: ICartItemData = {
            cartId: cachedCartList[i].cartId,
            skuId: cachedCartList[i].skuId,
            productId: cachedCartList[i].productId,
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
      while (cachedCartList.some(item => item.cartId === newCartId)) newCartId += 1;
      
      // 处理 image_url，将 Resource 转为 string
      let imageUrlStr = '';
      if (typeof product.image_url === 'string') {
        imageUrlStr = product.image_url;
      } else if (product.image_url) {
        // Resource 类型，存储一个标识
        imageUrlStr = product.id || '';
      }
      
      const resolvedSkuId = CatalogManager.skuIdFor(product, color, capacity);
      const resolvedProductId = product.productId && product.productId > 0
        ? product.productId : parseProductNumericId(product.id);
      const resolvedPrice = CatalogManager.priceFor(product, color, capacity);
      let newItem: ICartItemData = {
        cartId: newCartId,
        skuId: resolvedSkuId,
        productId: resolvedProductId,
        quantity: quantity,
        selectedColor: color,
        selectedCapacity: capacity,
        isSelected: true,
        id: product.id,
        image_url: imageUrlStr,
        name: product.name,
        discount: product.discount,
        price: resolvedPrice,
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

    return CartManager.commitCart(newCartList);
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
  static async removeFromCart(cartId: number): Promise<boolean> {
    return CartManager.removeSelectedItems([cartId]);
  }

  private static copyItem(item: ICartItemData): ICartItemData {
    return { cartId: item.cartId, skuId: item.skuId, productId: item.productId, quantity: item.quantity, selectedColor: item.selectedColor,
      selectedCapacity: item.selectedCapacity, isSelected: item.isSelected, id: item.id,
      image_url: item.image_url, name: item.name, discount: item.discount, price: item.price,
      promotion: item.promotion, bonus_points: item.bonus_points, categoryId: item.categoryId,
      description: item.description, colors: item.colors, capacities: item.capacities, originalPrice: item.originalPrice };
  }

  static async updateQuantity(cartId: number, quantity: number): Promise<boolean> {
    const current = cachedCartList.find(item => item.cartId === cartId);
    if (!current || !Number.isInteger(quantity) || quantity < 1 || quantity > Math.max(99, current.quantity)) return false;
    if (quantity === current.quantity) return true;
    return CartManager.commitCart(cachedCartList.map((item: ICartItemData): ICartItemData => {
      const next = CartManager.copyItem(item);
      if (item.cartId === cartId) next.quantity = quantity;
      return next;
    }));
  }

  static async toggleSelection(cartId: number): Promise<boolean> {
    const current = cachedCartList.find(item => item.cartId === cartId);
    return current ? CartManager.setSelection(cartId, !current.isSelected) : false;
  }

  static async setSelection(cartId: number, selected: boolean): Promise<boolean> {
    const current = cachedCartList.find(item => item.cartId === cartId);
    if (!current) return false;
    if (current.isSelected === selected) return true;
    return CartManager.commitCart(cachedCartList.map((item: ICartItemData): ICartItemData => {
      const next = CartManager.copyItem(item);
      if (item.cartId === cartId) next.isSelected = selected;
      return next;
    }));
  }

  static async setAllSelection(selected: boolean): Promise<boolean> {
    return CartManager.commitCart(cachedCartList.map((item: ICartItemData): ICartItemData => {
      const next = CartManager.copyItem(item);
      next.isSelected = selected;
      return next;
    }));
  }

  /**
   * Calculate total price of SELECTED items.
   */
  static getTotalPrice(): number {
    return checkoutTotals(cachedCartList.filter(item => item.isSelected)).subtotal;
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
  static async removeSelectedItems(cartIds: number[]): Promise<boolean> {
    return CartManager.commitCart(cachedCartList.filter(item => !cartIds.includes(item.cartId)));
  }

  /**
   * Get current username
   */
  static getCurrentUsername(): string {
    return currentCartUsername;
  }
}
