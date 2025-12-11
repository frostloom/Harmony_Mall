
import ProductItem from './ProductItem';
import { waterFlowData } from './HomeViewModel';

import http from '@ohos.net.http';
import { BusinessError } from '@kit.BasicServicesKit';

export interface ChatMessage {
  content: string;
  isUser: boolean;
  recommendations?: ProductItem[];
}

interface DeepSeekMessage {
  content: string;
}

interface DeepSeekChoice {
  message: DeepSeekMessage;
}

interface DeepSeekResponse {
  choices: DeepSeekChoice[];
}


/**
 * AI Service (Local Mock)
 */

// Configuration
const API_KEY = '***REMOVED***'; // User provided DeepSeek Key 
// Note: Key updated by user.
const BASE_URL = 'https://api.deepseek.com/chat/completions';

/**
 * AI Service (DeepSeek API)
 */
export class AIService {

  /**
   * Send message to AI
   * @param text User input
   * @returns Promise<ChatMessage>
   */
  public static async sendMessage(text: string): Promise<ChatMessage> {
    const chatMessage: ChatMessage = {
      content: '',
      isUser: false,
      recommendations: undefined
    };

    // 1. Local Keyword Matching for Recommendations (Hybrid Approach)
    // We do this locally because the AI API returns text, and we need concrete Product objects.
    const lowerText = text.toLowerCase();
    let recommendations: ProductItem[] | undefined = undefined;

    if (lowerText.includes('p50')) {
       // Mock P50 data for recommendation
       const p50: ProductItem = new ProductItem({
         id: 'product_p50_mock',
         image_url: $r('app.media.ic_holder_mate50'),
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
      recommendations = waterFlowData.filter(item => item.categoryId === 1).slice(0, 3);
    } else if (lowerText.includes('电脑') || lowerText.includes('计算机') || lowerText.includes('pc') || lowerText.includes('book')) {
      recommendations = waterFlowData.filter(item => item.categoryId === 2).slice(0, 3);
    }

    chatMessage.recommendations = recommendations;

    // 2. Call DeepSeek API for Text Response
    try {
      const httpRequest = http.createHttp();
      const response = await httpRequest.request(BASE_URL, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${API_KEY}`
        },
        extraData: {
          model: 'deepseek-chat',
          messages: [
            { role: 'system', content: 'You are a helpful shopping assistant for a digital product store (phones, computers). Keep responses concise and friendly. If summarizing comments, provide a structured summary.' },
            { role: 'user', content: text }
          ],
          stream: false
        },
        readTimeout: 10000,
        connectTimeout: 10000
      });

      if (response.responseCode === 200) {
        const data = JSON.parse(response.result as string) as DeepSeekResponse;
        if (data.choices && data.choices.length > 0) {
           chatMessage.content = data.choices[0].message.content;
        } else {
           chatMessage.content = '抱歉，我现在无法回答，请稍后再试。';
        }
      } else {
        console.error('AI API Error:', response.responseCode);
        chatMessage.content = '网络请求失败，请检查网络连接。';
      }

    } catch (err) {
      console.error('AI Request Failed:', JSON.stringify(err));
      // Fallback if API fails (e.g. no key or network)
      chatMessage.content = 'AI 服务暂时不可用，请检查 API Key 配置或网络。';
    }

    return chatMessage;
  }
}
