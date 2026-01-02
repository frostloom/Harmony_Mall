const express = require('express');
const { body, validationResult } = require('express-validator');
const { Coupon } = require('../models');
const { Op } = require('sequelize');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 获取优惠券列表
router.get('/', auth, async (req, res, next) => {
  try {
    const { status } = req.query; // all, available, used, expired

    const where = { userId: req.userId };
    
    if (status === 'available') {
      where.isUsed = false;
      where.expireTime = { [Op.gt]: new Date() };
    } else if (status === 'used') {
      where.isUsed = true;
    } else if (status === 'expired') {
      where.isUsed = false;
      where.expireTime = { [Op.lte]: new Date() };
    }

    const coupons = await Coupon.findAll({
      where,
      order: [['createdAt', 'DESC']]
    });

    res.json({
      code: 200,
      data: coupons
    });
  } catch (error) {
    next(error);
  }
});

// 获取可用优惠券数量
router.get('/count', auth, async (req, res, next) => {
  try {
    const count = await Coupon.count({
      where: {
        userId: req.userId,
        isUsed: false,
        expireTime: { [Op.gt]: new Date() }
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

// 领取优惠券
router.post('/claim', auth, [
  body('type').isIn(['discount', 'cash']).withMessage('优惠券类型不正确'),
  body('value').isFloat({ min: 0 }).withMessage('优惠券值必须为正数'),
  body('title').notEmpty().withMessage('优惠券标题不能为空'),
  body('expireDays').optional().isInt({ min: 1 }).withMessage('有效天数必须为正整数')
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

    const { type, value, title, description, minAmount = 0, maxDiscount = 0, expireDays = 30 } = req.body;

    // 计算过期时间
    const expireTime = new Date();
    expireTime.setDate(expireTime.getDate() + expireDays);

    const coupon = await Coupon.create({
      userId: req.userId,
      type,
      value,
      title,
      description: description || '',
      minAmount,
      maxDiscount,
      expireTime
    });

    res.status(201).json({
      code: 200,
      message: '领取成功',
      data: coupon
    });
  } catch (error) {
    next(error);
  }
});

// 同步优惠券（批量导入）
router.post('/sync', auth, [
  body('coupons').isArray().withMessage('coupons必须为数组')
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

    const { coupons } = req.body;

    // 清空当前用户优惠券
    await Coupon.destroy({ where: { userId: req.userId } });

    // 批量插入
    if (coupons.length > 0) {
      const couponRecords = coupons.map(c => ({
        userId: req.userId,
        type: c.type || 'cash',
        value: c.value || c.discount || 0,
        title: c.title || c.name || '优惠券',
        description: c.description || '',
        minAmount: c.minAmount || c.min_amount || 0,
        maxDiscount: c.maxDiscount || 0,
        expireTime: c.expireTime || c.expire_time || new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
        isUsed: c.isUsed || c.is_used || false
      }));

      await Coupon.bulkCreate(couponRecords);
    }

    const updatedCoupons = await Coupon.findAll({
      where: { userId: req.userId },
      order: [['createdAt', 'DESC']]
    });

    res.json({
      code: 200,
      message: '同步成功',
      data: updatedCoupons
    });
  } catch (error) {
    next(error);
  }
});

// 使用优惠券
router.post('/:id/use', auth, async (req, res, next) => {
  try {
    const couponId = parseInt(req.params.id);
    console.log('=== Coupon Use Request ===');
    console.log('Coupon ID:', couponId);
    console.log('User ID:', req.userId);
    
    const coupon = await Coupon.findOne({
      where: { 
        id: couponId, 
        userId: req.userId 
      }
    });

    if (!coupon) {
      console.log('Coupon not found');
      return res.status(404).json({
        code: 404,
        message: '优惠券不存在'
      });
    }

    console.log('Coupon found:', JSON.stringify({ id: coupon.id, isUsed: coupon.isUsed, expireTime: coupon.expireTime }));

    if (coupon.isUsed) {
      console.log('Coupon already used');
      return res.status(400).json({
        code: 400,
        message: '优惠券已被使用'
      });
    }

    if (new Date(coupon.expireTime) < new Date()) {
      console.log('Coupon expired');
      return res.status(400).json({
        code: 400,
        message: '优惠券已过期'
      });
    }

    // 标记为已使用
    await coupon.update({
      isUsed: true,
      usedTime: new Date()
    });

    console.log('Coupon used successfully, returning 200');
    res.json({
      code: 200,
      message: '优惠券使用成功',
      data: coupon
    });
  } catch (error) {
    console.error('Coupon use error:', error);
    next(error);
  }
});

module.exports = router;
