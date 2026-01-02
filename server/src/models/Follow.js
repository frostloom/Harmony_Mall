const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Follow = sequelize.define('Follow', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  // 关注者
  followerId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'follower_id'
  },
  // 被关注者
  followingId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'following_id'
  }
}, {
  tableName: 'follows',
  indexes: [
    {
      unique: true,
      fields: ['follower_id', 'following_id']
    }
  ]
});

module.exports = Follow;
