/**
 * my-market AI token service: workspaces, balance, plans, models, API keys
 * and entitlement products. Rendered by the Harmony_Mall AI service page.
 */
import { httpClient, HttpResponse } from './HttpClient';
import { apiMessage } from './MarketApi';

export class AiWorkspace {
  workspaceId: number = 0;
  name: string = '';
  kind: string = '';
  role: string = '';
  status: number = 0;
}

export class AiWorkspaceAccess {
  role: string = '';
  canUseAi: boolean = false;
  canManageMembers: boolean = false;
  canManageKeys: boolean = false;
  canViewBilling: boolean = false;
  canManageBilling: boolean = false;
  canViewUsage: boolean = false;
}

export class AiAllowance {
  tier: string = '';
  quota: number = 0;
  consumed: number = 0;
  remaining: number = 0;
}

export class AiOverview {
  balanceCent: number = 0;
  ledgerBalanceCent: number = 0;
  subscriptionPlanId: number = 0;
  subscriptionStatus: string = '';
  subscriptionAutoRenew: boolean = false;
  subscriptionCycleEnd: string = '';
  refreshHours: number = 0;
  allowance: AiAllowance[] = [];
}

export class AiPlan {
  id: number = 0;
  name: string = '';
  planType: string = '';
  status: number = 0;
  priceCents: number = 0;
  validityDays: number = 0;
  refreshHours: number = 0;
  windowQuotaCents: number = 0;
  cycleQuotaCents: number = 0;
  allowedModels: string[] = [];
}

export class AiModel {
  id: number = 0;
  vendor: string = '';
  modelId: string = '';
  name: string = '';
  inputPriceCent: number = 0;
  outputPriceCent: number = 0;
  contextLen: number = 0;
  tags: string[] = [];
}

export class AiApiKey {
  id: number = 0;
  name: string = '';
  keyPrefix: string = '';
  status: number = 0;
  createdAt: string = '';
}

export class AiProduct {
  productId: number = 0;
  skuId: number = 0;
  name: string = '';
  spec: string = '';
  priceCents: number = 0;
  kind: string = '';
  description: string = '';
}

export class AiCreatedKey {
  key: string = '';
  item: AiApiKey = new AiApiKey();
}

export class AiRedeemResult {
  alreadyRedeemed: boolean = false;
  balanceCent: number = 0;
}

export class AiCancelResult {
  planName: string = '';
  cycleEnd: string = '';
}

function parseObject(data: string): Record<string, Object> | null {
  try {
    const parsed = JSON.parse(data) as Object;
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as Record<string, Object>;
    }
  } catch (_) {}
  return null;
}

function asList(data: string): Record<string, Object>[] {
  try {
    const parsed = JSON.parse(data) as Object;
    if (Array.isArray(parsed)) return parsed as Record<string, Object>[];
    if (parsed && typeof parsed === 'object') {
      const items = (parsed as Record<string, Object>)['items'];
      if (Array.isArray(items)) return items as Record<string, Object>[];
    }
  } catch (_) {}
  return [];
}

function ok(response: HttpResponse): boolean {
  return response.code >= 200 && response.code < 300;
}

function textOf(data: Record<string, Object>, key: string, fallback: string = ''): string {
  const value = data[key];
  if (typeof value === 'string') return value;
  if (typeof value === 'number' || typeof value === 'boolean') return String(value);
  return fallback;
}

function numOf(data: Record<string, Object>, key: string, fallback: number = 0): number {
  const value = data[key];
  if (typeof value === 'number') return value;
  if (typeof value === 'string') {
    const parsed = Number(value);
    if (!Number.isNaN(parsed)) return parsed;
  }
  return fallback;
}

function boolOf(data: Record<string, Object>, key: string): boolean {
  const value = data[key];
  return value === true || value === 'true';
}

