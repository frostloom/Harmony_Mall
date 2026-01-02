const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });
const app = require('./app');
const { sequelize } = require('./models');

const PORT = process.env.PORT || 3000;
const HOST = process.env.HOST || '0.0.0.0';

// 数据库同步并启动服务器
// 使用 { force: false } 保留现有数据
// 如需重建数据库，删除 data/database.sqlite 文件并重启
sequelize.sync({ force: false })
  .then(() => {
    console.log('✅ 数据库同步完成');
    app.listen(PORT, HOST, () => {
      console.log(`🚀 服务器运行在 http://${HOST}:${PORT}`);
    });
  })
  .catch(err => {
    console.error('❌ 数据库同步失败:', err);
    process.exit(1);
  });
