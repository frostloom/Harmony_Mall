# 好物商城品牌标志

2026年12月9日按用户要求，将应用的可见名称统一为“好物商城”，重新设计应用图标与页面标志。

当前标志以暖白“好”字为主体，搭配橙色渐变圆角底、小星芒和微笑弧线。小尺寸首先识别字形，减少旧购物袋橙瓣图案的细碎细节。品牌组合文案为“好物好价，刚刚好”。

## 当前资源

- `haowu-app-icon.svg`：1024 × 1024 矢量母版，“好”字已转路径，运行时不依赖字体。
- `haowu-app-icon.png`：1024 × 1024 图标导出。
- `haowu-brand-preview.png`：完整字标、配色与小尺寸展示板。
- `entry/src/main/resources/base/media/haowu_brand_mark.svg`：应用内标志。
- `AppScope/resources/base/media/app_icon.png`、`entry/src/main/resources/base/media/icon.png`、`ic_mall_logo.png`：内容一致的512 × 512图标，覆盖桌面、系统启动窗和旧资源别名。
- `orange_brand_mark.svg` 保留资源名兼容，但内容已同步为新标志；当前页面使用 `haowu_brand_mark`。

字形基于本机 Microsoft YaHei Bold，字形轮廓已转为路径；其余图形由 SVG 路径与渐变绘制。预览板使用本机微软雅黑排字。现有业务功能图标继续复用原 SVG 系统，相关授权见 `../Lucide-LICENSE.txt`。

![好物商城品牌预览](haowu-brand-preview.png)

## 历史稿

`orange-app-icon.svg/.png`、`orange-logo-preview.svg/.png` 是此前的购物袋、橙瓣与叶片试稿，保留为历史设计记录。它们不代表当前安装包的图标。实际动画、页面比例和系统图标显示需在用户启动模拟器并重新运行 `entry` 后验收。
