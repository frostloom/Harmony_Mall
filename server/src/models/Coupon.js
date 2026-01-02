const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Coupon = sequelize.define('Coupon', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  userId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'user_id'
  },
  // 优惠券类型：discount-折扣券, cash-现金券
  type: {
    type: DataTypes.STRING(20),
    allowNull: false
  },
  title: {
    type: DataTypes.STRING(100),
    allowNull: false
  },
  description: {
    type: DataTypes.STRING(500),
    defaultValue: ''
  },
  // 折扣值（折扣券为折扣比例如0.8表示8折，现金券为金额）
  value: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false
  },
  // 最低使用金额
  minAmount: {
    type: DataTypes.DECIMAL(10, 2),
    defaultValue: 0,
    field: 'min_amount'
  },
  // 最大优惠金额（折扣券使用）
  maxDiscount: {
    type: DataTypes.DECIMAL(10, 2),
    defaultValue: 0,
    field: 'max_discount'
  },
  // 过期时间
  expireTime: {
    type: DataTypes.DATE,
    allowNull: false,
    field: 'expire_time'
  },
  isUsed: {
    type: DataTypes.BOOLEAN,
    defaultValue: false,
    field: 'is_used'
  },
  usedTime: {
    type: DataTypes.DATE,
    allowNull: true,
    field: 'used_time'
  },
  usedOrderId: {
    type: DataTypes.INTEGER,
    allowNull: true,
    field: 'used_order_id'
  }
}, {
  tableName: 'coupons'
});

module.exports = Coupon;
