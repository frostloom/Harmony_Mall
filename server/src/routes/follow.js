const express = require('express');
const { User, Follow } = require('../models');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 检查是否已关注某用户
router.get('/check/:userId', auth, async (req, res, next) => {
  try {
    const targetUserId = parseInt(req.params.userId);
    console.log(`[Follow] GET /check/:userId - checking if userId=${req.userId} follows targetUserId=${targetUserId}`);
    
    const existing = await Follow.findOne({
      where: { followerId: req.userId, followingId: targetUserId }
    });
    
    const isFollowing = !!existing;
    console.log(`[Follow] Check result: ${isFollowing}`);
    
    res.json({
      code: 200,
      data: { isFollowing }
    });
  } catch (error) {
    console.error(`[Follow] Check error:`, error.message);
    next(error);
  }
});

// 获取关注列表（支持查询任意用户）
router.get('/following/:userId?', auth, async (req, res, next) => {
  try {
    // 支持路径参数或查询当前用户
    const targetUserId = req.params.userId ? parseInt(req.params.userId) : req.userId;
    console.log(`[Follow] GET /following - querying userId=${targetUserId} (requested by userId=${req.userId})`);

    const follows = await Follow.findAll({
      where: { followerId: targetUserId },
      include: [{
        model: User,
        as: 'followedUser',
        attributes: ['id', 'username', 'nickname', 'avatar', 'bio']
      }],
      order: [['createdAt', 'DESC']]
    });

    const userList = follows.map(f => f.followedUser);
    console.log(`[Follow] Found ${userList.length} following for userId=${targetUserId}`);

    res.json({
      code: 200,
      data: userList
    });
  } catch (error) {
    console.error(`[Follow] Error getting following list:`, error.message);
    next(error);
  }
});

// 获取粉丝列表（支持查询任意用户）
router.get('/followers/:userId?', auth, async (req, res, next) => {
  try {
    // 支持路径参数或查询当前用户
    const targetUserId = req.params.userId ? parseInt(req.params.userId) : req.userId;
    console.log(`[Follow] GET /followers - querying userId=${targetUserId} (requested by userId=${req.userId})`);

    const follows = await Follow.findAll({
      where: { followingId: targetUserId },
      include: [{
        model: User,
        as: 'follower',
        attributes: ['id', 'username', 'nickname', 'avatar', 'bio']
      }],
      order: [['createdAt', 'DESC']]
    });

    const userList = follows.map(f => f.follower);
    console.log(`[Follow] Found ${userList.length} followers for userId=${targetUserId}`);

    res.json({
      code: 200,
      data: userList
    });
  } catch (error) {
    console.error(`[Follow] Error getting followers list:`, error.message);
    next(error);
  }
});

// 关注用户
router.post('/:userId', auth, async (req, res, next) => {
  try {
    const targetUserId = parseInt(req.params.userId);
    console.log(`[Follow] POST /:userId - req.userId=${req.userId}, targetUserId=${targetUserId}`);

    if (isNaN(targetUserId) || targetUserId <= 0) {
      console.log(`[Follow] Invalid targetUserId: ${req.params.userId}`);
      return res.status(400).json({
        code: 400,
        message: '无效的用户ID'
      });
    }

    if (targetUserId === req.userId) {
      console.log(`[Follow] Cannot follow self`);
      return res.status(400).json({
        code: 400,
        message: '不能关注自己'
      });
    }

    // 检查目标用户是否存在
    const targetUser = await User.findByPk(targetUserId);
    if (!targetUser) {
      console.log(`[Follow] Target user not found: ${targetUserId}`);
      return res.status(404).json({
        code: 404,
        message: '用户不存在'
      });
    }

    // 检查是否已关注
    const existing = await Follow.findOne({
      where: { followerId: req.userId, followingId: targetUserId }
    });

    if (existing) {
      console.log(`[Follow] Already following: userId=${req.userId} -> targetUserId=${targetUserId}`);
      // 返回200表示幂等操作成功（已经关注的状态）
      return res.json({
        code: 200,
        message: '已关注该用户'
      });
    }

    await Follow.create({
      followerId: req.userId,
      followingId: targetUserId
    });

    console.log(`[Follow] SUCCESS: userId=${req.userId} now follows targetUserId=${targetUserId}`);
    res.json({
      code: 200,
      message: '关注成功'
    });
  } catch (error) {
    next(error);
  }
});

// 取消关注
router.delete('/:userId', auth, async (req, res, next) => {
  try {
    const targetUserId = parseInt(req.params.userId);

    const result = await Follow.destroy({
      where: { followerId: req.userId, followingId: targetUserId }
    });

    if (result === 0) {
      return res.status(404).json({
        code: 404,
        message: '未关注该用户'
      });
    }

    res.json({
      code: 200,
      message: '取消关注成功'
    });
  } catch (error) {
    next(error);
  }
});

// 检查是否已关注
router.get('/check/:userId', auth, async (req, res, next) => {
  try {
    const targetUserId = parseInt(req.params.userId);

    const follow = await Follow.findOne({
      where: { followerId: req.userId, followingId: targetUserId }
    });

    res.json({
      code: 200,
      data: { isFollowing: !!follow }
    });
  } catch (error) {
    next(error);
  }
});

// 获取关注/粉丝数量（支持查询任意用户）
router.get('/count', auth, async (req, res, next) => {
  try {
    // 支持查询指定用户，默认为当前用户
    const targetUserId = req.query.userId ? parseInt(req.query.userId) : req.userId;
    console.log(`[Follow] GET /count - querying stats for userId=${targetUserId} (requested by userId=${req.userId})`);

    const followingCount = await Follow.count({
      where: { followerId: targetUserId }
    });

    const followerCount = await Follow.count({
      where: { followingId: targetUserId }
    });

    console.log(`[Follow] Stats for userId=${targetUserId}: following=${followingCount}, followers=${followerCount}`);

    res.json({
      code: 200,
      data: {
        followingCount,
        followerCount
      }
    });
  } catch (error) {
    console.error(`[Follow] Count error:`, error.message);
    next(error);
  }
});

module.exports = router;