function stringArray(value: Object | undefined): string[] {
  const result: string[] = [];
  if (value && Array.isArray(value)) {
    const items = value as Object[];
    for (let i = 0; i < items.length; i++) result.push(String(items[i]));
  }
  return result;
}

function mapWorkspace(raw: Record<string, Object>): AiWorkspace {
  const item = new AiWorkspace();
  item.workspaceId = numOf(raw, 'workspace_id', numOf(raw, 'id'));
  item.name = textOf(raw, 'name', textOf(raw, 'workspace_name', '工作空间 ' + item.workspaceId.toString()));
  item.kind = textOf(raw, 'kind', textOf(raw, 'type', 'PERSONAL'));
  item.role = textOf(raw, 'role');
  item.status = numOf(raw, 'status');
  return item;
}

function mapAccess(raw: Record<string, Object>): AiWorkspaceAccess {
  const access = new AiWorkspaceAccess();
  access.role = textOf(raw, 'role');
  access.canUseAi = boolOf(raw, 'can_use_ai');
  access.canManageMembers = boolOf(raw, 'can_manage_members');
  access.canManageKeys = boolOf(raw, 'can_manage_keys');
  access.canViewBilling = boolOf(raw, 'can_view_billing');
  access.canManageBilling = boolOf(raw, 'can_manage_billing') ||
    (raw['can_manage_billing'] === undefined && access.role === 'OWNER');
  access.canViewUsage = boolOf(raw, 'can_view_usage');
  return access;
}

function mapOverview(raw: Record<string, Object>): AiOverview {
  const view = new AiOverview();
  view.balanceCent = numOf(raw, 'balance_cent', numOf(raw, 'balance'));
  view.ledgerBalanceCent = numOf(raw, 'ledger_balance', view.balanceCent);
  view.refreshHours = numOf(raw, 'refresh_hours');
  const subscription = raw['subscription'] as Record<string, Object> | null;
  if (subscription && typeof subscription === 'object') {
    view.subscriptionPlanId = numOf(subscription, 'PlanID', numOf(subscription, 'plan_id'));
    view.subscriptionStatus = textOf(subscription, 'Status', textOf(subscription, 'status'));
    view.subscriptionAutoRenew = boolOf(subscription, 'AutoRenew') || boolOf(subscription, 'auto_renew');
    view.subscriptionCycleEnd = textOf(subscription, 'CycleEnd', textOf(subscription, 'cycle_end', textOf(subscription, 'current_cycle_end')));
  }
  const allowances = raw['allowance'] as Object[] | null;
  if (allowances && Array.isArray(allowances)) {
    for (let i = 0; i < allowances.length; i++) {
      const row = allowances[i] as Record<string, Object>;
      const entry = new AiAllowance();
      entry.tier = textOf(row, 'tier');
      entry.quota = numOf(row, 'quota');
      entry.consumed = numOf(row, 'consumed');
      entry.remaining = numOf(row, 'remaining');
      view.allowance.push(entry);
    }
  }
  return view;
}

function mapPlan(raw: Record<string, Object>): AiPlan {
  const plan = new AiPlan();
  plan.id = numOf(raw, 'ID', numOf(raw, 'id'));
  plan.name = textOf(raw, 'Name', textOf(raw, 'name', '套餐 #' + plan.id.toString()));
  plan.planType = textOf(raw, 'PlanType', textOf(raw, 'plan_type'));
  plan.status = numOf(raw, 'Status', numOf(raw, 'status'));
  plan.priceCents = numOf(raw, 'price_cent', numOf(raw, 'priceCents', numOf(raw, 'PriceMoney') * 100));
  plan.validityDays = numOf(raw, 'ValidityDays', numOf(raw, 'validity_days'));
  plan.refreshHours = numOf(raw, 'RefreshHours', numOf(raw, 'refresh_hours'));
  plan.windowQuotaCents = numOf(raw, 'WindowQuotaCent', numOf(raw, 'window_quota_cent'));
  plan.cycleQuotaCents = numOf(raw, 'CycleQuotaCent', numOf(raw, 'cycle_quota_cent'));
  const allowed = raw['allowed_models'] !== undefined ? raw['allowed_models'] : raw['AllowedModels'];
  if (typeof allowed === 'string' && allowed.length > 0) {
    try {
      plan.allowedModels = stringArray(JSON.parse(allowed) as Object);
    } catch (_) {}
  } else {
    plan.allowedModels = stringArray(allowed);
  }
  return plan;
}

