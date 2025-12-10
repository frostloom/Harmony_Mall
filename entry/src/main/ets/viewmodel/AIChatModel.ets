
import http from '@ohos.net.http';
import ProductItem from './ProductItem';
import { waterFlowData } from './HomeViewModel';
// Define interfaces for API request/response
interface Message {
  role: string;
  content: string;
}

interface RequestBody {
  model: string;
  messages: Message[];
  stream: boolean;
}

interface AiMessage {
  content: string;
}

interface Choice {
  message: AiMessage;
}

interface ApiResponse {
  choices: Choice[];
}

export interface ChatMessage {
  content: string;
  isUser: boolean;
  recommendations?: ProductItem[];
}

/**
 * AI Service using DeepSeek API.
 */
export class AIService {
  private static readonly API_KEY = '***REMOVED***';
  private static readonly API_URL = 'https://api.deepseek.com/chat/completions';

  /**
   * Send message to AI and get response.
   * @param text User input
   * @returns Promise<ChatMessage>
   */
  public static async sendMessage(text: string): Promise<ChatMessage> {
    const httpRequest = http.createHttp();
    
    // System prompt to guide the AI's behavior
    const systemPrompt = `You are a helpful shopping assistant for a specific store. 
    The store sells Phones (Category 1) and Computers (Category 2). 
    If user asks for phones, give advice and MUST end your response with tag: [CATEGORY:1]. 
    If computers/tablets, end with: [CATEGORY:2].
    If no specific product intent, just reply naturally.
    Keep response concise (under 50 words).`;
    const requestBody: RequestBody = {
      model: "deepseek-chat",
      messages: [
        { role: "system", content: systemPrompt },
        { role: "user", content: text }
      ],
      stream: false
    };

    try {
      const response = await httpRequest.request(AIService.API_URL, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${AIService.API_KEY}`
        },
        extraData: JSON.stringify(requestBody)
      });
      if (response.responseCode === 200) {
        // Strict typing: avoiding 'any' by using defined interfaces
        // httpRequest.request returns an object where result is string | Object | ArrayBuffer
        // We know DeepSeek returns JSON string or object
        let result: ApiResponse;
        if (typeof response.result === 'string') {
             result = JSON.parse(response.result) as ApiResponse;
        } else {
             // Assuming it might be pre-parsed object, though usually it's string for http module defaults
             result = response.result as ApiResponse;
        }
        
        const aiContent = result.choices[0].message.content;
        
        // Parse category tag
        let recommendations: ProductItem[] | undefined = undefined;
        let finalContent = aiContent;

        if (aiContent.includes('[CATEGORY:1]')) {
           recommendations = waterFlowData.filter(item => item.categoryId === 1).slice(0, 3);
           finalContent = aiContent.replace('[CATEGORY:1]', '');
        } else if (aiContent.includes('[CATEGORY:2]')) {
           recommendations = waterFlowData.filter(item => item.categoryId === 2).slice(0, 3);
           finalContent = aiContent.replace('[CATEGORY:2]', '');
        }

        const chatMessage: ChatMessage = {
          content: finalContent.trim(),
          isUser: false,
          recommendations: recommendations
        };
        return chatMessage;

      } else {
        console.error('API Error Code:', response.responseCode);
        const errorMessage: ChatMessage = {
          content: '抱歉，网络连接似乎有点问题，请稍后再试。',
          isUser: false
        };
        return errorMessage;
      }
    } catch (error) {
      console.error('Network Error:', JSON.stringify(error));
      const networkError: ChatMessage = {
        content: '抱歉，我暂时无法连接到服务器。',
        isUser: false
      };
      return networkError;
    } finally {
      httpRequest.destroy();
    }
  }
}
