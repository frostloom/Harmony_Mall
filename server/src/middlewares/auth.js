const jwt = require('jsonwebtoken');
const { User } = require('../models');

// JWT 认证中间件
const auth = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      console.log('Auth failed: No token provided. Path:', req.path);
      return res.status(401).json({
        code: 401,
        message: '未提供认证令牌'
      });
    }

    const token = authHeader.split(' ')[1];
    
    try {
      const decoded = jwt.verify(token, process.env.JWT_SECRET);
      
      // 查找用户
      const user = await User.findByPk(decoded.userId);
      
      if (!user) {
        console.log('Auth failed: User not found. UserId:', decoded.userId);
        return res.status(401).json({
          code: 401,
          message: '用户不存在'
        });
      }

      // 将用户信息附加到请求对象
      req.user = user;
      req.userId = user.id;
      
      next();
    } catch (err) {
      console.log('Auth failed: Token error -', err.message);
      if (err.name === 'TokenExpiredError') {
        return res.status(401).json({
          code: 401,
          message: '令牌已过期'
        });
      }
      return res.status(401).json({
        code: 401,
        message: '无效的令牌'
      });
    }
  } catch (error) {
    next(error);
  }
};

// 可选认证中间件（不强制要求登录）
const optionalAuth = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    
    if (authHeader && authHeader.startsWith('Bearer ')) {
      const token = authHeader.split(' ')[1];
      
      try {
        const decoded = jwt.verify(token, process.env.JWT_SECRET);
        const user = await User.findByPk(decoded.userId);
        
        if (user) {
          req.user = user;
          req.userId = user.id;
        }
      } catch (err) {
        // 忽略令牌错误，继续处理请求
      }
    }
    
    next();
  } catch (error) {
    next(error);
  }
};

module.exports = { auth, optionalAuth };
