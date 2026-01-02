const express = require('express');
const { body, validationResult } = require('express-validator');
const { Favorite } = require('../models');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 获取收藏列表
router.get('/', auth, async (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const offset = (page - 1) * limit;

    const { count, rows: favorites } = await Favorite.findAndCountAll({
      where: { userId: req.userId },
      order: [['createdAt', 'DESC']],
      limit,
      offset
    });

    res.json({
      code: 200,
      data: {
        list: favorites,
        total: count,
        page,
        limit,
        totalPages: Math.ceil(count / limit)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 添加收藏
router.post('/', auth, [
  body('productId').isInt().withMessage('商品ID必须为整数'),
  body('productName').notEmpty().withMessage('商品名称不能为空'),
  body('price').isFloat({ min: 0 }).withMessage('价格必须为正数')
], async (req, res, next) => {
  try {
    console.log('POST /favorites - Request body:', JSON.stringify(req.body));
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      console.log('POST /favorites - Validation errors:', JSON.stringify(errors.array()));
      return res.status(400).json({
        code: 400,
        message: '参数验证失败',
        errors: errors.array()
      });
    }

    const { productId, productName, productImage, price } = req.body;

    // 检查是否已收藏
    const existing = await Favorite.findOne({
      where: { userId: req.userId, productId }
    });

    if (existing) {
      return res.status(400).json({
        code: 400,
        message: '商品已收藏'
      });
    }

    const favorite = await Favorite.create({
      userId: req.userId,
      productId,
      productName,
      productImage: productImage || '',
      price
    });

    res.status(201).json({
      code: 200,
      message: '收藏成功',
      data: favorite
    });
  } catch (error) {
    next(error);
  }
});

// 取消收藏
router.delete('/:productId', auth, async (req, res, next) => {
  try {
    const result = await Favorite.destroy({
      where: { userId: req.userId, productId: req.params.productId }
    });

    if (result === 0) {
      return res.status(404).json({
        code: 404,
        message: '收藏不存在'
      });
    }

    res.json({
      code: 200,
      message: '取消收藏成功'
    });
  } catch (error) {
    next(error);
  }
});

// 检查是否已收藏
router.get('/check/:productId', auth, async (req, res, next) => {
  try {
    const favorite = await Favorite.findOne({
      where: { userId: req.userId, productId: req.params.productId }
    });

    res.json({
      code: 200,
      data: { isFavorited: !!favorite }
    });
  } catch (error) {
    next(error);
  }
});

// 获取指定用户的收藏列表（公开接口，用于查看他人主页）
router.get('/user/:userId', async (req, res, next) => {
  try {
    const targetUserId = parseInt(req.params.userId);
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    const offset = (page - 1) * limit;

    const { count, rows: favorites } = await Favorite.findAndCountAll({
      where: { userId: targetUserId },
      order: [['createdAt', 'DESC']],
      limit,
      offset
    });

    res.json({
      code: 200,
      data: {
        list: favorites,
        total: count,
        page,
        limit,
        totalPages: Math.ceil(count / limit)
      }
    });
  } catch (error) {
    next(error);
  }
});

// 同步收藏
router.post('/sync', auth, [
  body('favorites').isArray().withMessage('favorites必须为数组')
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

    const { favorites } = req.body;

    // 清空当前用户收藏
    await Favorite.destroy({ where: { userId: req.userId } });

    // 批量插入
    if (favorites.length > 0) {
      const records = favorites.map(f => ({
        userId: req.userId,
        productId: f.productId || f.id,
        productName: f.productName || f.name || '',
        productImage: f.productImage || f.image_url || '',
        price: f.price || 0
      }));

      await Favorite.bulkCreate(records);
    }

    const updated = await Favorite.findAll({
      where: { userId: req.userId },
      order: [['createdAt', 'DESC']]
    });

    res.json({
      code: 200,
      message: '同步成功',
      data: updated
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
