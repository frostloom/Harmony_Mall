/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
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

/**
 * Home page classify title data.
 */
const classifyTitle: Resource[] = [
  $r('app.string.title_bar_homepage'),
  $r('app.string.title_bar_phone'),
  $r('app.string.title_bar_computer'),
  $r('app.string.title_bar_foods'),
  $r('app.string.title_bar_men_wear'),
  $r('app.string.title_bar_fresh'),
  $r('app.string.title_bar_furniture_kitchenware')
];

/**
 * Home page swiper image data.
 */
const swiperImage: Resource[] = [
  $r('app.media.ic_home_appliances_special'),
  $r('app.media.ic_coupons'),
  $r('app.media.ic_internal_purchase_price')
];


/**
 * Home page water flow item init data.
 */
const waterFlowData: IProductItem[] = [
  {
    id: 'product_001',
    image_url: $r('app.media.ic_holder_70plus'),
    name: 'HUAWEI/华为Pura70E 5G手机2025年新款智能游戏学生老人备用华为手机官方旗舰正品店官网70plus',
    discount: '',
    price: '¥1399',
    promotion: '',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_002',
    image_url: $r('app.media.ic_holder_mate80'),
    name: 'HUAWEI Mate 80 手机新品华为官方授权专卖新款huawei mate80系列）',
    discount: '',
    price: '¥5499',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_003',
    image_url: $r('app.media.ic_holder_xiaoxin'),
    name: 'Lenovo/联想 小新 Pro16酷睿i5独显手提办公轻薄本笔记本电脑学生',
    discount: '限时省200',
    price: '¥2857.4',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2
  },
  {
    id: 'product_004',
    image_url: $r('app.media.ic_holder_huipu'),
    name: 'HP惠普 星book14/15 可选酷睿i7处理器男女生办公学习轻薄笔记本电脑惠普官方旗舰正品',
    discount: '限时省200',
    price: '¥2898',
    promotion: '',
    bonus_points: '',
    categoryId: 2
  },
  {
    id: 'product_005',
    image_url: $r('app.media.ic_holder_huashuo'),
    name: '华硕天选6Pro 酷睿版5060 5070锐龙游戏本笔记本电脑',
    discount: '',
    price: '¥7199',
    promotion: '',
    bonus_points: '',
    categoryId: 2
  },
  {
    id: 'product_006',
    image_url: $r('app.media.ic_holder_50e'),
    name: 'Huawei/华为 Pura X 折叠手机 官方正品鸿蒙系统5新款全网智能商务大屏',
    discount: '',
    price: '¥7599',
    promotion: '',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_007',
    image_url: $r('app.media.ic_holder_harmony'),
    name: 'Huawei/华为 Pura 80 Ultra 手机官方旗舰店官网正品鸿蒙智能手机北斗卫星智能手机',
    discount: '限时省200',
    price: '¥8699',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_008',
    image_url: $r('app.media.ic_holder_70X'),
    name: 'Huawei/华为畅享70X 活力版华为新款手机数码手机正品官方旗舰店',
    discount: '',
    price: '¥1099',
    promotion: '',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_009',
    image_url: $r('app.media.ic_holder_Pura80'),
    name: '自营 HUAWEI Pura 80 丝绒直屏红枫原色影像全新鸿蒙AI）',
    discount: '限时省200',
    price: '¥3868.56',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_010',
    image_url: $r('app.media.ic_holder_leishen'),
    name: 'THUNDEROBOT雷神ZERO18Pro【RTX5080】18英寸2025新品设计AI编程！',
    discount: '限时省200',
    price: '¥14999',
    promotion: '商品',
    bonus_points: '',
    categoryId: 2
  },
  {
    id: 'product_011',
    image_url: $r('app.media.ic_holder_alien'),
    name: 'alienware 笔记本 x16外星人X17R1R2高端电竞游戏笔记本i7/3070',
    discount: '限时省200',
    price: '¥5939',
    promotion: '限时',
    bonus_points: '赠送积分',
    categoryId: 2
  },
  {
    id: 'product_012',
    image_url: $r('app.media.ic_holder_pad'),
    name: '华为智选WIKO Hi Matebook D 14 2025全新酷睿鸿蒙智选',
    discount: '限时省200',
    price: '¥4098.4',
    promotion: '',
    bonus_points: '赠送积分',
    categoryId: 2
  },
  {
    id: 'product_013',
    image_url: $r('app.media.ic_holder_mate50'),
    name: '华为Mate 50 \n8GB+256GB',
    discount: '',
    price: '¥5499',
    promotion: '',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_014',
    image_url: $r('app.media.ic_holder_60pro'),
    name: '华为60 Pro',
    discount: '限时省200',
    price: '¥1299',
    promotion: '限时',
    bonus_points: '',
    categoryId: 1
  },
  {
    id: 'product_015',
    image_url: $r('app.media.ic_holder_bread'),
    name: '碧翠园全麦面包果仁车轮坚果枣仁大列巴整箱早餐粗粮吐司代餐零食',
    discount: '限时省5',
    price: '¥15.9',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3
  },
  {
    id: 'product_016',
    image_url: $r('app.media.ic_holder_beast'),
    name: '轻食兽低GI饼干早晚餐代餐粗粮全麦饱腹无糖精办公室休闲小零食品',
    discount: '限时省4.3',
    price: '¥25.3',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3
  },
  {
    id: 'product_017',
    image_url: $r('app.media.ic_holder_yum'),
    name: '泡面先生&露思推荐】养养泰国泡面冬阴功海鲜方便面进口袋装速食',
    discount: '',
    price: '¥11.3',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3
  },
  {
    id: 'product_018',
    image_url: $r('app.media.ic_holder_cloth1'),
    name: '[王一博同款]蕉内热皮502++男女款圆领长袖机能保暖t恤打底衫内搭',
    discount: '',
    price: '¥199',
    promotion: '',
    bonus_points: '',
    categoryId: 4
  },
  {
    id: 'product_019',
    image_url: $r('app.media.ic_holder_cloth2'),
    name: 'HECHTER赫仕特三合一户外冲锋衣男士防水防风夹克外套运动上衣',
    discount: '',
    price: '¥1059',
    promotion: '',
    bonus_points: '',
    categoryId: 4
  },
  {
    id: 'product_020',
    image_url: $r('app.media.ic_holder_fish'),
    name: '生态金头鲷 活缔 放血 刺身级 新鲜发货 免费帮切 顺丰空运金鲷鱼',
    discount: '',
    price: '¥48',
    promotion: '',
    bonus_points: '',
    categoryId: 5
  },
  {
    id: 'product_021',
    image_url: $r('app.media.ic_holder_shrip'),
    name: '免浆河虾仁高邮大号2斤鲜冻手剥免浆淡水河虾仁水晶虾仁无冰',
    discount: '10',
    price: '¥67.6',
    promotion: '限时',
    bonus_points: '',
    categoryId: 5
  },
  {
    id: 'product_022',
    image_url: $r('app.media.ic_holder_bowl'),
    name: '意驰拉篮L8pro碗碟拉篮厨房橱柜304不锈钢抽屉式双层碗篮调味拉篮',
    discount: '109',
    price: '¥397.2',
    promotion: '限时',
    bonus_points: '',
    categoryId: 6
  },
  {
    id: 'product_023',
    image_url: $r('app.media.ic_holder_cooker'),
    name: '德国厨房置物架岩板切菜桌操作台落地家用多层微波炉储物柜双层桌',
    discount: '236.6',
    price: '¥547.4',
    promotion: '限时',
    bonus_points: '',
    categoryId: 6
  },
];

export { classifyTitle, swiperImage, waterFlowData };