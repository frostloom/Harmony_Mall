const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Comment = sequelize.define('Comment', {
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
  // 父评论ID（用于回复）
  parentId: {
    type: DataTypes.INTEGER,
    allowNull: true,
    field: 'parent_id'
  },
  // 被回复用户ID
  replyToUserId: {
    type: DataTypes.INTEGER,
    allowNull: true,
    field: 'reply_to_user_id'
  },
  content: {
    type: DataTypes.TEXT,
    allowNull: false
  },
  // 评分（1-5）
  rating: {
    type: DataTypes.INTEGER,
    defaultValue: 5
  },
  // 图片（JSON数组）
  images: {
    type: DataTypes.TEXT,
    defaultValue: '[]',
    get() {
      const value = this.getDataValue('images');
      return value ? JSON.parse(value) : [];
    },
    set(value) {
      this.setDataValue('images', JSON.stringify(value));
    }
  },
  likeCount: {
    type: DataTypes.INTEGER,
    defaultValue: 0,
    field: 'like_count'
  },
  dislikeCount: {
    type: DataTypes.INTEGER,
    defaultValue: 0,
    field: 'dislike_count'
  }
}, {
  tableName: 'comments'
});

module.exports = Comment;
