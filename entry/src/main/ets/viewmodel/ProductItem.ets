/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

export interface ProductTag {
  text: string;
  kind: 'new' | 'offer' | 'feature' | 'spec';
}

export interface IProductVariant {
  skuId: number;
  name: string;
  spec: string;
  priceCents: number;
  availableStock: number;
}

export interface IProductItem {
  /**
   * Product ID.
   */
  id?: string;

  /**
   * Product image url.
   */
  image_url: Resource;

  /**
   * Product name.
   */
  name: string;

  /**
   * Product discount.
   */
  discount: string;

  /**
   * Product price.
   */
  price: string;

  /**
   * Product promotion.
   */
  promotion: string;

  /**
   * Product bonus points.
   */
  /**
   * Product bonus points.
   */
  bonus_points: string;

  /**
   * Product category id.
   * 0: All, 1: Phone, 2: Computer, 3: Food, 4: Men, 5: Fresh, 6: Furniture
   */
  categoryId: number;

  /**
   * Product description.
   */
  description?: string;

  /**
   * Available colors.
   */
  colors?: string[];

  /**
   * Available capacities.
   */
  /**
   * Available capacities.
   */
  capacities?: string[];

  originalPrice?: string;
  /** Optional editorial image width/height ratio; text keeps its natural height. */
  cardAspectRatio?: number;
  cardTags?: ProductTag[];
  /** my-market SKU variants from /api/catalog/products. */
  variants?: IProductVariant[];
  skuId?: number;
  productId?: number;
  availableStock?: number;
  shopName?: string;
  shopId?: number;
  rawPriceCents?: number;
  /** my-market entitlement kind: NONE (physical), CREDIT (AI balance) or SUBSCRIPTION (AI plan). */
  entitlementKind?: string;
}

/**
 * Water flow item.
 */
export default class ProductItem implements IProductItem {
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
  originalPrice?: string; // Added for Cart Discount
  cardAspectRatio?: number;
  cardTags?: ProductTag[];
  variants?: IProductVariant[];
  skuId?: number;
  productId?: number;
  availableStock?: number;
  shopName?: string;
  shopId?: number;
  rawPriceCents?: number;
  entitlementKind?: string;

  constructor(props: IProductItem) {
    this.id = props.id;
    this.image_url = props.image_url;
    this.name = props.name;
    this.discount = props.discount;
    this.price = props.price;
    this.promotion = props.promotion;
    this.bonus_points = props.bonus_points;
    this.categoryId = props.categoryId;
    this.description = props.description;
    this.colors = props.colors;
    this.capacities = props.capacities;
    this.originalPrice = props.originalPrice;
    this.cardAspectRatio = props.cardAspectRatio;
    this.cardTags = props.cardTags;
    this.variants = props.variants;
    this.skuId = props.skuId;
    this.productId = props.productId;
    this.availableStock = props.availableStock;
    this.shopName = props.shopName;
    this.shopId = props.shopId;
    this.rawPriceCents = props.rawPriceCents;
    this.entitlementKind = props.entitlementKind;
  }
}
