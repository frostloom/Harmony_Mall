const express = require('express');
const { body, validationResult } = require('express-validator');
const { Order, Coupon } = require('../models');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 生成订单号
function generateOrderNo() {
  const date = new Date();
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  const random = Math.floor(Math.random() * 1000000).toString().padStart(6, '0');
  return `${year}${month}${day}${random}`;
}

// 获取订单列表
router.get('/', auth, async (req, res, next) => {
  try {
    const { status, page = 1, pageSize = 20 } = req.query;
    
    const where = { userId: req.userId };
    if (status) {
      where.status = status;
    }

    const { count, rows } = await Order.findAndCountAll({
      where,
      order: [['createdAt', 'DESC']],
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

// 获取订单详情
router.get('/:id', auth, async (req, res, next) => {
  try {
    const order = await Order.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!order) {
      return res.status(404).json({
        code: 404,
        message: '订单不存在'
      });
    }

    res.json({
      code: 200,
      data: order
    });
  } catch (error) {
    next(error);
  }
});

// 创建订单
router.post('/', auth, [
  body('items').isArray({ min: 1 }).withMessage('订单商品不能为空'),
  body('totalAmount').isFloat({ min: 0 }).withMessage('总金额必须为正数'),
  body('paymentAmount').isFloat({ min: 0 }).withMessage('支付金额必须为正数')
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

    const { items, totalAmount, paymentAmount, discountAmount = 0, couponId, address, remark } = req.body;

    // 如果使用优惠券，验证优惠券属于当前用户
    // 注意：优惠券可能已经在 /coupons/:id/use 接口被标记为已使用
    // 所以这里只检查优惠券是否存在且属于当前用户，不再检查 isUsed 状态
    if (couponId) {
      const coupon = await Coupon.findOne({
        where: { id: couponId, userId: req.userId }
      });
      
      if (!coupon) {
        return res.status(400).json({
          code: 400,
          message: '优惠券不存在'
        });
      }

      // 检查是否过期
      if (new Date(coupon.expireTime) < new Date()) {
        return res.status(400).json({
          code: 400,
          message: '优惠券已过期'
        });
      }
      
      // 如果优惠券还没被使用（兼容旧的流程），在这里标记为已使用
      if (!coupon.isUsed) {
        await coupon.update({
          isUsed: true,
          usedTime: new Date()
        });
      }
    }

    // 创建订单
    const order = await Order.create({
      userId: req.userId,
      orderNo: generateOrderNo(),
      items,
      totalAmount,
      paymentAmount,
      discountAmount,
      couponId,
      address: address || '',
      remark: remark || '',
      status: 'pending'
    });

    // 更新优惠券的订单ID（如果使用了优惠券）
    if (couponId) {
      await Coupon.update(
        { usedOrderId: order.id },
        { where: { id: couponId } }
      );
    }

    res.status(201).json({
      code: 200,
      message: '订单创建成功',
      data: order
    });
  } catch (error) {
    next(error);
  }
});

// 支付订单
router.post('/:id/pay', auth, async (req, res, next) => {
  try {
    const order = await Order.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!order) {
      return res.status(404).json({
        code: 404,
        message: '订单不存在'
      });
    }

    if (order.status !== 'pending') {
      return res.status(400).json({
        code: 400,
        message: '订单状态不正确'
      });
    }

    // 模拟支付成功
    order.status = 'paid';
    order.paymentTime = new Date();
    await order.save();

    res.json({
      code: 200,
      message: '支付成功',
      data: order
    });
  } catch (error) {
    next(error);
  }
});

// 取消订单
router.post('/:id/cancel', auth, async (req, res, next) => {
  try {
    const order = await Order.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!order) {
      return res.status(404).json({
        code: 404,
        message: '订单不存在'
      });
    }

    // 允许取消待支付和已支付的订单（已发货和已完成的不能取消）
    if (order.status !== 'pending' && order.status !== 'paid') {
      return res.status(400).json({
        code: 400,
        message: '只能取消待支付或已支付的订单'
      });
    }

    // 如果使用了优惠券，退还优惠券
    if (order.couponId) {
      await Coupon.update(
        { 
          isUsed: false, 
          usedTime: null,
          usedOrderId: null
        },
        { where: { id: order.couponId } }
      );
    }

    order.status = 'cancelled';
    await order.save();

    res.json({
      code: 200,
      message: '订单已取消',
      data: order
    });
  } catch (error) {
    next(error);
  }
});

// 删除订单
router.delete('/:id', auth, async (req, res, next) => {
  try {
    const order = await Order.findOne({
      where: { id: req.params.id, userId: req.userId }
    });

    if (!order) {
      return res.status(404).json({
        code: 404,
        message: '订单不存在'
      });
    }

    // 只能删除已完成或已取消的订单
    if (!['completed', 'cancelled'].includes(order.status)) {
      return res.status(400).json({
        code: 400,
        message: '只能删除已完成或已取消的订单'
      });
    }

    await order.destroy();

    res.json({
      code: 200,
      message: '订单已删除'
    });
  } catch (error) {
    next(error);
  }
});

// 同步订单（批量导入历史订单）
router.post('/sync', auth, [
  body('orders').isArray().withMessage('orders必须为数组')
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

    const { orders } = req.body;

    for (const orderData of orders) {
      // 检查订单号是否已存在
      const existing = await Order.findOne({
        where: { orderNo: orderData.orderNo || orderData.id }
      });

      if (!existing) {
        await Order.create({
          userId: req.userId,
          orderNo: orderData.orderNo || orderData.id || generateOrderNo(),
          items: orderData.items || [],
          totalAmount: orderData.totalAmount || orderData.total_price || 0,
          paymentAmount: orderData.paymentAmount || orderData.actual_price || 0,
          discountAmount: orderData.discountAmount || 0,
          status: orderData.status || 'completed',
          address: orderData.address || '',
          remark: orderData.remark || '',
          createdAt: orderData.createdAt || orderData.create_time || new Date()
        });
      }
    }

    res.json({
      code: 200,
      message: '同步成功'
    });
  } catch (error) {
    next(error);
  }
});

module.exports = router;
