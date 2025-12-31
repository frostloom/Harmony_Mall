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

import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * Coupon data structure
 */
export interface ICoupon {
  id: number;
  username: string; // 用户名，绑定账号
  name: string;
  amount: number;
  minSpend: number;
  productCategory: string;
  expiryDate: string;
  isUsed: boolean;
  claimedAt: string;
}

/**
 * Coupon input data (for adding new coupons)
 */
export interface ICouponInput {
  name: string;
  amount: number;
  minSpend: number;
  productCategory: string;
  expiryDate: string;
}

// Module-level variables (ArkTS compatible)
const DB_NAME = 'CouponStore';
const TABLE_NAME = 'coupons';
let couponStore: relationalStore.RdbStore | null = null;
let currentCouponUsername: string = '';

/**
 * Initialize the coupon database
 */
export async function initializeCouponManager(context: Context): Promise<void> {
  if (couponStore) return;

  const config: relationalStore.StoreConfig = {
    name: DB_NAME + '.db',
    securityLevel: relationalStore.SecurityLevel.S1
  };

  try {
    couponStore = await relationalStore.getRdbStore(context, config);
    
    // 新表结构包含 username 字段
    const createTableSql = `
      CREATE TABLE IF NOT EXISTS ${TABLE_NAME} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        amount INTEGER NOT NULL,
        minSpend INTEGER DEFAULT 0,
        productCategory TEXT,
        expiryDate TEXT,
        isUsed INTEGER DEFAULT 0,
        claimedAt TEXT NOT NULL
      )
    `;
    await couponStore.executeSql(createTableSql);
    
    // 检查是否需要迁移旧数据（添加 username 列）
    try {
      await couponStore.executeSql(`ALTER TABLE ${TABLE_NAME} ADD COLUMN username TEXT NOT NULL DEFAULT ''`);
      console.info('CouponManager: Added username column to existing table');
    } catch (e) {
      // 列已存在，忽略错误
    }
    
    console.info('CouponManager: Database initialized');
  } catch (err) {
    const error = err as BusinessError;
    console.error('CouponManager: Failed to initialize database', error.message);
  }
}

/**
 * Set current user for coupon operations
 */
export function setCurrentCouponUser(username: string): void {
  currentCouponUsername = username;
  console.info('CouponManager: Set current user to', username);
}

/**
 * Get current coupon username
 */
export function getCurrentCouponUser(): string {
  return currentCouponUsername;
}

/**
 * Add a new coupon for current user
 */
export async function addCoupon(coupon: ICouponInput): Promise<boolean> {
  if (!couponStore) {
    console.error('CouponManager: Database not initialized');
    return false;
  }
  
  if (!currentCouponUsername) {
    console.error('CouponManager: No user set');
    return false;
  }

  try {
    const valueBucket: relationalStore.ValuesBucket = {
      username: currentCouponUsername,
      name: coupon.name,
      amount: coupon.amount,
      minSpend: coupon.minSpend,
      productCategory: coupon.productCategory,
      expiryDate: coupon.expiryDate,
      isUsed: 0,
      claimedAt: new Date().toISOString()
    };

    const rowId = await couponStore.insert(TABLE_NAME, valueBucket);
    console.info('CouponManager: Added coupon with id', rowId, 'for user', currentCouponUsername);
    return rowId > 0;
  } catch (err) {
    const error = err as BusinessError;
    console.error('CouponManager: Failed to add coupon', error.message);
    return false;
  }
}

/**
 * Get all coupons for current user
 */
export async function getAllCoupons(): Promise<ICoupon[]> {
  if (!couponStore) {
    console.error('CouponManager: Database not initialized');
    return [];
  }
  
  if (!currentCouponUsername) {
    console.error('CouponManager: No user set');
    return [];
  }

  try {
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('username', currentCouponUsername);
    predicates.orderByDesc('claimedAt');
    
    const resultSet = await couponStore.query(predicates);
    const coupons: ICoupon[] = [];

    while (resultSet.goToNextRow()) {
      const coupon: ICoupon = {
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        username: resultSet.getString(resultSet.getColumnIndex('username')),
        name: resultSet.getString(resultSet.getColumnIndex('name')),
        amount: resultSet.getLong(resultSet.getColumnIndex('amount')),
        minSpend: resultSet.getLong(resultSet.getColumnIndex('minSpend')),
        productCategory: resultSet.getString(resultSet.getColumnIndex('productCategory')),
        expiryDate: resultSet.getString(resultSet.getColumnIndex('expiryDate')),
        isUsed: resultSet.getLong(resultSet.getColumnIndex('isUsed')) === 1,
        claimedAt: resultSet.getString(resultSet.getColumnIndex('claimedAt'))
      };
      coupons.push(coupon);
    }
    resultSet.close();
    return coupons;
  } catch (err) {
    const error = err as BusinessError;
    console.error('CouponManager: Failed to get coupons', error.message);
    return [];
  }
}

/**
 * Get count of unused coupons for current user
 */
export async function getUnusedCouponCount(): Promise<number> {
  if (!couponStore || !currentCouponUsername) return 0;

  try {
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('username', currentCouponUsername);
    predicates.equalTo('isUsed', 0);
    
    const resultSet = await couponStore.query(predicates);
    const count = resultSet.rowCount;
    resultSet.close();
    return count;
  } catch (err) {
    console.error('CouponManager: Failed to get coupon count', err);
    return 0;
  }
}

/**
 * Mark a coupon as used (for current user)
 */
export async function useCoupon(couponId: number): Promise<boolean> {
  if (!couponStore || !currentCouponUsername) return false;

  try {
    const valueBucket: relationalStore.ValuesBucket = {
      isUsed: 1
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', couponId);
    predicates.equalTo('username', currentCouponUsername);

    const affectedRows = await couponStore.update(valueBucket, predicates);
    return affectedRows > 0;
  } catch (err) {
    console.error('CouponManager: Failed to use coupon', err);
    return false;
  }
}

/**
 * Restore a used coupon (mark as unused) for current user
 */
export async function restoreCoupon(couponId: number): Promise<boolean> {
  if (!couponStore || !currentCouponUsername) return false;

  try {
    const valueBucket: relationalStore.ValuesBucket = {
      isUsed: 0
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', couponId);
    predicates.equalTo('username', currentCouponUsername);

    const affectedRows = await couponStore.update(valueBucket, predicates);
    console.info('CouponManager: Restored coupon', couponId, 'for user', currentCouponUsername, 'affected rows:', affectedRows);
    return affectedRows > 0;
  } catch (err) {
    console.error('CouponManager: Failed to restore coupon', err);
    return false;
  }
}

/**
 * Find best available coupon for given amount (for current user)
 */
export async function findBestCoupon(totalAmount: number): Promise<ICoupon | null> {
  const coupons = await getAllCoupons();
  const now = new Date();
  let bestCoupon: ICoupon | null = null;
  
  for (const coupon of coupons) {
    if (coupon.isUsed) continue;
    if (coupon.expiryDate) {
      const expiry = new Date(coupon.expiryDate);
      if (expiry < now) continue;
    }
    if (totalAmount >= coupon.minSpend) {
      if (!bestCoupon || coupon.amount > bestCoupon.amount) {
        bestCoupon = coupon;
      }
    }
  }
  return bestCoupon;
}
