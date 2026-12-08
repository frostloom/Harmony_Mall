# HMstore 鸿蒙商城 · 橙白与大字关怀版

基于学长的 HarmonyOS ArkUI 商城工程迭代。当前加入四页首次使用引导、浏览偏好和大字关怀模式，并统一主要购物页面的浅色橙白主题。升级范围与验收说明见[本轮升级记录](docs/首次引导与关怀版升级.md)。

此前版本截图保存在 docs/screenshots/，不代表本轮引导及主题升级后的实际显示。

## 功能特性

- 四页欢迎引导：介绍、浏览模式、兴趣选择、开始体验；完成后不再重复显示
- 标准／大字关怀模式，首页与“我的”可随时调整本机偏好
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
2. 在设备管理器启动 WaterFlow_API20，选择该设备和 entry，点击绿色 Run 按钮构建安装并启动。
3. 首次进入先完成四页引导；已有登录状态会进入首页，否则注册本地演示账号后登录。
4. 首页“偏好”或“我的 → 浏览偏好／设置”可切换大字模式，也可重新查看欢迎介绍。

本机原设备目录为 D:/HarmonyOS/Emulator/instances。正常从设备管理器启动即可显示窗口，无需重装 SDK。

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

