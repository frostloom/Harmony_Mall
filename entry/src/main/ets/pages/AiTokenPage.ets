import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import {
  AiApi,
  AiAllowance,
  AiApiKey,
  AiModel,
  AiOverview,
  AiPlan,
  AiProduct,
  AiWorkspace,
  AiWorkspaceAccess
} from '../common/network/AiApi';
import { formatYuan } from '../common/utils/CatalogManager';
import { CartManager } from '../common/utils/CartManager';
import { IProductItem } from '../viewmodel/ProductItem';

@Entry
@Component
struct AiTokenPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State loading: boolean = true;
  @State workspaceLoading: boolean = false;
  @State error: string = '';
  @State notice: string = '';
  @State workspaces: AiWorkspace[] = [];
  @State selectedWorkspaceId: number = 0;
  @State access: AiWorkspaceAccess = new AiWorkspaceAccess();
  @State overview: AiOverview = new AiOverview();
  @State plans: AiPlan[] = [];
  @State models: AiModel[] = [];
  @State products: AiProduct[] = [];
  @State keys: AiApiKey[] = [];
  @State tab: string = 'recharge';
  @State newWorkspaceName: string = '';
  @State creatingWorkspace: boolean = false;
  @State redeemCode: string = '';
  @State redeeming: boolean = false;
  @State cancelling: boolean = false;
  @State keyName: string = '';
  @State creatingKey: boolean = false;
  @State createdKey: string = '';
  @State busyKeyId: number = 0;
  @State buyingId: number = 0;
  private request: number = 0;

  aboutToAppear(): void { this.loadAll(); }
  aboutToDisappear(): void { this.request += 1; }

  private async loadAll(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const workspaceList = await AiApi.workspaces();
      if (request !== this.request) return;
      this.workspaces = workspaceList;
      if (workspaceList.length === 0) {
        this.loading = false;
        return;
      }
      if (!workspaceList.some((item: AiWorkspace) => item.workspaceId === this.selectedWorkspaceId)) {
        this.selectedWorkspaceId = workspaceList[0].workspaceId;
      }
      const planList = await AiApi.plans();
      const modelList = await AiApi.models();
      const productList = await AiApi.entitlementProducts();
      if (request !== this.request) return;
      this.plans = planList;
      this.models = modelList;
      this.products = productList;
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      if (request === this.request) this.error = (err as Error).message || 'AI 服务暂未加载，请重试';
    } finally {
      if (request === this.request) this.loading = false;
    }
  }

  private async loadWorkspace(workspaceId: number): Promise<void> {
    this.workspaceLoading = true;
    this.error = '';
    try {
      const access = await AiApi.access(workspaceId);
      const overview = await AiApi.overview(workspaceId);
      const keyList = access.canManageKeys ? await AiApi.keys(workspaceId) : [];
      this.access = access;
      this.overview = overview;
      this.keys = keyList;
    } catch (err) {
      this.error = (err as Error).message || '工作空间信息暂未加载';
    } finally {
      this.workspaceLoading = false;
    }
  }

  private selectWorkspace(workspaceId: number): void {
    if (this.selectedWorkspaceId === workspaceId) return;
    this.selectedWorkspaceId = workspaceId;
    this.createdKey = '';
    this.notice = '';
    this.loadWorkspace(workspaceId);
  }

  private currentWorkspace(): AiWorkspace | null {
    return this.workspaces.find((item: AiWorkspace) => item.workspaceId === this.selectedWorkspaceId) || null;
  }

  private workspaceLabel(item: AiWorkspace): string {
    if (item.kind === 'PERSONAL') return '个人空间';
    return item.name;
  }

  private money(cents: number): string {
    return '¥' + (cents / 100).toFixed(2);
  }

  private planName(planId: number): string {
    const plan = this.plans.find((item: AiPlan) => item.id === planId);
    return plan ? plan.name : '套餐 #' + planId.toString();
  }

  private dateLabel(value: string): string {
    if (!value) return '';
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return value;
    const year = date.getFullYear().toString();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return year + '-' + month + '-' + day;
  }

  private keyStatusLabel(status: number): string {
    if (status === 0) return '启用';
    if (status === 1) return '停用';
    return '已撤销';
  }

  private async createWorkspace(): Promise<void> {
    const name = this.newWorkspaceName.trim();
    if (name.length === 0 || this.creatingWorkspace) return;
    this.creatingWorkspace = true;
    this.error = '';
    try {
      const created = await AiApi.createWorkspace(name);
      this.newWorkspaceName = '';
      this.notice = '工作空间已创建';
      const list = await AiApi.workspaces();
      this.workspaces = list;
      const target = created.workspaceId > 0 ? created.workspaceId : (list.length > 0 ? list[list.length - 1].workspaceId : 0);
      if (target > 0) {
        this.selectedWorkspaceId = target;
        await this.loadWorkspace(target);
      }
    } catch (err) {
      this.error = (err as Error).message || '工作空间创建失败，请重试';
    } finally {
      this.creatingWorkspace = false;
    }
  }

  private async redeem(): Promise<void> {
    const code = this.redeemCode.trim();
    if (code.length === 0 || this.redeeming || this.selectedWorkspaceId <= 0) return;
    this.redeeming = true;
    this.error = '';
    this.notice = '';
    try {
      const result = await AiApi.redeem(this.selectedWorkspaceId, code);
      this.redeemCode = '';
      this.notice = result.alreadyRedeemed
        ? '该兑换码已兑换到当前工作空间'
        : '兑换成功，当前余额 ' + this.money(result.balanceCent);
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      this.error = (err as Error).message || '兑换失败，请检查兑换码';
    } finally {
      this.redeeming = false;
    }
  }

  private async cancelSubscription(): Promise<void> {
    if (this.cancelling || this.selectedWorkspaceId <= 0) return;
    this.cancelling = true;
    this.error = '';
    this.notice = '';
    try {
      const result = await AiApi.cancelSubscription(this.selectedWorkspaceId);
      this.notice = '已取消' + result.planName + '自动续费' +
        (result.cycleEnd ? '，当期有效至 ' + this.dateLabel(result.cycleEnd) : '');
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      this.error = (err as Error).message || '取消订阅失败，请重试';
    } finally {
      this.cancelling = false;
    }
  }

  private async createKey(): Promise<void> {
    if (this.creatingKey || this.selectedWorkspaceId <= 0 || !this.access.canManageKeys) return;
    this.creatingKey = true;
    this.error = '';
    this.notice = '';
    this.createdKey = '';
    try {
      const created = await AiApi.createKey(this.selectedWorkspaceId, this.keyName.trim() || 'Harmony_Mall');
      this.createdKey = created.key;
      this.keyName = '';
      this.notice = 'API Key 已创建，请立即保存，只显示一次';
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      this.error = (err as Error).message || 'API Key 创建失败，请重试';
    } finally {
      this.creatingKey = false;
    }
  }

  private async toggleKey(key: AiApiKey): Promise<void> {
    if (this.busyKeyId !== 0 || this.selectedWorkspaceId <= 0) return;
    this.busyKeyId = key.id;
    this.error = '';
    try {
      const next = key.status === 0 ? 1 : 0;
      await AiApi.setKeyStatus(this.selectedWorkspaceId, key.id, next);
      this.notice = next === 0 ? 'API Key 已启用' : 'API Key 已停用';
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      this.error = (err as Error).message || 'API Key 状态更新失败';
    } finally {
      this.busyKeyId = 0;
    }
  }

  private async revokeKey(key: AiApiKey): Promise<void> {
    if (this.busyKeyId !== 0 || this.selectedWorkspaceId <= 0) return;
    this.busyKeyId = key.id;
    this.error = '';
    try {
      await AiApi.revokeKey(this.selectedWorkspaceId, key.id);
      this.notice = 'API Key 已撤销';
      await this.loadWorkspace(this.selectedWorkspaceId);
    } catch (err) {
      this.error = (err as Error).message || 'API Key 撤销失败';
    } finally {
      this.busyKeyId = 0;
    }
  }

  private async buyProduct(product: AiProduct): Promise<void> {
    if (this.buyingId !== 0) return;
    this.buyingId = product.productId;
    this.error = '';
    try {
      const item: IProductItem = {
        id: 'product_' + product.productId.toString(),
        productId: product.productId,
        skuId: product.skuId,
        image_url: $r('app.media.haowu_brand_mark'),
        name: product.name,
        discount: product.kind === 'SUBSCRIPTION' ? 'AI 月卡订阅' : 'AI Token 充值',
        price: formatYuan(product.priceCents),
        promotion: 'AI 权益',
        bonus_points: '',
        categoryId: 2,
        description: product.spec || product.description,
        colors: ['默认'],
        capacities: ['默认'],
        rawPriceCents: product.priceCents,
        entitlementKind: product.kind
      };
      const added = await CartManager.addToCart(item, 1, '默认', '默认');
      if (!added) {
        this.error = '加入购物车失败，请稍后重试';
        return;
      }
      AppStorage.setOrCreate('checkoutWorkspaceId', this.selectedWorkspaceId);
      this.getUIContext().getPromptAction().showToast({ message: '已加入购物车，去结算' });
      await router.pushUrl({ url: 'pages/MainPage', params: { tabIndex: 3 } });
    } catch (err) {
      this.error = (err as Error).message || '购买失败，请重试';
    } finally {
      this.buyingId = 0;
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('AI 服务').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('Token 充值 · 月卡订阅 · API Key').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button('小奶客服', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
        .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12).padding({ left: 12, right: 12 })
        .onClick(() => router.pushUrl({ url: 'pages/AiServicePage' }))
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private walletHero() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Column({ space: 3 }) {
          Text(this.currentWorkspace() ? this.workspaceLabel(this.currentWorkspace() as AiWorkspace) : 'AI 工作空间')
            .fontSize(this.careMode ? 18 : 14).fontColor('#FFE8DB').maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          Text(this.money(this.overview.balanceCent)).fontSize(this.careMode ? 38 : 34).fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
          Text('账本余额 ' + this.money(this.overview.ledgerBalanceCent)).fontSize(this.careMode ? 16 : 12)
            .fontColor('#FFE8DB')
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text(this.access.role || 'MEMBER').fontSize(this.careMode ? 15 : 11).fontColor(Color.White)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 }).backgroundColor('#33FFFFFF').borderRadius(10)
      }.width('100%')
      if (this.overview.subscriptionPlanId > 0) {
        Column({ space: 4 }) {
          Row({ space: 8 }) {
            Text('当前订阅：' + this.planName(this.overview.subscriptionPlanId)).fontSize(this.careMode ? 17 : 13)
              .fontWeight(FontWeight.Medium).fontColor(Color.White).layoutWeight(1)
            Text(this.overview.subscriptionAutoRenew ? '自动续费中' : '已取消续费').fontSize(this.careMode ? 14 : 11)
              .fontColor(Color.White).padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor('#33FFFFFF').borderRadius(8)
          }.width('100%')
          if (this.overview.subscriptionCycleEnd.length > 0) {
            Text('当期有效至 ' + this.dateLabel(this.overview.subscriptionCycleEnd)).fontSize(this.careMode ? 15 : 11)
              .fontColor('#FFE8DB').width('100%')
          }
          if (this.overview.allowance.length > 0) {
            ForEach(this.overview.allowance, (item: AiAllowance) => {
              Text(item.tier + '额度：剩余 ' + item.remaining.toString() + ' / ' + item.quota.toString() + ' tokens')
                .fontSize(this.careMode ? 15 : 11).fontColor('#FFE8DB').width('100%')
            }, (item: AiAllowance) => item.tier)
          }
        }.width('100%').padding(12).backgroundColor('#1A000000').borderRadius(12)
      }
      Row({ space: 8 }) {
        Button(this.tab === 'recharge' ? '充值' : '去充值', { type: ButtonType.Normal }).height(38)
          .fontSize(this.careMode ? 16 : 13).fontColor(T.accent).backgroundColor(Color.White).borderRadius(10)
          .padding({ left: 14, right: 14 }).onClick(() => this.tab = 'recharge')
        Button('套餐', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 13)
          .fontColor(Color.White).backgroundColor('#33FFFFFF').borderRadius(10).padding({ left: 14, right: 14 })
          .onClick(() => this.tab = 'plans')
        Button('密钥', { type: ButtonType.Normal }).height(38).fontSize(this.careMode ? 16 : 13)
          .fontColor(Color.White).backgroundColor('#33FFFFFF').borderRadius(10).padding({ left: 14, right: 14 })
          .onClick(() => this.tab = 'keys')
      }.width('100%')
    }.width('100%').padding(16).borderRadius(20)
      .linearGradient({ angle: 135, colors: [['#CF461C', 0], ['#E8732D', 1]] })
      .shadow({ color: '#22000000', radius: 16, offsetY: 6 })
  }

  @Builder
  private workspaceRow() {
    Column({ space: 8 }) {
      if (this.workspaces.length > 1) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.workspaces, (item: AiWorkspace) => {
              Button(this.workspaceLabel(item), { type: ButtonType.Normal }).height(36)
                .fontSize(this.careMode ? 16 : 12)
                .fontColor(this.selectedWorkspaceId === item.workspaceId ? T.white : T.text)
                .backgroundColor(this.selectedWorkspaceId === item.workspaceId ? T.accent : T.white)
                .borderRadius(10).padding({ left: 12, right: 12 })
                .onClick(() => this.selectWorkspace(item.workspaceId))
            }, (item: AiWorkspace) => item.workspaceId.toString())
          }
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
      }
      Row({ space: 8 }) {
        TextInput({ placeholder: '新建团队工作空间', text: this.newWorkspaceName }).layoutWeight(1).height(42)
          .fontSize(this.careMode ? 17 : 14).backgroundColor(T.white).borderRadius(12).padding({ left: 12, right: 12 })
          .onChange((value: string) => { this.newWorkspaceName = value; })
        Button(this.creatingWorkspace ? '创建中…' : '新建', { type: ButtonType.Normal }).height(42)
          .fontSize(this.careMode ? 16 : 13).fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12)
          .padding({ left: 14, right: 14 }).enabled(!this.creatingWorkspace).onClick(() => this.createWorkspace())
      }.width('100%')
    }.width('100%')
  }

  @Builder
  private tabButton(label: string, value: string) {
    Button(label, { type: ButtonType.Normal }).layoutWeight(1).height(this.careMode ? 46 : 38)
      .fontSize(this.careMode ? 17 : 13)
      .fontColor(this.tab === value ? T.accent : T.muted)
      .backgroundColor(this.tab === value ? T.accentSoft : T.white).borderRadius(12)
      .onClick(() => this.tab = value)
  }

  @Builder
  private rechargeView() {
    Column({ space: 12 }) {
      if (this.access.canManageBilling) {
        Column({ space: 8 }) {
          Text('余额兑换码').fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
          Row({ space: 8 }) {
            TextInput({ placeholder: '输入兑换码 AGV-…', text: this.redeemCode }).layoutWeight(1).height(42)
              .fontSize(this.careMode ? 17 : 14).backgroundColor(T.background).borderRadius(12).padding({ left: 12, right: 12 })
              .onChange((value: string) => { this.redeemCode = value; })
            Button(this.redeeming ? '兑换中…' : '兑换余额', { type: ButtonType.Normal }).height(42)
              .fontSize(this.careMode ? 16 : 13).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
              .padding({ left: 14, right: 14 }).enabled(!this.redeeming && this.redeemCode.trim().length > 0)
              .onClick(() => this.redeem())
          }.width('100%')
        }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
      } else {
        Text('当前角色仅可查看账单，兑换码与订阅由工作空间 OWNER 操作')
          .fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%').padding(12)
          .backgroundColor(T.white).borderRadius(12)
      }
      if (this.products.length === 0) {
        Column({ space: 8 }) {
          Image($r('app.media.orange_ui_package')).width(56).height(56).opacity(0.6)
          Text('暂无上架的 AI 权益商品').fontSize(this.careMode ? 19 : 15).fontColor(T.text)
          Text('上架 AI 余额充值或月卡商品后会显示在这里').fontSize(this.careMode ? 16 : 13).fontColor(T.muted)
        }.width('100%').padding({ top: 32, bottom: 32 }).backgroundColor(T.white).borderRadius(16)
          .justifyContent(FlexAlign.Center)
      } else {
        ForEach(this.products, (product: AiProduct) => {
          Column({ space: 10 }) {
            Row({ space: 8 }) {
              Text(product.kind === 'SUBSCRIPTION' ? '月卡订阅' : 'AI 余额').fontSize(this.careMode ? 15 : 11)
                .fontColor(T.accent).padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor(T.accentSoft).borderRadius(8)
              Text(product.name).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold).fontColor(T.text)
                .layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            }.width('100%').alignItems(VerticalAlign.Top)
            if (product.spec.length > 0) {
              Text(product.spec).fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
            }
            Row({ space: 8 }) {
              Text(formatYuan(product.priceCents)).fontSize(this.careMode ? 24 : 20).fontWeight(FontWeight.Bold).fontColor(T.accent)
              Blank()
              Button(this.buyingId === product.productId ? '加入中…' : (this.access.canManageBilling ? '购买并结算' : '查看'),
                { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13).fontColor(T.white)
                .backgroundColor(this.access.canManageBilling ? T.accent : T.muted).borderRadius(12)
                .padding({ left: 16, right: 16 }).enabled(this.buyingId === 0)
                .onClick(() => {
                  if (this.access.canManageBilling) this.buyProduct(product);
                  else this.getUIContext().getPromptAction().showToast({ message: '仅 OWNER 可购买权益' });
                })
            }.width('100%').alignItems(VerticalAlign.Center)
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
        }, (product: AiProduct) => product.productId.toString())
      }
    }.width('100%')
  }

  @Builder
  private plansView() {
    if (this.plans.length === 0) {
      Column({ space: 8 }) {
        Image($r('app.media.orange_ui_package')).width(56).height(56).opacity(0.6)
        Text('暂无套餐').fontSize(this.careMode ? 19 : 15).fontColor(T.text)
      }.width('100%').padding(32).backgroundColor(T.white).borderRadius(16).justifyContent(FlexAlign.Center)
    } else {
      Column({ space: 12 }) {
        ForEach(this.plans, (plan: AiPlan) => {
          Column({ space: 8 }) {
            Row() {
              Text(plan.name).fontSize(this.careMode ? 20 : 17).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
              Text('¥' + plan.priceCents / 100 + ' / ' + plan.validityDays.toString() + '天')
                .fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.accent)
            }.width('100%')
            Text('额度每 ' + plan.refreshHours.toString() + ' 小时刷新 · 周期额度 ¥' +
              (plan.cycleQuotaCents / 100).toString()).fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
            if (plan.allowedModels.length > 0) {
              Text('适用模型：' + plan.allowedModels.join('、')).fontSize(this.careMode ? 15 : 12)
                .fontColor(T.muted).width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            Button('订购月卡', { type: ButtonType.Normal }).height(40).fontSize(this.careMode ? 17 : 13)
              .fontColor(T.white).backgroundColor(T.accent).borderRadius(12).padding({ left: 16, right: 16 })
              .onClick(() => {
                this.tab = 'recharge';
                this.getUIContext().getPromptAction().showToast({ message: '在充值页选择月卡商品下单' });
              })
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
            .alignItems(HorizontalAlign.Start)
        }, (plan: AiPlan) => plan.id.toString())
        if (this.overview.subscriptionPlanId > 0 && this.overview.subscriptionAutoRenew && this.access.canManageBilling) {
          Button(this.cancelling ? '处理中…' : '取消当前订阅自动续费', { type: ButtonType.Normal }).width('100%').height(44)
            .fontSize(this.careMode ? 17 : 14).fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(12)
            .enabled(!this.cancelling).onClick(() => this.cancelSubscription())
        }
      }.width('100%')
    }
  }

  @Builder
  private modelsView() {
    if (this.models.length === 0) {
      Column({ space: 8 }) {
        Image($r('app.media.orange_ball')).width(56).height(56).opacity(0.6)
        Text('暂无可用模型').fontSize(this.careMode ? 19 : 15).fontColor(T.text)
      }.width('100%').padding(32).backgroundColor(T.white).borderRadius(16).justifyContent(FlexAlign.Center)
    } else {
      Column({ space: 12 }) {
        ForEach(this.models, (model: AiModel) => {
          Column({ space: 6 }) {
            Row({ space: 8 }) {
              Text(model.name).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
              Text(model.vendor).fontSize(this.careMode ? 15 : 11).fontColor(T.accent)
                .padding({ left: 8, right: 8, top: 3, bottom: 3 }).backgroundColor(T.accentSoft).borderRadius(8)
            }.width('100%')
            Text(model.modelId).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).width('100%')
            Row({ space: 10 }) {
              Text('输入 ' + formatYuan(model.inputPriceCent) + '/M').fontSize(this.careMode ? 15 : 12).fontColor(T.text)
              Text('输出 ' + formatYuan(model.outputPriceCent) + '/M').fontSize(this.careMode ? 15 : 12).fontColor(T.text)
            }.width('100%')
            if (model.contextLen > 0) {
              Text('上下文 ' + (model.contextLen / 1000).toString() + 'K tokens').fontSize(this.careMode ? 15 : 12)
                .fontColor(T.muted).width('100%')
            }
            if (model.tags.length > 0) {
              Text(model.tags.join(' · ')).fontSize(this.careMode ? 15 : 12).fontColor(T.muted).width('100%')
            }
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
            .alignItems(HorizontalAlign.Start)
        }, (model: AiModel) => model.id.toString())
      }.width('100%')
    }
  }

  @Builder
  private keysView() {
    Column({ space: 12 }) {
      if (!this.access.canManageKeys) {
        Text('当前角色无权管理 API Key').fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
          .padding(12).backgroundColor(T.white).borderRadius(12)
      } else {
        Column({ space: 8 }) {
          Text('创建 API Key').fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Bold).fontColor(T.text).width('100%')
          Row({ space: 8 }) {
            TextInput({ placeholder: 'Key 名称，例如 Harmony_Mall', text: this.keyName }).layoutWeight(1).height(42)
              .fontSize(this.careMode ? 17 : 14).backgroundColor(T.background).borderRadius(12).padding({ left: 12, right: 12 })
              .onChange((value: string) => { this.keyName = value; })
            Button(this.creatingKey ? '创建中…' : '创建', { type: ButtonType.Normal }).height(42)
              .fontSize(this.careMode ? 16 : 13).fontColor(T.white).backgroundColor(T.accent).borderRadius(12)
              .padding({ left: 16, right: 16 }).enabled(!this.creatingKey).onClick(() => this.createKey())
          }.width('100%')
          if (this.createdKey.length > 0) {
            Text('新 API Key（只显示一次）：\n' + this.createdKey).fontSize(this.careMode ? 16 : 13).fontColor(T.heroText)
              .padding(12).backgroundColor(T.hero).borderRadius(12).width('100%').copyOption(CopyOptions.LocalDevice)
          }
        }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
      }
      if (this.keys.length === 0) {
        Text('还没有 API Key').fontSize(this.careMode ? 16 : 13).fontColor(T.muted).width('100%')
          .padding(16).backgroundColor(T.white).borderRadius(12).textAlign(TextAlign.Center)
      } else {
        ForEach(this.keys, (key: AiApiKey) => {
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Text(key.name).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Medium).fontColor(T.text).layoutWeight(1)
              Text(this.keyStatusLabel(key.status)).fontSize(this.careMode ? 15 : 12)
                .fontColor(key.status === 0 ? T.accent : T.muted)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .backgroundColor(key.status === 0 ? T.accentSoft : T.background).borderRadius(8)
            }.width('100%')
            Text('前缀 ' + key.keyPrefix + ' · 创建于 ' + this.dateLabel(key.createdAt)).fontSize(this.careMode ? 15 : 12)
              .fontColor(T.muted).width('100%')
            Row({ space: 8 }) {
              Button(key.status === 0 ? '停用' : '启用', { type: ButtonType.Normal }).layoutWeight(1).height(38)
                .fontSize(this.careMode ? 16 : 13).fontColor(T.text).backgroundColor(T.background).borderRadius(10)
                .enabled(this.busyKeyId === 0 && this.access.canManageKeys).onClick(() => this.toggleKey(key))
              Button('撤销', { type: ButtonType.Normal }).layoutWeight(1).height(38).fontSize(this.careMode ? 16 : 13)
                .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10)
                .enabled(this.busyKeyId === 0 && this.access.canManageKeys).onClick(() => this.revokeKey(key))
            }.width('100%')
          }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
        }, (key: AiApiKey) => key.id.toString() + key.status.toString())
      }
    }.width('100%')
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载 AI 服务…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.error.length > 0) {
              Text(this.error).fontSize(this.careMode ? 17 : 13).fontColor(T.accent).width('100%')
                .padding(12).backgroundColor(T.accentSoft).borderRadius(12)
            }
            if (this.notice.length > 0) {
              Text(this.notice).fontSize(this.careMode ? 17 : 13).fontColor(T.heroText).width('100%')
                .padding(12).backgroundColor(T.hero).borderRadius(12)
            }
            if (this.workspaces.length > 0) {
              this.walletHero()
              this.workspaceRow()
              if (this.workspaceLoading) {
                Row({ space: 8 }) {
                  LoadingProgress().width(24).height(24).color(T.accent)
                  Text('正在刷新工作空间…').fontSize(this.careMode ? 16 : 13).fontColor(T.muted)
                }.width('100%').justifyContent(FlexAlign.Center).padding(8)
              }
              Row({ space: 8 }) {
                this.tabButton('充值', 'recharge')
                this.tabButton('套餐', 'plans')
                this.tabButton('模型', 'models')
                this.tabButton('密钥', 'keys')
              }.width('100%')
              if (this.tab === 'recharge') {
                this.rechargeView()
              } else if (this.tab === 'plans') {
                this.plansView()
              } else if (this.tab === 'models') {
                this.modelsView()
              } else {
                this.keysView()
              }
            } else {
              Column({ space: 12 }) {
                Image($r('app.media.orange_ball')).width(64).height(64).opacity(0.6)
                Text('AI 服务暂未就绪').fontSize(this.careMode ? 20 : 16).fontColor(T.text)
                Button('重试', { type: ButtonType.Normal }).height(42).fontSize(this.careMode ? 17 : 14).fontColor(T.white)
                  .backgroundColor(T.accent).borderRadius(12).padding({ left: 20, right: 20 }).onClick(() => this.loadAll())
              }.width('100%').padding(32).backgroundColor(T.white).borderRadius(18).justifyContent(FlexAlign.Center)
            }
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 20 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
