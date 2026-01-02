const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

// 消息表 - 每条消息存储两条记录（发送者一条、接收者一条）
const Message = sequelize.define('Message', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  // 消息所有者（这条记录属于谁）
  ownerId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'owner_id'
  },
  // 消息组ID（同一条消息的两条记录共享同一个组ID）
  messageGroupId: {
    type: DataTypes.STRING(50),
    allowNull: false,
    field: 'message_group_id'
  },
  // 对方用户ID（和 ownerId 一起确定会话）
  otherUserId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'other_user_id'
  },
  // 发送者ID
  senderId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'sender_id'
  },
  // 接收者ID
  receiverId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'receiver_id'
  },
  content: {
    type: DataTypes.TEXT,
    allowNull: false
  },
  // 消息类型：text, image, product
  type: {
    type: DataTypes.STRING(20),
    defaultValue: 'text'
  },
  // 是否已读（仅对接收者有意义）
  isRead: {
    type: DataTypes.BOOLEAN,
    defaultValue: false,
    field: 'is_read'
  }
}, {
  tableName: 'messages_v2',
  indexes: [
    {
      fields: ['owner_id', 'other_user_id']
    },
    {
      fields: ['message_group_id']
    }
  ]
});

module.exports = { Message };
