const sequelize = require('../config/database');
const User = require('./User');
const Order = require('./Order');
const Coupon = require('./Coupon');
const CartItem = require('./CartItem');
const Favorite = require('./Favorite');
const Follow = require('./Follow');
const Comment = require('./Comment');
const CommentVote = require('./CommentVote');
const { Message } = require('./Message');
const Footprint = require('./Footprint');

// 定义关联关系

// 用户 - 订单
User.hasMany(Order, { foreignKey: 'userId', as: 'orders' });
Order.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 用户 - 优惠券
User.hasMany(Coupon, { foreignKey: 'userId', as: 'coupons' });
Coupon.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 用户 - 购物车
User.hasMany(CartItem, { foreignKey: 'userId', as: 'cartItems' });
CartItem.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 用户 - 收藏
User.hasMany(Favorite, { foreignKey: 'userId', as: 'favorites' });
Favorite.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 用户 - 关注（关注者）
User.hasMany(Follow, { foreignKey: 'followerId', as: 'following' });
Follow.belongsTo(User, { foreignKey: 'followerId', as: 'follower' });

// 用户 - 关注（被关注者）
User.hasMany(Follow, { foreignKey: 'followingId', as: 'followers' });
Follow.belongsTo(User, { foreignKey: 'followingId', as: 'followedUser' });

// 用户 - 评论
User.hasMany(Comment, { foreignKey: 'userId', as: 'comments' });
Comment.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 评论 - 被回复的用户
Comment.belongsTo(User, { foreignKey: 'replyToUserId', as: 'replyToUser' });

// 评论 - 回复
Comment.hasMany(Comment, { foreignKey: 'parentId', as: 'replies' });
Comment.belongsTo(Comment, { foreignKey: 'parentId', as: 'parent' });

// 用户 - 消息
User.hasMany(Message, { foreignKey: 'senderId', as: 'sentMessages' });
User.hasMany(Message, { foreignKey: 'receiverId', as: 'receivedMessages' });
Message.belongsTo(User, { foreignKey: 'senderId', as: 'sender' });
Message.belongsTo(User, { foreignKey: 'receiverId', as: 'receiver' });
Message.belongsTo(User, { foreignKey: 'ownerId', as: 'owner' });
Message.belongsTo(User, { foreignKey: 'otherUserId', as: 'otherUser' });

// 用户 - 足迹
User.hasMany(Footprint, { foreignKey: 'userId', as: 'footprints' });
Footprint.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 用户 - 评论投票
User.hasMany(CommentVote, { foreignKey: 'userId', as: 'commentVotes' });
CommentVote.belongsTo(User, { foreignKey: 'userId', as: 'user' });

// 评论 - 投票
Comment.hasMany(CommentVote, { foreignKey: 'commentId', as: 'votes' });
CommentVote.belongsTo(Comment, { foreignKey: 'commentId', as: 'comment' });

module.exports = {
  sequelize,
  User,
  Order,
  Coupon,
  CartItem,
  Favorite,
  Follow,
  Comment,
  CommentVote,
  Message,
  Footprint
};
