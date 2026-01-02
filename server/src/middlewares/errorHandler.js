// 全局错误处理中间件
const errorHandler = (err, req, res, next) => {
  console.error('错误:', err);

  // Sequelize 验证错误
  if (err.name === 'SequelizeValidationError') {
    return res.status(400).json({
      code: 400,
      message: '数据验证失败',
      errors: err.errors.map(e => ({
        field: e.path,
        message: e.message
      }))
    });
  }

  // Sequelize 唯一约束错误
  if (err.name === 'SequelizeUniqueConstraintError') {
    return res.status(400).json({
      code: 400,
      message: '数据已存在',
      errors: err.errors.map(e => ({
        field: e.path,
        message: e.message
      }))
    });
  }

  // express-validator 错误
  if (err.array && typeof err.array === 'function') {
    return res.status(400).json({
      code: 400,
      message: '参数验证失败',
      errors: err.array()
    });
  }

  // 自定义业务错误
  if (err.statusCode) {
    return res.status(err.statusCode).json({
      code: err.statusCode,
      message: err.message
    });
  }

  // 默认服务器错误
  res.status(500).json({
    code: 500,
    message: process.env.NODE_ENV === 'development' 
      ? err.message 
      : '服务器内部错误'
  });
};

module.exports = errorHandler;
