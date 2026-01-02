const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

// 足迹表
const Footprint = sequelize.define('Footprint', {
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
  viewTime: {
    type: DataTypes.DATE,
    defaultValue: DataTypes.NOW,
    field: 'view_time'
  }
}, {
  tableName: 'footprints',
  indexes: [
    {
      unique: true,
      fields: ['user_id', 'product_id']
    }
  ]
});

module.exports = Footprint;
