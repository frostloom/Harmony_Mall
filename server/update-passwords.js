const crypto = require('crypto');
const sequelize = require('./src/config/database');
const { QueryTypes } = require('sequelize');

const hashPassword = (password, username) => {
  const salt = `HMstore_${username}_salt_2026`;
  return '$hashed$' + crypto.createHash('sha256').update(password + salt).digest('hex');
};

async function updatePasswords() {
  try {
    await sequelize.authenticate();
    console.log('Database connected.');

    // 获取所有用户
    const users = await sequelize.query('SELECT id, username FROM users', { type: QueryTypes.SELECT });
    
    for (const user of users) {
      // 密码 = 用户名
      const newHash = hashPassword(user.username, user.username);
      await sequelize.query('UPDATE users SET password = ? WHERE id = ?', {
        replacements: [newHash, user.id],
        type: QueryTypes.UPDATE
      });
      console.log(`Updated user: ${user.username} -> ${newHash.substring(0, 40)}...`);
    }

    console.log('All passwords updated!');
    process.exit(0);
  } catch (error) {
    console.error('Error:', error);
    process.exit(1);
  }
}

updatePasswords();
