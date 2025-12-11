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
    description: 'HUAWEI Mate 50E 促销装，含官方保护壳。搭载超光变XMAGE影像系统，物理光圈十档可调。',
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
  }
];

export { classifyTitle, swiperImage, waterFlowData };