function mapModel(raw: Record<string, Object>): AiModel {
  const model = new AiModel();
  model.id = numOf(raw, 'id');
  model.vendor = textOf(raw, 'vendor');
  model.modelId = textOf(raw, 'model_id');
  model.name = textOf(raw, 'name', model.modelId);
  model.inputPriceCent = numOf(raw, 'input_price_cent');
  model.outputPriceCent = numOf(raw, 'output_price_cent');
  model.contextLen = numOf(raw, 'context_len');
  const tags = raw['tags'];
  if (typeof tags === 'string' && tags.length > 0) {
    try {
      model.tags = stringArray(JSON.parse(tags) as Object);
    } catch (_) {}
  } else {
    model.tags = stringArray(tags);
  }
  return model;
}

function mapKey(raw: Record<string, Object>): AiApiKey {
  const key = new AiApiKey();
  key.id = numOf(raw, 'id');
  key.name = textOf(raw, 'name');
  key.keyPrefix = textOf(raw, 'key_prefix');
  key.status = numOf(raw, 'status');
  key.createdAt = textOf(raw, 'created_at');
  return key;
}

function mapProduct(raw: Record<string, Object>): AiProduct {
  const product = new AiProduct();
  product.productId = numOf(raw, 'productId', numOf(raw, 'id'));
  product.skuId = numOf(raw, 'skuId', product.productId);
  product.name = textOf(raw, 'name', 'AI 权益商品');
  product.spec = textOf(raw, 'spec');
  product.priceCents = numOf(raw, 'priceCents', numOf(raw, 'price_cent'));
  product.kind = textOf(raw, 'kind', textOf(raw, 'entitlementKind'));
  product.description = textOf(raw, 'description');
  return product;
}

export class AiApi {
  static async meSubject(): Promise<string> {
    const response = await httpClient.get('/ai/me');
    if (!ok(response)) return '';
    return textOf(parseObject(response.data) || {}, 'subject_id');
  }

  static async workspaces(): Promise<AiWorkspace[]> {
    const response = await httpClient.get('/ai/workspaces');
    if (!ok(response)) throw new Error(apiMessage(response, 'AI 工作空间暂未加载'));
    const list = asList(response.data);
    const result: AiWorkspace[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapWorkspace(list[i]));
    return result;
  }

  static async createWorkspace(name: string): Promise<AiWorkspace> {
    const response = await httpClient.post('/ai/workspaces', JSON.stringify({ name: name }));
    if (!ok(response)) throw new Error(apiMessage(response, '工作空间创建失败，请重试'));
    return mapWorkspace(parseObject(response.data) || {});
  }

  static async access(workspaceId: number): Promise<AiWorkspaceAccess> {
    const response = await httpClient.get('/ai/workspaces/' + workspaceId.toString() + '/access');
    if (!ok(response)) throw new Error(apiMessage(response, '工作空间权限暂未加载'));
    return mapAccess(parseObject(response.data) || {});
  }

  static async overview(workspaceId: number): Promise<AiOverview> {
    const response = await httpClient.get('/ai/workspaces/' + workspaceId.toString() + '/overview');
    if (!ok(response)) throw new Error(apiMessage(response, '余额与订阅暂未加载'));
    const data = parseObject(response.data) || {};
    const nested = data['overview'] as Record<string, Object> | null;
    return mapOverview(nested && typeof nested === 'object' ? nested : data);
  }

