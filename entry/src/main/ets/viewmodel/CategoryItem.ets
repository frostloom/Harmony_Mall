export interface CategoryItem {
  id: number;
  name: string;
  icon: Resource;
  background: string;
}

// IDs preserve the established catalogue categories and add beauty, shoes and kids.
export const marketCategories: CategoryItem[] = [
  { id: 4, name: '时尚服饰', icon: $r('app.media.orange_ic_fashion'), background: '#F9EDE1' },
  { id: 7, name: '美妆护肤', icon: $r('app.media.orange_ic_beauty'), background: '#F8E9ED' },
  { id: 2, name: '数码家电', icon: $r('app.media.orange_ic_tech'), background: '#EAF0F8' },
  { id: 6, name: '居家生活', icon: $r('app.media.orange_ic_home'), background: '#F5EFDF' },
  { id: 8, name: '鞋靴运动', icon: $r('app.media.orange_ic_sneakers'), background: '#EFEBF8' },
  { id: 5, name: '生鲜果蔬', icon: $r('app.media.orange_ic_grocery'), background: '#E8F3EB' },
  { id: 3, name: '烘焙零食', icon: $r('app.media.orange_ic_bakery'), background: '#FAF0DF' },
  { id: 9, name: '玩具亲子', icon: $r('app.media.orange_ic_kids'), background: '#E8F3F2' },
  { id: -1, name: '领券中心', icon: $r('app.media.orange_ic_coupon'), background: '#FCEBE2' },
  { id: -2, name: '心动收藏', icon: $r('app.media.orange_ic_favorite'), background: '#F8E9ED' }
];

export const categoryNames: string[] = ['精选', '手机', '数码', '食品', '服饰', '生鲜', '家居', '美妆', '鞋靴', '亲子'];
