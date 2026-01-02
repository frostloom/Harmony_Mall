const { Sequelize } = require('sequelize');
const path = require('path');

const dbPath = path.join(__dirname, 'data', 'hmstore.db');
console.log('Database path:', dbPath);

const sequelize = new Sequelize({
  dialect: 'sqlite',
  storage: dbPath,
  logging: false
});

async function check() {
  try {
    // 查看所有表
    const tables = await sequelize.query(
      "SELECT name FROM sqlite_master WHERE type='table'",
      { type: 'SELECT' }
    );
    console.log('\n=== 数据库中的表 ===');
    tables.forEach(t => console.log(' -', t.name));
    
    // 查询 coupons
    console.log('\n=== Coupons 数据 ===');
    const coupons = await sequelize.query(
      "SELECT * FROM coupons",
      { type: 'SELECT' }
    );
    if (coupons.length === 0) {
      console.log('  (空)');
    } else {
      coupons.forEach(c => {
        console.log(`  id=${c.id}, userId=${c.user_id}, title=${c.title}, value=${c.value}, isUsed=${c.is_used}`);
      });
    }
    
    // 查询 favorites
    console.log('\n=== Favorites 数据 ===');
    const favorites = await sequelize.query(
      "SELECT * FROM favorites",
      { type: 'SELECT' }
    );
    if (favorites.length === 0) {
      console.log('  (空)');
    } else {
      favorites.forEach(f => {
        console.log(`  id=${f.id}, userId=${f.user_id}, productId=${f.product_id}, name=${f.product_name}`);
      });
    }
  } catch (e) {
    console.error('Error:', e.message);
  } finally {
    await sequelize.close();
  }
}

check();
