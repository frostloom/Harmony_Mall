import { IProductItem } from './ProductItem';
import { waterFlowData } from './HomeViewModel';
import { httpClient } from '../common/network/HttpClient';

interface AssistantChatPayload {
  session_id: string;
  message: string;
  stream: boolean;
}

interface AssistantActionPayload {
  session_id: string;
  action_id: string;
  decision: string;
}

export interface PendingActionCard {
  actionId: string;
  tool: string;
  preview: string;
  displayName: string;
  status: string;
}

export interface ChatMessage {
  content: string;
  isUser: boolean;
  recommendations?: IProductItem[];
  pendingActions?: PendingActionCard[];
  pendingSessionId?: string;
}

function parseJson(data: string): Record<string, Object> | null {
  try {
    return JSON.parse(data) as Record<string, Object>;
  } catch (_) {
    return null;
  }
}

function errorMessage(data: string, fallback: string): string {
  const parsed = parseJson(data);
  if (parsed) {
    const error = parsed['error'];
    if (typeof error === 'string' && error.length > 0) return error;
    const message = parsed['message'];
    if (typeof message === 'string' && message.length > 0) return message;
  }
  return fallback;
}

function productsFromArgs(args: Record<string, Object>): IProductItem[] {
  const found: IProductItem[] = [];
  const addProduct = (productId: number): void => {
    const id = 'product_' + productId.toString();
    const product = waterFlowData.find((item: IProductItem) => item.id === id);
    if (product && !found.some((p: IProductItem) => p.id === product.id)) found.push(product);
  };
  const single = (args['product_id'] as number) || 0;
  if (single > 0) addProduct(single);
  const items = args['items'] as Object[] | null;
  if (items && Array.isArray(items)) {
    for (let i = 0; i < items.length; i++) {
      const row = items[i] as Record<string, Object>;
      addProduct((row['product_id'] as number) || 0);
    }
  }
  return found;
}

function recommendProducts(text: string, reply: string, actions: PendingActionCard[]): IProductItem[] {
  const result: IProductItem[] = [];
  const push = (item: IProductItem): void => {
    if (!result.some((p: IProductItem) => p.id === item.id) && result.length < 3) result.push(item);
  };
  // Prefer the products the pending action will add / discuss.
  let previews = '';
  for (let i = 0; i < actions.length; i++) previews += ' ' + actions[i].preview;
  const combined = (text + ' ' + reply + previews).toLowerCase();
  for (let i = 0; i < waterFlowData.length && result.length < 3; i++) {
    const item = waterFlowData[i];
    const name = item.name.toLowerCase();
    if (name.length >= 2 && combined.includes(name)) push(item);
  }
  if (result.length === 0) {
    const keywords = ['watch', '手表', '耳机', '充电宝', '咖啡', '护手霜', '坚果', '卫衣', '保温杯',
      '手机', '数码', '家居', '美妆', '食品', '服饰'];
    for (let k = 0; k < keywords.length && result.length < 3; k++) {
      const kw = keywords[k];
      if (!combined.includes(kw)) continue;
      for (let i = 0; i < waterFlowData.length && result.length < 3; i++) {
        const item = waterFlowData[i];
        if ((item.name + ' ' + item.promotion + ' ' + (item.description || '')).toLowerCase().includes(kw)) push(item);
      }
    }
  }
  return result;
}

/**
 * my-market AI customer service.
 * Chat and write actions are served by the gateway/agent with confirmation cards.
 */
export class AIService {
  private static sessionId: string = '';

  private static parseActions(data: Record<string, Object>): PendingActionCard[] {
    const cards: PendingActionCard[] = [];
    const list = data['pending_actions'] as Object[] | null;
    if (list && Array.isArray(list)) {
      for (let i = 0; i < list.length; i++) {
        const row = list[i] as Record<string, Object>;
        const actionId = (row['action_id'] as string) || '';
        if (actionId.length === 0) continue;
        cards.push({
          actionId: actionId,
          tool: (row['tool'] as string) || '',
          preview: (row['preview'] as string) || '',
          displayName: (row['display_name'] as string) || (row['tool'] as string) || '待确认操作',
          status: (row['status'] as string) || 'pending_confirmation'
        });
      }
    }
    if (cards.length === 0 && data['pending_action']) {
      const row = data['pending_action'] as Record<string, Object>;
      const actionId = (row['action_id'] as string) || '';
      if (actionId.length > 0) {
        cards.push({
          actionId: actionId,
          tool: (row['tool'] as string) || '',
          preview: (row['preview'] as string) || '',
          displayName: (row['tool'] as string) || '待确认操作',
          status: 'pending_confirmation'
        });
      }
    }
    return cards;
  }

  public static async sendMessage(text: string): Promise<ChatMessage> {
    const chatMessage: ChatMessage = { content: '', isUser: false };
    try {
      const payload: AssistantChatPayload = {
        session_id: AIService.sessionId,
        message: text,
        stream: false
      };
      const response = await httpClient.post('/ai/assistant/chat', JSON.stringify(payload));
      const data = parseJson(response.data);
      if (response.code !== 200 || data === null) {
        chatMessage.content = response.code === 401
          ? '登录状态已失效，请重新登录。'
          : errorMessage(response.data, 'AI 客服暂时不可用，请稍后再试。');
        return chatMessage;
      }
      const sessionId = (data['session_id'] as string) || AIService.sessionId;
      if (sessionId.length > 0) AIService.sessionId = sessionId;
      const reply = (data['reply'] as string) || (data['error'] as string) || '抱歉，我暂时无法回答。';
      const cards = AIService.parseActions(data);
      chatMessage.content = reply;
      chatMessage.pendingSessionId = sessionId;
      chatMessage.pendingActions = cards;
      let actionArgs: Record<string, Object> = {};
      const rawActions = data['pending_actions'] as Object[] | null;
      if (rawActions && Array.isArray(rawActions) && rawActions.length > 0) {
        const firstAction = rawActions[0] as Record<string, Object>;
        const args = firstAction['args'] as Record<string, Object> | null;
        if (args) actionArgs = args;
      }
      const recommendations = productsFromArgs(actionArgs);
      const recs = recommendProducts(text, reply, cards);
      for (let i = 0; i < recommendations.length; i++) {
        if (!recs.some((p: IProductItem) => p.id === recommendations[i].id)) recs.unshift(recommendations[i]);
      }
      chatMessage.recommendations = recs.slice(0, 3);
      return chatMessage;
    } catch (err) {
      chatMessage.content = '网络不太稳定，请稍后再试。';
      return chatMessage;
    }
  }

  public static async resolveAction(sessionId: string, actionId: string, decision: string): Promise<string> {
    try {
      const payload: AssistantActionPayload = {
        session_id: sessionId,
        action_id: actionId,
        decision: decision
      };
      const response = await httpClient.post('/ai/assistant/actions', JSON.stringify(payload));
      const data = parseJson(response.data);
      if (response.code !== 200 || data === null) {
        return errorMessage(response.data, '操作未完成，请稍后再试。');
      }
      const reply = (data['reply'] as string) || (decision === 'confirm' ? '操作已完成。' : '已取消。');
      return reply;
    } catch (err) {
      return '网络不太稳定，请稍后再试。';
    }
  }

  public static resetSession(): void {
    AIService.sessionId = '';
  }
}
