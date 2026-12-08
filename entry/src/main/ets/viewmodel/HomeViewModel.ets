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
  $r('app.string.title_bar_furniture_kitchenware'),
  $r('app.string.title_bar_beauty'),
  $r('app.string.title_bar_shoes'),
  $r('app.string.title_bar_kids')
];

const swiperImage: Resource[] = [
  $r('app.media.ic_home_appliances_special'),
  $r('app.media.ic_coupons'),
  $r('app.media.ic_internal_purchase_price')
];

const waterFlowData: IProductItem[] = [
  // Orange-market handoff selections use the existing product model and checkout path.
  {
    id: 'orange_backpack', image_url: $r('app.media.orange_backpack'), cardAspectRatio: 0.78,
    name: '轻便通勤双肩包', discount: '简洁线条 · 从容出行', price: '¥239',
    promotion: '新品', bonus_points: '', categoryId: 4,
    cardTags: [{ text: '轻便收纳', kind: 'feature' }],
    description: '轻便收纳设计，陪伴每日通勤与周末出行。',
    colors: ['暖白'], capacities: ['标准款']
  },
  {
    id: 'orange_speaker', image_url: $r('app.media.orange_speaker'), cardAspectRatio: 1.26,
    name: '桌面迷你音箱', discount: '小巧机身 · 随心聆听', price: '¥249',
    promotion: '桌面好物', bonus_points: '', categoryId: 2,
    description: '圆润小巧的桌面音箱，让日常多一点好声音。',
    colors: ['深空灰'], capacities: ['标准款']
  },
  {
    id: 'orange_headphones', image_url: $r('app.media.orange_headphones'), cardAspectRatio: 1.08,
    name: '银色头戴式耳机', discount: '金属质感 · 沉浸聆听', price: '¥1299',
    promotion: '新品', bonus_points: '', categoryId: 2,
    cardTags: [{ text: '柔软耳垫', kind: 'feature' }],
    description: '柔软耳垫与轻盈头梁，适合通勤、工作和休闲时光。',
    colors: ['银色'], capacities: ['标准款']
  },
  {
    id: 'orange_watch', image_url: $r('app.media.orange_watch'), cardAspectRatio: 0.90,
    name: '玫瑰金智能腕表', discount: '轻盈随行 · 腕间风格', price: '¥899',
    promotion: '新品', bonus_points: '', categoryId: 2,
    description: '简洁表盘搭配柔软表带，轻松记录日常生活。',
    colors: ['玫瑰金'], capacities: ['标准款']
  },
  {
    id: 'orange_plant', image_url: $r('app.media.orange_plant'), cardAspectRatio: 0.86,
    name: '支架绿植摆件', discount: '一抹新绿 · 日常有趣', price: '¥79',
    promotion: '居家灵感', bonus_points: '', categoryId: 6,
    description: '精巧绿植摆件，为书桌、窗台或客厅增添自然气息。',
    capacities: ['单盆装']
  },
  {
    id: 'orange_apple', image_url: $r('app.media.orange_apple'), cardAspectRatio: 1.24,
    name: '当季脆甜红苹果', discount: '清甜多汁 · 6个装', price: '¥49.9',
    promotion: '今日好价', bonus_points: '', categoryId: 5,
    description: '当季果蔬，清甜爽脆。商品图片和价格为课程演示数据。',
    capacities: ['6个装']
  },
  {
    id: 'orange_sneaker', image_url: $r('app.media.orange_sneaker'), cardAspectRatio: 1.26,
    name: '白红拼色休闲鞋', discount: '经典配色 · 城市漫步', price: '¥399',
    promotion: '新品', bonus_points: '', categoryId: 8,
    cardTags: [{ text: '轻盈鞋底', kind: 'feature' }],
    description: '轻盈鞋底与简约配色，为日常穿搭提供自在选择。',
    colors: ['白红'], capacities: ['38', '39', '40', '41', '42']
  },
  {
    id: 'orange_sofa', image_url: $r('app.media.orange_sofa'), cardAspectRatio: 1.36,
    name: '柔软织物休闲沙发', discount: '给家一点新鲜感', price: '¥2499',
    promotion: '居家精选', bonus_points: '', categoryId: 6,
    description: '温暖材质与舒适坐感，为居家生活留出惬意角落。',
    colors: ['浅米色'], capacities: ['双人位']
  },
  {
    id: 'orange_perfume', image_url: $r('app.media.orange_perfume'), cardAspectRatio: 0.82,
    name: '花果香调香水', discount: '轻盈香气 · 细腻日常', price: '¥299',
    promotion: '新品', bonus_points: '', categoryId: 7,
    description: '清新的花果香调，装点日常时光。', capacities: ['50ml']
  },
  {
    id: 'orange_ball', image_url: $r('app.media.orange_ball'),
    name: '亲子运动篮球', discount: '快乐运动 · 亲子时光', price: '¥89',
    promotion: '亲子精选', bonus_points: '', categoryId: 9,
    description: '周末一起出发，享受轻松的亲子运动时光。', capacities: ['标准款']
  },
  {
    id: 'product_001',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'HUAWEI Mate 50E',
    discount: '',
    price: '¥3988',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: '搭载超光变 XMAGE 影像系统，十档可调物理光圈。',
    colors: ['冰霜银', '曜金黑', '流光紫'],
    capacities: ['8GB+128GB', '8GB+256GB']
  },
  {
    id: 'product_002',
    image_url: $r('app.media.ic_holder_xs2'),
    name: 'HUAWEI Mate Xs 2 折叠屏',
    discount: '',
    price: '¥5499',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1,
    description: '超轻薄折叠设计，双旋鹰翼铰链，4880mAh 大电池。',
    colors: ['雅黑', '锦白', '霜紫'],
    capacities: ['8GB+256GB', '8GB+512GB', '12GB+512GB']
  },
  {
    id: 'product_003',
    image_url: $r('app.media.ic_holder_computer'),
    name: 'HUAWEI MateBook 14 2023',
    discount: '限时省200',
    price: '¥5499',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2,
    description: '2K 触控全面屏，第 13 代酷睿，轻薄金属机身。',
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
    description: '多设备切换，高精度传感器，握感舒适。',
    colors: ['深空灰', '锦白', '樱语粉'],
    capacities: ['官方标配']
  },
  {
    id: 'product_005',
    image_url: $r('app.media.ic_holder_pad'),
    name: 'HUAWEI MatePad Pro 11',
    discount: '',
    price: '¥3499',
    promotion: '',
    bonus_points: '',
    categoryId: 2,
    description: '120Hz OLED 全面屏，轻薄机身，支持 M-Pencil。',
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
    description: '北斗卫星消息，昆仑玻璃，超光变影像。',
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
    description: '卫星通话，全焦段超清影像，玄武架构。',
    colors: ['雅川青', '白沙银', '南糯紫', '雅丹黑'],
    capacities: ['12GB+512GB', '12GB+1TB']
  },
  {
    id: 'product_008',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'HUAWEI Mate 50E 促销版',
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
    description: '典藏版 1TB，大屏折叠，平整无痕。',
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
    description: '4K+ 原色触控屏，极简几何设计，强劲性能。',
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
    description: '有线/2.4G/蓝牙三模，RGB 灯效，无线充电长续航。',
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
    description: '144Hz 高刷轻薄平板，HarmonyOS 智慧体验。',
    colors: ['羽沙白', '星河蓝', '云锦白', '原野绿', '紫罗兰'],
    capacities: ['8GB+128GB', '8GB+256GB', '12GB+256GB']
  },
  {
    id: 'product_013',
    image_url: $r('app.media.ic_holder_mate50'),
    name: 'HUAWEI Mate 50 RS 保时捷',
    discount: '',
    price: '¥12999',
    promotion: '',
    bonus_points: '',
    categoryId: 1,
    description: '陶瓷机身，超跑设计，超微距长焦，北斗双向消息。',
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
    description: '灵犀通信，玄武架构，全焦段影像，第二代昆仑玻璃。',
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

