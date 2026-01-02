const express = require('express');
const { body, validationResult } = require('express-validator');
const { Message, User } = require('../models');
const { Op } = require('sequelize');
const sequelize = require('../config/database');
const { auth } = require('../middlewares/auth');
const { v4: uuidv4 } = require('uuid');

const router = express.Router();

// 获取会话列表（根据用户拥有的消息动态生成）
router.get('/conversations', auth, async (req, res, next) => {
  try {
    // 查询当前用户拥有的所有消息，按对方用户分组
    const conversations = await Message.findAll({
      where: { ownerId: req.userId },
      attributes: [
        'otherUserId',
        [sequelize.fn('MAX', sequelize.col('created_at')), 'lastMessageTime'],
        [sequelize.fn('COUNT', sequelize.col('id')), 'messageCount']
      ],
      group: ['otherUserId'],
      order: [[sequelize.fn('MAX', sequelize.col('created_at')), 'DESC']],
      raw: true
    });

    const result = [];
    for (const conv of conversations) {
      // 获取对方用户信息
      const otherUser = await User.findByPk(conv.otherUserId, {
        attributes: ['id', 'username', 'nickname', 'avatar']
      });

      if (!otherUser) continue;

      // 获取最后一条消息内容
      const lastMessage = await Message.findOne({
        where: {
          ownerId: req.userId,
          otherUserId: conv.otherUserId
        },
        order: [['createdAt', 'DESC']]
      });

      // 未读消息数
      const unreadCount = await Message.count({
        where: {
          ownerId: req.userId,
          otherUserId: conv.otherUserId,
          receiverId: req.userId,
          isRead: false
        }
      });

      result.push({
        id: conv.otherUserId, // 使用对方用户ID作为会话ID
        otherUser,
        lastMessage: lastMessage ? lastMessage.content.substring(0, 100) : '',
        lastMessageTime: conv.lastMessageTime,
        unreadCount
      });
    }

    res.json({
      code: 200,
      data: result
    });
  } catch (error) {
    next(error);
  }
});

// 获取与某用户的消息列表
router.get('/with/:userId', auth, async (req, res, next) => {
  try {
    const otherUserId = parseInt(req.params.userId);
    const { page = 1, pageSize = 50 } = req.query;

    // 获取当前用户拥有的与对方的消息
    const { count, rows } = await Message.findAndCountAll({
      where: {
        ownerId: req.userId,
        otherUserId: otherUserId
      },
      include: [{
        model: User,
        as: 'sender',
        attributes: ['id', 'username', 'nickname', 'avatar']
      }],
      order: [['createdAt', 'DESC']],
      limit: parseInt(pageSize),
      offset: (parseInt(page) - 1) * parseInt(pageSize)
    });

    // 标记消息为已读
    await Message.update(
      { isRead: true },
      {
        where: {
          ownerId: req.userId,
          otherUserId: otherUserId,
          receiverId: req.userId,
          isRead: false
        }
      }
    );

    res.json({
      code: 200,
      data: {
        list: rows.reverse(), // 按时间正序返回
        total: count,
        page: parseInt(page),
        pageSize: parseInt(pageSize)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 发送消息
router.post('/send', auth, [
  body('receiverId').isInt().withMessage('接收者ID必须为整数'),
  body('content').notEmpty().withMessage('消息内容不能为空')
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

    const { receiverId, content, type = 'text' } = req.body;

    // 检查接收者是否存在
    const receiver = await User.findByPk(receiverId);
    if (!receiver) {
      return res.status(404).json({
        code: 404,
        message: '接收者不存在'
      });
    }

    // 生成消息组ID（同一条消息的两条记录共享）
    const messageGroupId = uuidv4();

    // 创建发送者的消息记录
    const senderMessage = await Message.create({
      ownerId: req.userId,
      otherUserId: receiverId,
      messageGroupId,
      senderId: req.userId,
      receiverId,
      content,
      type,
      isRead: true // 发送者自己的消息默认已读
    });

    // 创建接收者的消息记录
    await Message.create({
      ownerId: receiverId,
      otherUserId: req.userId,
      messageGroupId,
      senderId: req.userId,
      receiverId,
      content,
      type,
      isRead: false
    });

    // 返回带发送者信息的消息
    const messageWithSender = await Message.findByPk(senderMessage.id, {
      include: [{
        model: User,
        as: 'sender',
        attributes: ['id', 'username', 'nickname', 'avatar']
      }]
    });

    res.status(201).json({
      code: 200,
      message: '发送成功',
      data: messageWithSender
    });
  } catch (error) {
    next(error);
  }
});

// 获取未读消息数量 (新路由)
router.get('/unread/count', auth, async (req, res, next) => {
  try {
    const count = await Message.count({
      where: {
        ownerId: req.userId,
        receiverId: req.userId,
        isRead: false
      }
    });

    res.json({
      code: 200,
      data: { count }
    });
  } catch (error) {
    next(error);
  }
});

// 获取未读消息数量 (兼容旧路由)
router.get('/unread-count', auth, async (req, res, next) => {
  try {
    const count = await Message.count({
      where: {
        ownerId: req.userId,
        receiverId: req.userId,
        isRead: false
      }
    });

    res.json({
      code: 200,
      data: { count }
    });
  } catch (error) {
    next(error);
  }
});

// 标记消息为已读
router.put('/read/:otherUserId', auth, async (req, res, next) => {
  try {
    await Message.update(
      { isRead: true },
      {
        where: {
          ownerId: req.userId,
          otherUserId: parseInt(req.params.otherUserId),
          receiverId: req.userId,
          isRead: false
        }
      }
    );

    res.json({
      code: 200,
      message: '已标记为已读'
    });
  } catch (error) {
    next(error);
  }
});

// 删除会话（直接删除当前用户拥有的所有消息）
router.delete('/conversations/:otherUserId', auth, async (req, res, next) => {
  try {
    const otherUserId = parseInt(req.params.otherUserId);
    
    // 直接删除当前用户拥有的与对方的所有消息
    const deletedCount = await Message.destroy({
      where: {
        ownerId: req.userId,
        otherUserId: otherUserId
      }
    });

    res.json({
      code: 200,
      message: '会话删除成功',
      data: { deletedCount }
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
