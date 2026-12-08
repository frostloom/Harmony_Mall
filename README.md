# HMstore 鸿蒙商城 · 橙白局部改版

基于学长的 HarmonyOS ArkUI 商城工程迭代。本轮先试改首页、分类、搜索及商品卡片，其他业务页面保留原有风格。新 logo 单独设计，后续是否扩大迁移范围由用户看过效果后决定。

<img src='./screenshots/orange/home.png' width=240> <img src='./screenshots/orange/masonry-cards.png' width=240>

## 功能特性

- 🔐 用户系统（注册、登录、个人资料）
- 🛍️ 商品浏览（原生交错瀑布流、单列列表切换、9类商品与精选、搜索）
- ↕️ 下拉刷新、LazyForEach 按需渲染、每批8件加载与到底提示
- 🛒 购物车 & 📦 订单管理
- ❤️ 收藏 & 👥 关注系统
- 🎫 优惠券 & 💬 评论系统
- 📨 私信聊天 & 🤖 AI 客服

## 快速开始

### 本地运行

1. 用 DevEco Studio 打开项目根目录。
2. 连接鸿蒙设备或启动手机模拟器，然后点击 Run。
3. 首次进入时注册一个本地演示账号，再登录商城。

课程演示使用本地商品和订单数据。结算页提供模拟支付。

### 构建与检查

```powershell
./scripts/build.ps1
node scripts/check-coursework.cjs
```

构建脚本使用 DevEco 自带的 Node.js、JBR 和 SDK，默认安装目录为 `D:\DevEco Studio`，可通过 `-DevEcoHome` 指定。逻辑检查可用 `DEVECO_STUDIO_HOME` 环境变量指定工具链目录。模拟器使用 HarmonyOS API 20；真机安装需自行配置签名。

课程要求对照、设计流程、代码说明见[课程文档](docs/课程大作业设计分析与代码说明.md)，实际设备交互结论见[验收记录](docs/模拟器验收记录.md)。

### 自建服务器（可选）

如需本地搭建服务器，请参考 📖 [自建服务器配置教程](自建服务器配置教程.md)

## 环境要求

- HarmonyOS 5.0.5+
- DevEco Studio 6.0.0+
- Node.js 18.x+（仅自建服务器需要）

## 详细文档

- 📖 [中文完整文档](README_CN.md)
- 📁 [server文件夹说明](server文件夹说明.md)
- 🔧 [自建服务器配置教程](自建服务器配置教程.md)
- [本轮视觉试改范围](docs/橙白视觉迁移说明.md)
- [Logo 设计稿](docs/design/brand/orange-logo-preview.png)

## 许可证

本项目仅供学习交流使用。

## 原项目贡献者

原项目仓库 [WaterFlow](https://github.com/Harrisonls2004/WaterFlow)。

LHL、LJL、TJ、LXY

