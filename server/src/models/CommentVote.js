const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

// 评论投票模型 - 记录用户对评论的点赞/踩
const CommentVote = sequelize.define('CommentVote', {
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
  commentId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'comment_id'
  },
  // 投票类型: 'like' 点赞, 'dislike' 踩
  voteType: {
    type: DataTypes.ENUM('like', 'dislike'),
    allowNull: false,
    field: 'vote_type'
  }
}, {
  tableName: 'comment_votes',
  indexes: [
    {
      unique: true,
      fields: ['user_id', 'comment_id']
    }
  ]
});

module.exports = CommentVote;
