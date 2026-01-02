const express = require('express');
const { body, validationResult } = require('express-validator');
const { Comment, User, CommentVote } = require('../models');
const { auth, optionalAuth } = require('../middlewares/auth');

const router = express.Router();

// 获取商品评论列表
router.get('/product/:productId', optionalAuth, async (req, res, next) => {
  try {
    const { page = 1, pageSize = 20 } = req.query;
    const productId = parseInt(req.params.productId);
    const userId = req.userId; // 可能为 null（未登录）

    // 获取顶级评论
    const { count, rows } = await Comment.findAndCountAll({
      where: { productId, parentId: null },
      include: [
        {
          model: User,
          as: 'user',
          attributes: ['id', 'username', 'nickname', 'avatar']
        },
        {
          model: Comment,
          as: 'replies',
          include: [
            {
              model: User,
              as: 'user',
              attributes: ['id', 'username', 'nickname', 'avatar']
            },
            {
              model: User,
              as: 'replyToUser',
              attributes: ['id', 'username', 'nickname']
            }
          ]
          // 不限制回复数量，前端控制显示数量
        }
      ],
      order: [['createdAt', 'DESC']],
      limit: parseInt(pageSize),
      offset: (parseInt(page) - 1) * parseInt(pageSize)
    });

    // 如果用户已登录，获取用户对这些评论的投票状态
    let userVotes = {};
    if (userId) {
      const commentIds = rows.map(c => c.id);
      // 也包括回复的ID
      rows.forEach(comment => {
        if (comment.replies) {
          comment.replies.forEach(reply => {
            commentIds.push(reply.id);
          });
        }
      });
      
      const votes = await CommentVote.findAll({
        where: { 
          userId, 
          commentId: commentIds 
        }
      });
      
      votes.forEach(vote => {
        userVotes[vote.commentId] = vote.voteType;
      });
    }

    // 将投票状态添加到评论数据中
    const commentsWithVotes = rows.map(comment => {
      const commentData = comment.toJSON();
      commentData.userVote = userVotes[comment.id] || null;
      
      // 为回复也添加投票状态
      if (commentData.replies) {
        commentData.replies = commentData.replies.map(reply => ({
          ...reply,
          userVote: userVotes[reply.id] || null
        }));
      }
      
      return commentData;
    });

    res.json({
      code: 200,
      data: {
        list: commentsWithVotes,
        total: count,
        page: parseInt(page),
        pageSize: parseInt(pageSize)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 获取用户的所有评论（根据用户名）
router.get('/user/:username', optionalAuth, async (req, res, next) => {
  try {
    const { page = 1, pageSize = 50 } = req.query;
    const username = req.params.username;

    // 先根据用户名查找用户
    const targetUser = await User.findOne({
      where: { username }
    });

    if (!targetUser) {
      return res.json({
        code: 200,
        data: {
          list: [],
          total: 0,
          page: parseInt(page),
          pageSize: parseInt(pageSize)
        }
      });
    }

    // 获取该用户的所有顶级评论（不是回复），包含回复数量
    const { count, rows } = await Comment.findAndCountAll({
      where: { userId: targetUser.id, parentId: null },
      include: [
        {
          model: User,
          as: 'user',
          attributes: ['id', 'username', 'nickname', 'avatar']
        },
        {
          model: Comment,
          as: 'replies',
          attributes: ['id'], // 只需要id来统计数量
          include: [
            {
              model: User,
              as: 'user',
              attributes: ['id', 'username', 'nickname', 'avatar']
            }
          ]
        }
      ],
      order: [['createdAt', 'DESC']],
      limit: parseInt(pageSize),
      offset: (parseInt(page) - 1) * parseInt(pageSize)
    });

    // 添加回复数量字段
    const commentsWithReplyCount = rows.map(comment => {
      const commentData = comment.toJSON();
      commentData.replyCount = commentData.replies ? commentData.replies.length : 0;
      return commentData;
    });

    res.json({
      code: 200,
      data: {
        list: commentsWithReplyCount,
        total: count,
        page: parseInt(page),
        pageSize: parseInt(pageSize)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 获取评论的所有回复
router.get('/:commentId/replies', optionalAuth, async (req, res, next) => {
  try {
    const { page = 1, pageSize = 20 } = req.query;

    const { count, rows } = await Comment.findAndCountAll({
      where: { parentId: req.params.commentId },
      include: [{
        model: User,
        as: 'user',
        attributes: ['id', 'username', 'nickname', 'avatar']
      }],
      order: [['createdAt', 'ASC']],
      limit: parseInt(pageSize),
      offset: (parseInt(page) - 1) * parseInt(pageSize)
    });

    res.json({
      code: 200,
      data: {
        list: rows,
        total: count,
        page: parseInt(page),
        pageSize: parseInt(pageSize)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 发表评论
router.post('/', auth, [
  body('productId').isInt().withMessage('商品ID必须为整数'),
  body('content').notEmpty().withMessage('评论内容不能为空'),
  body('rating').optional().isInt({ min: 1, max: 5 }).withMessage('评分必须为1-5')
], async (req, res, next) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        code: 400,
        message: '参数验证失败',
        errors: errors.array()
      });
    }

    const { productId, content, rating = 5, images = [] } = req.body;

    const comment = await Comment.create({
      userId: req.userId,
      productId,
      content,
      rating,
      images
    });

    // 返回带用户信息的评论
    const commentWithUser = await Comment.findByPk(comment.id, {
      include: [{
        model: User,
        as: 'user',
        attributes: ['id', 'username', 'nickname', 'avatar']
      }]
    });

    res.status(201).json({
      code: 200,
      message: '评论发表成功',
      data: commentWithUser
    });
  } catch (error) {
    next(error);
  }
});

// 回复评论
router.post('/:commentId/reply', auth, [
  body('content').notEmpty().withMessage('回复内容不能为空')
], async (req, res, next) => {
  try {
    console.log('=== Reply Comment Request ===');
    console.log('CommentId:', req.params.commentId);
    console.log('Body:', req.body);
    console.log('UserId:', req.userId);
    
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      console.log('Validation errors:', errors.array());
      return res.status(400).json({
        code: 400,
        message: '参数验证失败',
        errors: errors.array()
      });
    }

    // 检查父评论是否存在
    const parentComment = await Comment.findByPk(req.params.commentId);
    console.log('Parent comment found:', parentComment ? 'yes' : 'no');
    if (!parentComment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在'
      });
    }

    const { content, replyToUserId } = req.body;

    const reply = await Comment.create({
      userId: req.userId,
      productId: parentComment.productId,
      parentId: parentComment.id,
      replyToUserId: replyToUserId || parentComment.userId,
      content,
      rating: 0 // 回复不需要评分
    });

    // 返回带用户信息的回复
    const replyWithUser = await Comment.findByPk(reply.id, {
      include: [{
        model: User,
        as: 'user',
        attributes: ['id', 'username', 'nickname', 'avatar']
      }]
    });

    res.status(201).json({
      code: 200,
      message: '回复成功',
      data: replyWithUser
    });
  } catch (error) {
    next(error);
  }
});

// 删除评论
router.delete('/:id', auth, async (req, res, next) => {
  try {
    const comment = await Comment.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!comment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在或无权删除'
      });
    }

    // 删除评论及其所有回复
    await Comment.destroy({
      where: { parentId: comment.id }
    });
    await comment.destroy();

    res.json({
      code: 200,
      message: '删除成功'
    });
  } catch (error) {
    next(error);
  }
});

// 点赞评论
router.post('/:id/like', auth, async (req, res, next) => {
  try {
    const commentId = parseInt(req.params.id);
    const userId = req.userId;

    const comment = await Comment.findByPk(commentId);
    if (!comment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在'
      });
    }

    // 检查用户是否已经投过票
    const existingVote = await CommentVote.findOne({
      where: { userId, commentId }
    });

    if (existingVote) {
      if (existingVote.voteType === 'like') {
        // 已经点赞过了
        return res.json({
          code: 200,
          message: '已经点赞过了',
          data: { 
            likeCount: comment.likeCount, 
            dislikeCount: comment.dislikeCount,
            userVote: 'like'
          }
        });
      } else {
        // 之前是踩，现在改为赞
        existingVote.voteType = 'like';
        await existingVote.save();
        
        comment.likeCount += 1;
        comment.dislikeCount = Math.max(0, comment.dislikeCount - 1);
        await comment.save();
      }
    } else {
      // 新增点赞
      await CommentVote.create({ userId, commentId, voteType: 'like' });
      comment.likeCount += 1;
      await comment.save();
    }

    res.json({
      code: 200,
      message: '点赞成功',
      data: { 
        likeCount: comment.likeCount, 
        dislikeCount: comment.dislikeCount,
        userVote: 'like'
      }
    });
  } catch (error) {
    next(error);
  }
});

// 取消点赞评论
router.delete('/:id/like', auth, async (req, res, next) => {
  try {
    const commentId = parseInt(req.params.id);
    const userId = req.userId;

    const comment = await Comment.findByPk(commentId);
    if (!comment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在'
      });
    }

    // 查找并删除点赞记录
    const existingVote = await CommentVote.findOne({
      where: { userId, commentId, voteType: 'like' }
    });

    if (existingVote) {
      await existingVote.destroy();
      comment.likeCount = Math.max(0, comment.likeCount - 1);
      await comment.save();
    }

    res.json({
      code: 200,
      message: '取消点赞成功',
      data: { 
        likeCount: comment.likeCount, 
        dislikeCount: comment.dislikeCount,
        userVote: null
      }
    });
  } catch (error) {
    next(error);
  }
});

// 踩评论
router.post('/:id/dislike', auth, async (req, res, next) => {
  try {
    const commentId = parseInt(req.params.id);
    const userId = req.userId;

    const comment = await Comment.findByPk(commentId);
    if (!comment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在'
      });
    }

    // 检查用户是否已经投过票
    const existingVote = await CommentVote.findOne({
      where: { userId, commentId }
    });

    if (existingVote) {
      if (existingVote.voteType === 'dislike') {
        // 已经踩过了
        return res.json({
          code: 200,
          message: '已经踩过了',
          data: { 
            likeCount: comment.likeCount, 
            dislikeCount: comment.dislikeCount,
            userVote: 'dislike'
          }
        });
      } else {
        // 之前是赞，现在改为踩
        existingVote.voteType = 'dislike';
        await existingVote.save();
        
        comment.dislikeCount += 1;
        comment.likeCount = Math.max(0, comment.likeCount - 1);
        await comment.save();
      }
    } else {
      // 新增踩
      await CommentVote.create({ userId, commentId, voteType: 'dislike' });
      comment.dislikeCount += 1;
      await comment.save();
    }

    res.json({
      code: 200,
      message: '踩成功',
      data: { 
        likeCount: comment.likeCount, 
        dislikeCount: comment.dislikeCount,
        userVote: 'dislike'
      }
    });
  } catch (error) {
    next(error);
  }
});

// 取消踩评论
router.delete('/:id/dislike', auth, async (req, res, next) => {
  try {
    const commentId = parseInt(req.params.id);
    const userId = req.userId;

    const comment = await Comment.findByPk(commentId);
    if (!comment) {
      return res.status(404).json({
        code: 404,
        message: '评论不存在'
      });
    }

    // 查找并删除踩记录
    const existingVote = await CommentVote.findOne({
      where: { userId, commentId, voteType: 'dislike' }
    });

    if (existingVote) {
      await existingVote.destroy();
      comment.dislikeCount = Math.max(0, comment.dislikeCount - 1);
      await comment.save();
    }

    res.json({
      code: 200,
      message: '取消踩成功',
      data: { 
        likeCount: comment.likeCount, 
        dislikeCount: comment.dislikeCount,
        userVote: null
      }
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
