const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const CartItem = sequelize.define('CartItem', {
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
  productId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'product_id'
  },
  // 商品信息快照
  productName: {
    type: DataTypes.STRING(200),
    allowNull: false,
    field: 'product_name'
  },
  productImage: {
    type: DataTypes.STRING(255),
    defaultValue: '',
    field: 'product_image'
  },
  price: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false
  },
  originalPrice: {
    type: DataTypes.DECIMAL(10, 2),
    defaultValue: 0,
    field: 'original_price'
  },
  quantity: {
    type: DataTypes.INTEGER,
    defaultValue: 1
  },
  isSelected: {
    type: DataTypes.BOOLEAN,
    defaultValue: true,
    field: 'is_selected'
  },
  // 规格信息
  specs: {
    type: DataTypes.STRING(255),
    defaultValue: ''
  }
}, {
  tableName: 'cart_items',
  indexes: [
    {
      unique: true,
      fields: ['user_id', 'product_id']
    }
  ]
});

module.exports = CartItem;
