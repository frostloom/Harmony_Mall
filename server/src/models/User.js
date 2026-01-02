const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const crypto = require('crypto');

// 使用用户名 + 固定密钥生成哈希
const hashPassword = (password, username) => {
  const salt = `HMstore_${username}_salt_2026`;
  return crypto.createHash('sha256').update(password + salt).digest('hex');
};

const User = sequelize.define('User', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  username: {
    type: DataTypes.STRING(50),
    allowNull: false,
    unique: true
  },
  password: {
    type: DataTypes.STRING(100),
    allowNull: false
  },
  nickname: {
    type: DataTypes.STRING(50),
    defaultValue: ''
  },
  avatar: {
    type: DataTypes.STRING(255),
    defaultValue: ''
  },
  phone: {
    type: DataTypes.STRING(20),
    defaultValue: ''
  },
  email: {
    type: DataTypes.STRING(100),
    defaultValue: ''
  },
  gender: {
    type: DataTypes.STRING(10),
    defaultValue: ''
  },
  birthday: {
    type: DataTypes.STRING(20),
    defaultValue: ''
  },
  location: {
    type: DataTypes.STRING(100),
    defaultValue: ''
  },
  bio: {
    type: DataTypes.STRING(500),
    defaultValue: ''
  },
  isVip: {
    type: DataTypes.BOOLEAN,
    defaultValue: false
  }
}, {
  tableName: 'users',
  hooks: {
    beforeCreate: async (user) => {
      if (user.password && !user.password.startsWith('$hashed$')) {
        user.password = '$hashed$' + hashPassword(user.password, user.username);
      }
    },
    beforeUpdate: async (user) => {
      if (user.changed('password') && !user.password.startsWith('$hashed$')) {
        user.password = '$hashed$' + hashPassword(user.password, user.username);
      }
    }
  }
});

// 验证密码
User.prototype.validatePassword = function(password) {
  const hashedInput = '$hashed$' + hashPassword(password, this.username);
  return this.password === hashedInput;
};

// 返回安全的用户信息（不含密码）
User.prototype.toSafeObject = function() {
  const { password, ...safeUser } = this.toJSON();
  return safeUser;
};

module.exports = User;
