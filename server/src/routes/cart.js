const express = require('express');
const { body, validationResult } = require('express-validator');
const { CartItem } = require('../models');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 获取购物车列表
router.get('/', auth, async (req, res, next) => {
  try {
    const items = await CartItem.findAll({
      where: { userId: req.userId },
      order: [['createdAt', 'DESC']]
    });

    res.json({
      code: 200,
      data: items
    });
  } catch (error) {
    next(error);
  }
});

// 添加商品到购物车
router.post('/', auth, [
  body('productId').isInt().withMessage('商品ID必须为整数'),
  body('productName').notEmpty().withMessage('商品名称不能为空'),
  body('price').isFloat({ min: 0 }).withMessage('价格必须为正数'),
  body('quantity').optional().isInt({ min: 1 }).withMessage('数量必须为正整数')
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

    const { productId, productName, productImage, price, originalPrice, quantity = 1, specs } = req.body;

    // 检查是否已存在
    let cartItem = await CartItem.findOne({
      where: { userId: req.userId, productId }
    });

    if (cartItem) {
      // 更新数量
      cartItem.quantity += quantity;
      await cartItem.save();
    } else {
      // 创建新条目
      cartItem = await CartItem.create({
        userId: req.userId,
        productId,
        productName,
        productImage: productImage || '',
        price,
        originalPrice: originalPrice || price,
        quantity,
        specs: specs || ''
      });
    }

    res.json({
      code: 200,
      message: '添加成功',
      data: cartItem
    });
  } catch (error) {
    next(error);
  }
});

// 更新购物车商品
router.put('/:id', auth, [
  body('quantity').optional().isInt({ min: 1 }).withMessage('数量必须为正整数'),
  body('isSelected').optional().isBoolean()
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

    const cartItem = await CartItem.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!cartItem) {
      return res.status(404).json({
        code: 404,
        message: '购物车商品不存在'
      });
    }

    const { quantity, isSelected } = req.body;
    
    if (quantity !== undefined) {
      cartItem.quantity = quantity;
    }
    if (isSelected !== undefined) {
      cartItem.isSelected = isSelected;
    }

    await cartItem.save();

    res.json({
      code: 200,
      message: '更新成功',
      data: cartItem
    });
  } catch (error) {
    next(error);
  }
});

// 删除购物车商品
router.delete('/:id', auth, async (req, res, next) => {
  try {
    const result = await CartItem.destroy({
      where: { id: req.params.id, userId: req.userId }
    });

    if (result === 0) {
      return res.status(404).json({
        code: 404,
        message: '购物车商品不存在'
      });
    }

    res.json({
      code: 200,
      message: '删除成功'
    });
  } catch (error) {
    next(error);
  }
});

// 清空购物车
router.delete('/', auth, async (req, res, next) => {
  try {
    await CartItem.destroy({
      where: { userId: req.userId }
    });

    res.json({
      code: 200,
      message: '清空成功'
    });
  } catch (error) {
    next(error);
  }
});

// 批量更新选中状态
router.put('/batch/select', auth, [
  body('ids').isArray().withMessage('ids必须为数组'),
  body('isSelected').isBoolean().withMessage('isSelected必须为布尔值')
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

    const { ids, isSelected } = req.body;

    await CartItem.update(
      { isSelected },
      { where: { id: ids, userId: req.userId } }
    );

    res.json({
      code: 200,
      message: '更新成功'
    });
  } catch (error) {
    next(error);
  }
});

// 同步购物车（批量操作）
router.post('/sync', auth, [
  body('items').isArray().withMessage('items必须为数组')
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

    const { items } = req.body;

    // 清空当前用户购物车
    await CartItem.destroy({ where: { userId: req.userId } });

    // 批量插入新数据
    if (items.length > 0) {
      const cartItems = items.map(item => ({
        userId: req.userId,
        productId: item.productId,
        productName: item.productName || item.name || '',
        productImage: item.productImage || item.image_url || '',
        price: item.price || 0,
        originalPrice: item.originalPrice || item.price || 0,
        quantity: item.quantity || 1,
        isSelected: item.isSelected !== undefined ? item.isSelected : true,
        specs: item.specs || ''
      }));

      await CartItem.bulkCreate(cartItems);
    }

    // 返回更新后的购物车
    const updatedItems = await CartItem.findAll({
      where: { userId: req.userId },
      order: [['createdAt', 'DESC']]
    });

    res.json({
      code: 200,
      message: '同步成功',
      data: updatedItems
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
