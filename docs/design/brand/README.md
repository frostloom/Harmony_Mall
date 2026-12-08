# 好物商城品牌标志

2026年12月9日用户指定使用所发的“黄色角色推橙色购物车”图片作为图标。当前桌面、系统启动窗、登录、首页、欢迎页、开屏活动及默认品牌头像统一使用该图，应用名称继续为“好物商城”。

原始图片为1357 × 1326像素。导出时仅清理四角空白区的黑色底和边缘描线，延续原浅色背景，上下补齐为方形，完整保留角色、购物车和原始比例；添加透明圆角后等比缩小。品牌组合文案仍为“好物好价，刚刚好”。

## 当前资源

- `haowu-user-source.png`：用户提供的原始图片，原样归档。
- `haowu-app-icon.png`：1024 × 1024 图标导出。
- `haowu-brand-preview.png`：完整字标与32／48／72／96px小尺寸展示板。
- `entry/src/main/resources/base/media/haowu_brand_mark.png`：应用内512 × 512标志。
- `AppScope/resources/base/media/app_icon.png`、`entry/src/main/resources/base/media/icon.png`、`ic_mall_logo.png`：内容一致的512 × 512图标，覆盖桌面、系统启动窗和旧资源别名。
- `orange_brand_mark.png` 保留原资源名兼容，内容同步为用户图；当前页面使用 `haowu_brand_mark`。两个同名旧 SVG 已移除，避免资源冲突。

上述五个运行时 PNG 内容一致。预览板使用本机微软雅黑排字。现有业务功能图标继续复用原 SVG 系统，相关授权见 `../Lucide-LICENSE.txt`。

![好物商城品牌预览](haowu-brand-preview.png)

## 历史稿

`haowu-letter-app-icon.svg` 是上一轮的“好”字、星芒和微笑弧线试稿；`orange-app-icon.svg/.png`、`orange-logo-preview.svg/.png` 是更早的购物袋、橙瓣与叶片试稿。它们保留为历史设计记录，不代表当前安装包的图标。当前图标是用户提供的位图，没有对应的矢量母版。

已检查导出预览、尺寸、透明边角和资源一致性。实际系统图标显示需在用户启动模拟器并重新运行 `entry` 后验收。