  static async keys(workspaceId: number): Promise<AiApiKey[]> {
    const response = await httpClient.get('/ai/workspaces/' + workspaceId.toString() + '/keys');
    if (!ok(response)) throw new Error(apiMessage(response, 'API Key 暂未加载'));
    const list = asList(response.data);
    const result: AiApiKey[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapKey(list[i]));
    return result;
  }

  static async createKey(workspaceId: number, name: string): Promise<AiCreatedKey> {
    const response = await httpClient.post('/ai/workspaces/' + workspaceId.toString() + '/keys',
      JSON.stringify({ name: name }));
    if (!ok(response)) throw new Error(apiMessage(response, 'API Key 创建失败，请重试'));
    const data = parseObject(response.data) || {};
    const created = new AiCreatedKey();
    created.key = textOf(data, 'key', textOf(data, 'api_key'));
    const item = data['item'] as Record<string, Object> | null;
    if (item && typeof item === 'object') created.item = mapKey(item);
    return created;
  }

  static async setKeyStatus(workspaceId: number, keyId: number, status: number): Promise<void> {
    const path = '/ai/workspaces/' + workspaceId.toString() + '/keys/' + keyId.toString() + '/status';
    const response = await httpClient.post(path, JSON.stringify({ status: status }));
    if (!ok(response)) throw new Error(apiMessage(response, 'API Key 状态更新失败'));
  }

  static async revokeKey(workspaceId: number, keyId: number): Promise<void> {
    const path = '/ai/workspaces/' + workspaceId.toString() + '/keys/' + keyId.toString();
    const response = await httpClient.delete(path);
    if (!ok(response)) throw new Error(apiMessage(response, 'API Key 撤销失败'));
  }

  static async redeem(workspaceId: number, code: string): Promise<AiRedeemResult> {
    const response = await httpClient.post('/ai/workspaces/' + workspaceId.toString() + '/redeem',
      JSON.stringify({ code: code }));
    if (!ok(response)) throw new Error(apiMessage(response, '兑换码无效或已过期'));
    const data = parseObject(response.data) || {};
    const result = new AiRedeemResult();
    result.alreadyRedeemed = boolOf(data, 'already_redeemed');
    result.balanceCent = numOf(data, 'balance_cent');
    return result;
  }

  static async cancelSubscription(workspaceId: number): Promise<AiCancelResult> {
    const response = await httpClient.post('/ai/workspaces/' + workspaceId.toString() + '/subscription/cancel', '{}');
    if (!ok(response)) throw new Error(apiMessage(response, '取消订阅失败，请稍后重试'));
    const data = parseObject(response.data) || {};
    const result = new AiCancelResult();
    result.planName = textOf(data, 'plan_name', '月卡订阅');
    result.cycleEnd = textOf(data, 'current_cycle_end');
    return result;
  }

  static async plans(): Promise<AiPlan[]> {
    const response = await httpClient.get('/ai/plans');
    if (!ok(response)) return [];
    const list = asList(response.data);
    const result: AiPlan[] = [];
    for (let i = 0; i < list.length; i++) {
      const plan = mapPlan(list[i]);
      if (plan.status === 0) result.push(plan);
    }
    return result;
  }

  static async models(): Promise<AiModel[]> {
    const response = await httpClient.get('/ai/models');
    if (!ok(response)) return [];
    const list = asList(response.data);
    const result: AiModel[] = [];
    for (let i = 0; i < list.length; i++) result.push(mapModel(list[i]));
    return result;
  }

  static async entitlementProducts(): Promise<AiProduct[]> {
    const result: AiProduct[] = [];
    const kinds = ['CREDIT', 'SUBSCRIPTION'];
    for (let k = 0; k < kinds.length; k++) {
      const response = await httpClient.get('/catalog/products?kind=' + kinds[k] + '&limit=20');
      if (!ok(response)) continue;
      const list = asList(response.data);
      for (let i = 0; i < list.length; i++) result.push(mapProduct(list[i]));
    }
    return result;
  }
}
