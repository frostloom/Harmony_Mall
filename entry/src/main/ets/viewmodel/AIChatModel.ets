
import ProductItem from './ProductItem';
import { waterFlowData } from './HomeViewModel';

export interface ChatMessage {
  content: string;
  isUser: boolean;
  recommendations?: ProductItem[];
}

/**
 * AI Service (Local Mock)
 */
export class AIService {

  /**
   * Send message to AI (Local Mock)
   * @param text User input
   * @returns Promise<ChatMessage>
   */
  public static async sendMessage(text: string): Promise<ChatMessage> {
    // Simulate network delay 500ms
    await new Promise<void>(resolve => setTimeout(() => resolve(), 500));

    let content = '抱歉，我不明白您的意思。您可以试着说“推荐手机”或“电脑”。';
    let recommendations: ProductItem[] | undefined = undefined;

    const lowerText = text.toLowerCase();

    if (lowerText.includes('p50')) {
       content = '为您找到 HUAWEI P50 相关商品：';
       // Mock P50 data using existing resources
       const p50: ProductItem = new ProductItem({
         id: 'product_p50_mock',
         image_url: $r('app.media.ic_holder_mate50'), // Reuse Mate 50 image
         name: 'HUAWEI P50 Pro',
         discount: '',
         price: '¥4488',
         promotion: '热销',
         bonus_points: '',
         categoryId: 1,
         description: '万象双环，传世设计。原色双影像单元，还原真实色彩。',
         colors: ['可可茶金', '雪域白'],
         capacities: ['8GB+256GB']
       });
       recommendations = [p50, ...waterFlowData.filter(item => item.categoryId === 1).slice(0, 2)];
    } else if (lowerText.includes('手机') || lowerText.includes('phone') || lowerText.includes('mate')) {
      content = '为您推荐以下热门手机：';
      recommendations = waterFlowData.filter(item => item.categoryId === 1).slice(0, 3);
    } else if (lowerText.includes('电脑') || lowerText.includes('计算机') || lowerText.includes('pc') || lowerText.includes('book')) {
      content = '为您找到这些高性能电脑：';
      recommendations = waterFlowData.filter(item => item.categoryId === 2).slice(0, 3);
    } else {
       // Default fallback
       content = '我是您的智能导购助手。我可以为您推荐手机、电脑等商品，请告诉我您的需求。';
    }

    const chatMessage: ChatMessage = {
      content: content,
      isUser: false,
      recommendations: recommendations
    };

    return chatMessage;
  }
}
