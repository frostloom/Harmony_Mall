/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * You may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { IProductItem } from './ProductItem';

const classifyTitle: Resource[] = [
  $r('app.string.title_bar_homepage'),
  $r('app.string.title_bar_phone'),
  $r('app.string.title_bar_computer'),
  $r('app.string.title_bar_foods'),
  $r('app.string.title_bar_men_wear'),
  $r('app.string.title_bar_fresh'),
  $r('app.string.title_bar_furniture_kitchenware')
];

const swiperImage: Resource[] = [
  $r('app.media.ic_home_appliances_special'),
  $r('app.media.ic_coupons'),
  $r('app.media.ic_internal_purchase_price')
];

const waterFlowData: IProductItem[] = [
  // 旧版商品（优先）
  {
    id: 'product_001',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'HUAWEI Mate 50E',
    discount: '',
    price: '¥3988',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: 'HUAWEI Mate 50E 搭载超光变XMAGE影像系统，物理光圈十档可调。鸿蒙操作系统3.0，流畅体验更进一步。经典设计，致敬经典。',
    colors: ['冰霜银', '曜金黑', '流光紫'],
    capacities: ['8GB+128GB', '8GB+256GB']
  },
  {
    id: 'product_002',
    image_url: $r('app.media.ic_holder_xs2'),
    name: 'HUAWEI Mate Xs 2 折叠屏手机',
    discount: '',
    price: '¥9999',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    description: '超轻薄折叠设计，展开即是沉浸大屏。双旋鹰翼铰链，平整无痕。镜像智拍，所见即所得。4880mAh大电池，续航无忧。',
    colors: ['雅黑', '锦白', '霜紫'],
    capacities: ['8GB+256GB', '8GB+512GB', '12GB+512GB']
  },
  {
    id: 'product_003',
    image_url: $r('app.media.ic_holder_computer'),
    name: 'HUAWEI MateBook 14 2023 笔记本电脑',
    discount: '限时省200',
    price: '¥5499',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2,
    description: '2K触控全面屏，护眼更舒适。第13代英特尔酷睿处理器，性能强劲。超级终端，多设备协同办公。轻薄金属机身，便携出行。',
    colors: ['深空灰', '皓月银'],
    capacities: ['i5/16GB/512GB', 'i5/16GB/1TB', 'i7/16GB/1TB']
  },
  {
    id: 'product_004',
    image_url: $r('app.media.ic_holder_mouse'),
    name: 'HUAWEI 蓝牙鼠标 (第二代)',
    discount: '限时省20',
    price: '¥179',
    promotion: '',
    bonus_points: '',
    categoryId: 2,
    description: '靠近发现，一键连接。多设备切换，高效办公。人体工学设计，握感舒适。高精度传感器，适用多种表面。',
    colors: ['深空灰', '锦白', '樱语粉'],
    capacities: ['官方标配']
  },
  {
    id: 'product_005',
    image_url: $r('app.media.ic_holder_pad'),
    name: 'HUAWEI MatePad Pro 11英寸',
    discount: '',
    price: '¥3499',
    promotion: '',
    bonus_points: '',
    categoryId: 2,
    description: '120Hz OLED全面屏，色彩真实。轻薄机身，随身携带。PC级应用引擎，生产力拉满。搭配M-Pencil，绘图笔记更流畅。',
    colors: ['曜金黑', '星河蓝', '晶钻白', '锦白'],
    capacities: ['8GB+128GB', '8GB+256GB', '12GB+256GB']
  },
  {
    id: 'product_006',
    image_url: $r('app.media.ic_holder_mate50'),
    name: 'HUAWEI Mate 50',
    discount: '',
    price: '¥4999',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: '北斗卫星消息，无信号也能求救。昆仑玻璃，耐摔提升10倍。超光变XMAGE影像，夜景更清晰。IP68级防尘抗水。',
    colors: ['冰霜银', '曜金黑', '流光紫', '昆仑破晓', '昆仑霞光'],
    capacities: ['8GB+128GB', '8GB+256GB', '8GB+512GB']
  },
  {
    id: 'product_007',
    image_url: $r('app.media.ic_holder_60pro'),
    name: 'HUAWEI Mate 60 Pro',
    discount: '',
    price: '¥6999',
    promotion: '新品',
    bonus_points: '',
    categoryId: 1,
    description: '卫星通话，遥遥领先。玄武架构，超可靠。全焦段超清影像，随手一拍即大片。方舟引擎，丝滑流畅。',
    colors: ['雅川青', '白沙银', '南糯紫', '雅丹黑'],
    capacities: ['12GB+512GB', '12GB+1TB']
  },
  {
    id: 'product_008',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'HUAWEI Mate 50E (促销版)',
    discount: '',
    price: '¥3788',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: '促销装含官方保护壳。搭载超光变XMAGE影像系统，物理光圈十档可调。',
    colors: ['冰霜银', '曜金黑'],
    capacities: ['8GB+128GB']
  },
  {
    id: 'product_009',
    image_url: $r('app.media.ic_holder_xs2'),
    name: 'HUAWEI Mate Xs 2 典藏版',
    discount: '限时省500',
    price: '¥12999',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    description: '典藏版配备1TB大存储。超轻薄折叠设计，展开即是沉浸大屏。双旋鹰翼铰链，平整无痕。',
    colors: ['雅黑', '锦白', '霜紫'],
    capacities: ['12GB+512GB', '12GB+1TB']
  },
  {
    id: 'product_010',
    image_url: $r('app.media.ic_holder_computer'),
    name: 'HUAWEI MateStation X 一体机',
    discount: '限时省1000',
    price: '¥11999',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2,
    description: '4K+原色触控屏，视觉盛宴。极简几何设计，艺术感十足。强劲性能，专业创作无压力。',
    colors: ['深空灰', '皓月银'],
    capacities: ['i9/16GB/1TB', 'i9/32GB/1TB']
  },
  {
    id: 'product_011',
    image_url: $r('app.media.ic_holder_mouse'),
    name: 'HUAWEI 无线鼠标 GT',
    discount: '限时省50',
    price: '¥599',
    promotion: '限时',
    bonus_points: '赠送积分',
    categoryId: 2,
    description: '支持有线/2.4G/蓝牙三模连接。无线充电，超长续航。RGB灯效，游戏电竞更带感。',
    colors: ['曜石黑', '星云灰'],
    capacities: ['官方标配']
  },
  {
    id: 'product_012',
    image_url: $r('app.media.ic_holder_pad'),
    name: 'HUAWEI MatePad Air',
    discount: '限时省100',
    price: '¥2799',
    promotion: '',
    bonus_points: '赠送积分',
    categoryId: 2,
    description: '144Hz高刷全面屏，轻量级生产力工具。轻薄多彩，时尚之选。HarmonyOS 3.1，智慧体验。',
    colors: ['羽沙白', '星河蓝', '云锦白', '原野绿', '紫罗兰'],
    capacities: ['8GB+128GB', '8GB+256GB', '12GB+256GB']
  },
  {
    id: 'product_013',
    image_url: $r('app.media.ic_holder_mate50'),
    name: 'HUAWEI Mate 50 RS 保时捷设计',
    discount: '',
    price: '¥12999',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: '致敬经典超跑设计，陶瓷机身，温润如玉。超微距长焦摄像头，捕捉微观世界。双向北斗卫星消息。',
    colors: ['墨蓝瓷', '胭紫瓷'],
    capacities: ['12GB+512GB']
  },
  {
    id: 'product_014',
    image_url: $r('app.media.ic_holder_60pro'),
    name: 'HUAWEI Mate 60',
    discount: '',
    price: '¥5999',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    description: '灵犀通信，信号更强。超可靠玄武架构。全焦段超清影像。第二代昆仑玻璃。',
    colors: ['雅川青', '白沙银', '南糯紫', '雅丹黑'],
    capacities: ['12GB+256GB', '12GB+512GB', '12GB+1TB']
  },

  // 新增商品（排列在后）
  {
    id: 'product_015',
    image_url: $r('app.media.ic_holder_70plus'),
    name: 'HUAWEI/华为Pura70E 5G手机2025年新款智能游戏学生老人备用华为手机官方旗舰正品店官网70plus',
    discount: '',
    price: '¥1399',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    colors: ['曜金黑', '冰霜银'],
    capacities: ['8GB+128GB', '8GB+256GB']
  },
  {
    id: 'product_016',
    image_url: $r('app.media.ic_holder_mate80'),
    name: 'HUAWEI Mate 80 手机新品华为官方授权专卖新款huawei mate80系列）',
    discount: '',
    price: '¥5499',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    colors: ['曜金黑', '雅川青'],
    capacities: ['12GB+256GB', '12GB+512GB']
  },
  {
    id: 'product_017',
    image_url: $r('app.media.ic_holder_xiaoxin'),
    name: 'Lenovo/联想 小新 Pro16酷睿i5独显手提办公轻薄本笔记本电脑学生',
    discount: '限时省200',
    price: '¥2857.4',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2,
    colors: ['深空灰'],
    capacities: ['i5/16GB/512GB', 'i7/16GB/512GB']
  },
  {
    id: 'product_018',
    image_url: $r('app.media.ic_holder_huipu'),
    name: 'HP惠普 星book14/15 可选酷睿i7处理器男女生办公学习轻薄笔记本电脑惠普官方旗舰正品',
    discount: '限时省200',
    price: '¥2898',
    promotion: '',
    bonus_points: '',
    categoryId: 2,
    colors: ['皓月银', '星空蓝'],
    capacities: ['i5/16GB/512GB', 'i7/16GB/1TB']
  },
  {
    id: 'product_019',
    image_url: $r('app.media.ic_holder_huashuo'),
    name: '华硕天选6Pro 酷睿版5060 5070锐龙游戏本笔记本电脑',
    discount: '',
    price: '¥7199',
    promotion: '',
    bonus_points: '',
    categoryId: 2,
    colors: ['冰川蓝'],
    capacities: ['R7/16GB/512GB', 'R9/32GB/1TB']
  },
  {
    id: 'product_020',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'Huawei/华为 Pura X 折叠手机 官方正品鸿蒙系统5新款全网智能商务大屏',
    discount: '',
    price: '¥7599',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    colors: ['曜金黑', '冰霜银'],
    capacities: ['12GB+256GB', '12GB+512GB']
  },
  {
    id: 'product_021',
    image_url: $r('app.media.ic_holder_harmony'),
    name: 'Huawei/华为 Pura 80 Ultra 手机官方旗舰店官网正品鸿蒙智能手机北斗卫星智能手机',
    discount: '限时省200',
    price: '¥8699',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    colors: ['雅丹黑', '白沙银'],
    capacities: ['12GB+512GB', '12GB+1TB']
  },
  {
    id: 'product_022',
    image_url: $r('app.media.ic_holder_70X'),
    name: 'Huawei/华为畅享70X 活力版华为新款手机数码手机正品官方旗舰店',
    discount: '',
    price: '¥1099',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    colors: ['幻夜黑', '樱语粉'],
    capacities: ['8GB+128GB']
  },
  {
    id: 'product_023',
    image_url: $r('app.media.ic_holder_Pura80'),
    name: '自营 HUAWEI Pura 80 丝绒直屏红枫原色影像全新鸿蒙AI）',
    discount: '限时省200',
    price: '¥3868.56',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    colors: ['红枫', '墨蓝'],
    capacities: ['12GB+256GB', '12GB+512GB']
  },
  {
    id: 'product_024',
    image_url: $r('app.media.ic_holder_leishen'),
    name: 'THUNDEROBOT雷神ZERO18Pro【RTX5080】18英寸2025新品设计AI编程！',
    discount: '限时省200',
    price: '¥14999',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2,
    colors: ['星云灰'],
    capacities: ['i9/32GB/1TB+5080']
  },
  {
    id: 'product_025',
    image_url: $r('app.media.ic_holder_alien'),
    name: 'alienware 笔记本 x16外星人X17R1R2高端电竞游戏笔记本i7/3070',
    discount: '限时省200',
    price: '¥5939',
    promotion: '限时',
    bonus_points: '赠送积分',
    categoryId: 2,
    colors: ['冰川白'],
    capacities: ['i7/16GB/1TB+3070']
  },
  {
    id: 'product_026',
    image_url: $r('app.media.ic_holder_pad'),
    name: '华为智选WIKO Hi Matebook D 14 2025全新酷睿鸿蒙智选',
    discount: '限时省200',
    price: '¥4098.4',
    promotion: '',
    bonus_points: '赠送积分',
    categoryId: 2,
    colors: ['皓月银'],
    capacities: ['i5/16GB/512GB', 'i7/16GB/512GB']
  },
  {
    id: 'product_027',
    image_url: $r('app.media.ic_holder_mate50'),
    name: '华为Mate 50 \n8GB+256GB',
    discount: '',
    price: '¥5499',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    colors: ['曜金黑', '冰霜银'],
    capacities: ['8GB+256GB']
  },
  {
    id: 'product_028',
    image_url: $r('app.media.ic_holder_60pro'),
    name: '华为60 Pro',
    discount: '限时省200',
    price: '¥1299',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    colors: ['雅川青', '南糯紫'],
    capacities: ['12GB+256GB']
  },
  {
    id: 'product_029',
    image_url: $r('app.media.ic_holder_bread'),
    name: '碧翠园全麦面包果仁车轮坚果枣仁大列巴整箱早餐粗粮吐司代餐零食',
    discount: '限时省5',
    price: '¥15.9',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3,
    capacities: ['480g/箱']
  },
  {
    id: 'product_030',
    image_url: $r('app.media.ic_holder_beast'),
    name: '轻食兽低GI饼干早晚餐代餐粗粮全麦饱腹无糖精办公室休闲小零食品',
    discount: '限时省4.3',
    price: '¥25.3',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3,
    capacities: ['360g/盒']
  },
  {
    id: 'product_031',
    image_url: $r('app.media.ic_holder_yum'),
    name: '泡面先生&露思推荐】养养泰国泡面冬阴功海鲜方便面进口袋装速食',
    discount: '',
    price: '¥11.3',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3,
    capacities: ['95g*5袋']
  },
  {
    id: 'product_032',
    image_url: $r('app.media.ic_holder_cloth1'),
    name: '[王一博同款]蕉内热皮502++男女款圆领长袖机能保暖t恤打底衫内搭',
    discount: '',
    price: '¥199',
    promotion: '',
    bonus_points: '',
    categoryId: 4,
    colors: ['黑色', '米白'],
    capacities: ['M', 'L', 'XL']
  },
  {
    id: 'product_033',
    image_url: $r('app.media.ic_holder_cloth2'),
    name: 'HECHTER赫仕特三合一户外冲锋衣男士防水防风夹克外套运动上衣',
    discount: '',
    price: '¥1059',
    promotion: '',
    bonus_points: '',
    categoryId: 4,
    colors: ['深蓝', '军绿'],
    capacities: ['L', 'XL', 'XXL']
  },
  {
    id: 'product_034',
    image_url: $r('app.media.ic_holder_fish'),
    name: '生态金头鲷 活缔 放血 刺身级 新鲜发货 免费帮切 顺丰空运金鲷鱼',
    discount: '',
    price: '¥48',
    promotion: '',
    bonus_points: '',
    categoryId: 5,
    capacities: ['400g/份']
  },
  {
    id: 'product_035',
    image_url: $r('app.media.ic_holder_shrip'),
    name: '免浆河虾仁高邮大号2斤鲜冻手剥免浆淡水河虾仁水晶虾仁无冰',
    discount: '10',
    price: '¥67.6',
    promotion: '限时',
    bonus_points: '',
    categoryId: 5,
    capacities: ['1kg/盒']
  },
  {
    id: 'product_036',
    image_url: $r('app.media.ic_holder_bowl'),
    name: '意驰拉篮L8pro碗碟拉篮厨房橱柜304不锈钢抽屉式双层碗篮调味拉篮',
    discount: '109',
    price: '¥397.2',
    promotion: '限时',
    bonus_points: '',
    categoryId: 6,
    capacities: ['600mm', '700mm']
  },
  {
    id: 'product_037',
    image_url: $r('app.media.ic_holder_cooker'),
    name: '德国厨房置物架岩板切菜桌操作台落地家用多层微波炉储物柜双层桌',
    discount: '236.6',
    price: '¥547.4',
    promotion: '限时',
    bonus_points: '',
    categoryId: 6,
    capacities: ['80cm', '100cm']
  }
];

export { classifyTitle, swiperImage, waterFlowData };
