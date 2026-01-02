const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Order = sequelize.define('Order', {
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
  orderNo: {
    type: DataTypes.STRING(50),
    allowNull: false,
    unique: true,
    field: 'order_no'
  },
  // 订单商品信息（JSON 格式存储）
  items: {
    type: DataTypes.TEXT,
    allowNull: false,
    get() {
      const value = this.getDataValue('items');
      return value ? JSON.parse(value) : [];
    },
    set(value) {
      this.setDataValue('items', JSON.stringify(value));
    }
  },
  totalAmount: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false,
    field: 'total_amount'
  },
  paymentAmount: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false,
    field: 'payment_amount'
  },
  discountAmount: {
    type: DataTypes.DECIMAL(10, 2),
    defaultValue: 0,
    field: 'discount_amount'
  },
  // 状态：pending-待支付, paid-已支付, shipped-已发货, completed-已完成, cancelled-已取消
  status: {
    type: DataTypes.STRING(20),
    defaultValue: 'pending'
  },
  couponId: {
    type: DataTypes.INTEGER,
    allowNull: true,
    field: 'coupon_id'
  },
  address: {
    type: DataTypes.TEXT,
    defaultValue: ''
  },
  remark: {
    type: DataTypes.STRING(500),
    defaultValue: ''
  },
  paymentTime: {
    type: DataTypes.DATE,
    allowNull: true,
    field: 'payment_time'
  }
}, {
  tableName: 'orders'
});

module.exports = Order;
