const { Sequelize } = require('sequelize');
const path = require('path');
const fs = require('fs');

// 确保 data 目录存在
const dataDir = path.resolve(__dirname, '../../data');
if (!fs.existsSync(dataDir)) {
  fs.mkdirSync(dataDir, { recursive: true });
}

const dbPath = process.env.DB_PATH || './data/hmstore.db';
const absoluteDbPath = path.resolve(__dirname, '../..', dbPath);

const sequelize = new Sequelize({
  dialect: 'sqlite',
  storage: absoluteDbPath,
  logging: process.env.NODE_ENV === 'development' ? console.log : false,
  define: {
    timestamps: true,
    underscored: true, // 使用下划线命名
  }
});

module.exports = sequelize;
