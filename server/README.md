# HMstore 后端服务器

这是 HMstore 鸿蒙商城应用的后端服务器，提供用户认证、购物车、订单、优惠券等 API 服务。

## 技术栈

- **Node.js** - 运行时环境
- **Express** - Web 框架
- **Sequelize** - ORM 框架
- **SQLite** - 数据库
- **JWT** - 用户认证

## 快速开始

### 1. 安装依赖

```bash
cd server
npm install
```

### 2. 配置环境变量

在 `server/` 目录创建本地 `.env` 文件，再填写自己的服务配置。

```bash
# 服务器配置
PORT=3000
HOST=0.0.0.0

# JWT 配置（生产环境请修改为复杂的随机字符串）
JWT_SECRET=replace-with-a-unique-secret
JWT_EXPIRES_IN=7d

# 数据库配置
DB_PATH=./data/hmstore.db

# 环境
NODE_ENV=development
```

### 3. 启动服务器

开发模式（自动重启）：
```bash
npm run dev
```

生产模式：
```bash
npm start
```

服务器默认运行在 `http://0.0.0.0:3000`

## API 文档

### 认证相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| POST | /api/auth/register | 用户注册 | 否 |
| POST | /api/auth/login | 用户登录 | 否 |
| GET | /api/auth/me | 获取当前用户 | 是 |
| POST | /api/auth/refresh | 刷新 token | 是 |

### 用户相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/user/profile | 获取用户资料 | 是 |
| PUT | /api/user/profile | 更新用户资料 | 是 |
| PUT | /api/user/password | 修改密码 | 是 |

### 购物车相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/cart | 获取购物车列表 | 是 |
| POST | /api/cart | 添加商品到购物车 | 是 |
| PUT | /api/cart/:id | 更新购物车商品 | 是 |
| DELETE | /api/cart/:id | 删除购物车商品 | 是 |
| DELETE | /api/cart | 清空购物车 | 是 |
| POST | /api/cart/sync | 同步购物车 | 是 |

### 订单相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/orders | 获取订单列表 | 是 |
| GET | /api/orders/:id | 获取订单详情 | 是 |
| POST | /api/orders | 创建订单 | 是 |
| POST | /api/orders/:id/pay | 支付订单 | 是 |
| POST | /api/orders/:id/cancel | 取消订单 | 是 |
| DELETE | /api/orders/:id | 删除订单 | 是 |

### 优惠券相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/coupons | 获取优惠券列表 | 是 |
| GET | /api/coupons/count | 获取可用数量 | 是 |
| POST | /api/coupons/claim | 领取优惠券 | 是 |
| POST | /api/coupons/sync | 同步优惠券 | 是 |

### 收藏相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/favorites | 获取收藏列表 | 是 |
| POST | /api/favorites | 添加收藏 | 是 |
| DELETE | /api/favorites/:productId | 取消收藏 | 是 |
| GET | /api/favorites/check/:productId | 检查是否已收藏 | 是 |

### 关注相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/follows/following | 获取关注列表 | 是 |
| GET | /api/follows/followers | 获取粉丝列表 | 是 |
| POST | /api/follows/:userId | 关注用户 | 是 |
| DELETE | /api/follows/:userId | 取消关注 | 是 |

### 评论相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/comments/product/:productId | 获取商品评论 | 否 |
| POST | /api/comments | 发表评论 | 是 |
| POST | /api/comments/:id/reply | 回复评论 | 是 |
| DELETE | /api/comments/:id | 删除评论 | 是 |
| POST | /api/comments/:id/like | 点赞评论 | 是 |

### 消息相关

| 方法 | 路径 | 说明 | 认证 |
|------|------|------|------|
| GET | /api/messages/conversations | 获取会话列表 | 是 |
| GET | /api/messages/with/:userId | 获取与某用户的消息 | 是 |
| POST | /api/messages/send | 发送消息 | 是 |
| GET | /api/messages/unread/count | 获取未读数量 | 是 |

## 响应格式

所有 API 响应格式统一为：

```json
{
  "code": 200,
  "message": "操作成功",
  "data": { ... }
}
```

错误响应：

```json
{
  "code": 400,
  "message": "错误信息",
  "errors": [...]
}
```

## 认证方式

需要认证的接口，在请求头中添加：

```
Authorization: Bearer <token>
```

Token 通过登录或注册接口获取。

## 部署到云服务器

### 1. 上传代码

将 `server` 文件夹上传到云服务器。

### 2. 安装 Node.js

```bash
# Ubuntu/Debian
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# CentOS
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs
```

### 3. 安装依赖并启动

```bash
cd server
npm install --production
npm start
```

### 4. 使用 PM2 守护进程（推荐）

```bash
# 安装 PM2
npm install -g pm2

# 启动服务
pm2 start src/index.js --name hmstore-server

# 设置开机自启
pm2 startup
pm2 save
```

### 5. 配置防火墙

确保服务器防火墙开放 3000 端口（或你配置的端口）。

### 6. 配置前端

修改 `WaterFlow/entry/src/main/ets/common/constants/ServerConfig.ets`：

```typescript
// 启用服务器同步
export const SERVER_ENABLED: boolean = true;

// 修改为你的服务器地址
export const SERVER_BASE_URL: string = 'https://mall.example.com';
```

## 目录结构

```
server/
├── src/
│   ├── index.js          # 入口文件
│   ├── app.js            # Express 应用配置
│   ├── config/
│   │   └── database.js   # 数据库配置
│   ├── models/           # 数据模型
│   │   ├── index.js      # 模型导出和关联
│   │   ├── User.js
│   │   ├── Order.js
│   │   ├── Coupon.js
│   │   ├── CartItem.js
│   │   ├── Favorite.js
│   │   ├── Follow.js
│   │   ├── Comment.js
│   │   ├── Message.js
│   │   └── Footprint.js
│   ├── routes/           # API 路由
│   │   ├── auth.js
│   │   ├── user.js
│   │   ├── cart.js
│   │   ├── order.js
│   │   ├── coupon.js
│   │   ├── favorite.js
│   │   ├── follow.js
│   │   ├── comment.js
│   │   └── message.js
│   └── middlewares/      # 中间件
│       ├── auth.js
│       └── errorHandler.js
├── data/                 # 数据库文件（自动创建）
├── package.json
├── .env                  # 环境配置
└── README.md
```

## 注意事项

1. **生产环境** 请务必修改 `JWT_SECRET` 为复杂的随机字符串
2. **数据备份** 定期备份 `data/hmstore.db` 文件
3. **HTTPS** 生产环境建议使用 Nginx 反向代理并配置 SSL 证书
