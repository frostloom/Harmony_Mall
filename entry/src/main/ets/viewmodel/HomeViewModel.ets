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
 * Icons limited to existing assets; categories 1-6 均有数据。
 */
const waterFlowData: IProductItem[] = [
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
    description: '含官方保护壳，超光变 XMAGE 影像。',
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
  {
    id: 'product_015',
    image_url: $r('app.media.ic_holder_pad'),
    name: '有机全麦面包礼盒',
    discount: '限时省5',
    price: '¥39',
    promotion: '限时',
    bonus_points: '',
    categoryId: 3,
    description: '早餐即食全麦面包，独立包装。'
  },
  {
    id: 'product_016',
    image_url: $r('app.media.ic_holder_computer'),
    name: '运动速干 T 恤（男装）',
    discount: '',
    price: '¥129',
    promotion: '',
    bonus_points: '',
    categoryId: 4,
    description: '轻薄透气，适合运动与通勤。'
  },
  {
    id: 'product_017',
    image_url: $r('app.media.ic_holder_pad'),
    name: '冷链三文鱼拼盘',
    discount: '',
    price: '¥88',
    promotion: '',
    bonus_points: '',
    categoryId: 5,
    description: '生鲜三文鱼切片，冷链配送。'
  },
  {
    id: 'product_018',
    image_url: $r('app.media.ic_holder_computer'),
    name: '厨房置物收纳架',
    discount: '满减',
    price: '¥199',
    promotion: '限时',
    bonus_points: '',
    categoryId: 6,
    description: '多层置物设计，稳固防锈。'
  }
];

export { classifyTitle, swiperImage, waterFlowData };
