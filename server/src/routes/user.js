const express = require('express');
const { body, validationResult } = require('express-validator');
const { User } = require('../models');
const { auth } = require('../middlewares/auth');

const router = express.Router();

// 获取用户信息
router.get('/profile', auth, async (req, res) => {
  res.json({
    code: 200,
    data: req.user.toSafeObject()
  });
});

// 更新用户信息
router.put('/profile', auth, [
  body('nickname').optional().trim().isLength({ max: 50 }),
  body('phone').optional().trim(),
  body('email').optional().trim().custom((value) => {
    // 允许空字符串（清空邮箱）或有效的邮箱格式
    if (value === '' || value === undefined) return true;
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(value)) {
      throw new Error('邮箱格式不正确');
    }
    return true;
  }),
  body('gender').optional().trim(),
  body('birthday').optional().trim(),
  body('location').optional().trim().isLength({ max: 100 }),
  body('bio').optional().trim().isLength({ max: 500 })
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

    const allowedFields = ['nickname', 'phone', 'email', 'gender', 'birthday', 'location', 'bio', 'avatar'];
    const updates = {};
    
    allowedFields.forEach(field => {
      if (req.body[field] !== undefined) {
        updates[field] = req.body[field];
      }
    });

    await req.user.update(updates);

    res.json({
      code: 200,
      message: '更新成功',
      data: req.user.toSafeObject()
    });
  } catch (error) {
    next(error);
  }
});

// 修改密码
router.put('/password', auth, [
  body('oldPassword').notEmpty().withMessage('原密码不能为空'),
  body('newPassword').isLength({ min: 6 }).withMessage('新密码长度至少6个字符')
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

    const { oldPassword, newPassword } = req.body;

    // 验证原密码
    const isValid = await req.user.validatePassword(oldPassword);
    if (!isValid) {
      return res.status(400).json({
        code: 400,
        message: '原密码错误'
      });
    }

    // 更新密码
    req.user.password = newPassword;
    await req.user.save();

    res.json({
      code: 200,
      message: '密码修改成功'
    });
  } catch (error) {
    next(error);
  }
});

// 根据用户名获取其他用户信息（公开信息）
router.get('/:username', async (req, res, next) => {
  try {
    console.log(`[User] GET /:username - Looking up username="${req.params.username}"`);
    
    const user = await User.findOne({ 
      where: { username: req.params.username },
      attributes: ['id', 'username', 'nickname', 'avatar', 'bio', 'gender', 'birthday', 'location', 'email', 'phone']
    });

    if (!user) {
      console.log(`[User] User not found: ${req.params.username}`);
      return res.status(404).json({
        code: 404,
        message: '用户不存在'
      });
    }

    console.log(`[User] Found user: id=${user.id}, username=${user.username}`);
    res.json({
      code: 200,
      data: user
    });
  } catch (error) {
    console.error(`[User] Error looking up user:`, error.message);
    next(error);
  }
});

module.exports = router;
