import router from '@ohos.router';
import { Theme as T } from '../common/constants/Theme';
import { AddressForm, AddressItem, CustomerExtrasApi } from '../common/network/MarketApi';

@Entry
@Component
struct AddressListPage {
  @StorageProp('careMode') careMode: boolean = false;
  @StorageProp('topRectHeight') topInset: number = 0;
  @StorageProp('bottomRectHeight') bottomInset: number = 0;
  @State addresses: AddressItem[] = [];
  @State loading: boolean = true;
  @State saving: boolean = false;
  @State error: string = '';
  @State notice: string = '';
  @State editingId: number = 0;
  @State editingVersion: number = 0;
  @State recipient: string = '';
  @State phone: string = '';
  @State province: string = '';
  @State city: string = '';
  @State district: string = '';
  @State detail: string = '';
  @State label: string = '';
  @State isDefault: boolean = false;
  private request: number = 0;

  aboutToAppear(): void { this.load(); }
  onPageShow(): void { this.load(); }
  aboutToDisappear(): void { this.request += 1; }

  private async load(): Promise<void> {
    const request = ++this.request;
    this.loading = true;
    this.error = '';
    try {
      const list = await CustomerExtrasApi.addresses();
      if (request === this.request) this.addresses = list;
    } catch (err) {
      if (request === this.request) this.error = (err as Error).message || '地址暂未加载，请重试';
    } finally {
      if (request === this.request) this.loading = false;
    }
  }

  private resetForm(): void {
    this.editingId = 0;
    this.editingVersion = 0;
    this.recipient = '';
    this.phone = '';
    this.province = '';
    this.city = '';
    this.district = '';
    this.detail = '';
    this.label = '';
    this.isDefault = false;
  }

  private edit(item: AddressItem): void {
    this.editingId = item.addressId;
    this.editingVersion = item.version;
    this.recipient = item.recipient;
    this.phone = item.phone;
    this.province = item.province;
    this.city = item.city;
    this.district = item.district;
    this.detail = item.detail;
    this.label = item.label;
    this.isDefault = item.isDefault;
    this.notice = '';
  }

  private async save(): Promise<void> {
    if (this.saving) return;
    if (this.recipient.trim().length === 0 || this.phone.trim().length === 0 || this.detail.trim().length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写收件人、手机号和详细地址' });
      return;
    }
    this.saving = true;
    this.error = '';
    this.notice = '';
    const form = new AddressForm();
    form.recipient = this.recipient.trim();
    form.phone = this.phone.trim();
    form.province = this.province.trim();
    form.city = this.city.trim();
    form.district = this.district.trim();
    form.detail = this.detail.trim();
    form.label = this.label.trim();
    form.isDefault = this.isDefault;
    try {
      if (this.editingId > 0) {
        await CustomerExtrasApi.updateAddress(this.editingId, form, this.editingVersion);
        this.notice = '收货地址已更新';
      } else {
        await CustomerExtrasApi.createAddress(form);
        this.notice = '收货地址已添加';
      }
      this.resetForm();
      await this.load();
    } catch (err) {
      this.error = (err as Error).message || '地址保存失败，请重试';
    } finally {
      this.saving = false;
    }
  }

  private confirmDelete(item: AddressItem): void {
    this.getUIContext().getPromptAction().showDialog({
      title: '删除地址',
      message: '确定删除「' + item.recipient + ' ' + item.fullAddress() + '」吗？',
      buttons: [
        { text: '取消', color: T.muted },
        { text: '删除', color: T.accent }
      ]
    }).then((result) => {
      if (result.index === 1) this.remove(item.addressId);
    });
  }

  private async remove(addressId: number): Promise<void> {
    this.error = '';
    try {
      await CustomerExtrasApi.deleteAddress(addressId);
      this.notice = '收货地址已删除';
      if (this.editingId === addressId) this.resetForm();
      await this.load();
    } catch (err) {
      this.error = (err as Error).message || '地址删除失败，请重试';
    }
  }

  @Builder
  private pageToolbar() {
    Row({ space: 8 }) {
      Button('‹', { type: ButtonType.Normal }).width(44).height(48).padding(0).fontSize(32)
        .fontColor(T.text).backgroundColor(Color.Transparent).accessibilityText('返回').onClick(() => router.back())
      Column({ space: 1 }) {
        Text('收货地址').fontSize(this.careMode ? 25 : 22).fontWeight(FontWeight.Bold).fontColor(T.text)
        if (!this.careMode) {
          Text('管理常用收货地址，下单时自动带入').fontSize(11).fontColor(T.muted)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
    }.width('100%').padding({ left: 8, right: 16, top: this.getUIContext().px2vp(this.topInset) + 4, bottom: 8 })
      .backgroundColor(T.header)
  }

  @Builder
  private inputField(placeholder: string, value: string, field: string, numeric: boolean = false) {
    TextInput({ placeholder: placeholder, text: value }).width('100%').height(44)
      .fontSize(this.careMode ? 17 : 14).type(numeric ? InputType.PhoneNumber : InputType.Normal)
      .backgroundColor(T.background).borderRadius(12).padding({ left: 12, right: 12 })
      .onChange((next: string) => {
        if (field === 'recipient') this.recipient = next;
        else if (field === 'phone') this.phone = next;
        else if (field === 'province') this.province = next;
        else if (field === 'city') this.city = next;
        else if (field === 'district') this.district = next;
        else if (field === 'label') this.label = next;
        else if (field === 'detail') this.detail = next;
      })
  }

  @Builder
  private formCard() {
    Column({ space: 10 }) {
      Row() {
        Text(this.editingId > 0 ? '编辑收货地址' : '新增收货地址').fontSize(this.careMode ? 20 : 16)
          .fontWeight(FontWeight.Bold).fontColor(T.text).layoutWeight(1)
        if (this.editingId > 0) {
          Button('取消编辑', { type: ButtonType.Normal }).height(32).fontSize(this.careMode ? 15 : 12)
            .fontColor(T.muted).backgroundColor(T.background).borderRadius(8).padding({ left: 10, right: 10 })
            .onClick(() => this.resetForm())
        }
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 8 }) {
        Column() { this.inputField('收件人', this.recipient, 'recipient') }.layoutWeight(1)
        Column() { this.inputField('手机号', this.phone, 'phone', true) }.layoutWeight(1)
      }.width('100%')
      Row({ space: 8 }) {
        Column() { this.inputField('省', this.province, 'province') }.layoutWeight(1)
        Column() { this.inputField('市', this.city, 'city') }.layoutWeight(1)
      }.width('100%')
      Row({ space: 8 }) {
        Column() { this.inputField('区/县', this.district, 'district') }.layoutWeight(1)
        Column() { this.inputField('标签（家/公司）', this.label, 'label') }.layoutWeight(1)
      }.width('100%')
      this.inputField('详细地址（街道、门牌号）', this.detail, 'detail')
      Row({ space: 8 }) {
        Text('设为默认地址').fontSize(this.careMode ? 17 : 14).fontColor(T.text).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.isDefault })
          .selectedColor(T.accent).onChange((checked: boolean) => { this.isDefault = checked; })
      }.width('100%').alignItems(VerticalAlign.Center)
      Button(this.saving ? '保存中…' : (this.editingId > 0 ? '保存修改' : '保存地址'), { type: ButtonType.Normal })
        .width('100%').height(46).fontSize(this.careMode ? 18 : 15).fontWeight(FontWeight.Medium).fontColor(T.white)
        .backgroundColor(T.accent).borderRadius(14).enabled(!this.saving).onClick(() => this.save())
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(18).border({ width: 0.5, color: T.border })
  }

  @Builder
  private addressCard(item: AddressItem) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(item.recipient).fontSize(this.careMode ? 19 : 16).fontWeight(FontWeight.Bold).fontColor(T.text)
        Text(item.phone).fontSize(this.careMode ? 17 : 14).fontColor(T.text).layoutWeight(1)
        if (item.isDefault) {
          Text('默认').fontSize(this.careMode ? 15 : 11).fontColor(T.accent).padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(T.accentSoft).borderRadius(8)
        }
        if (item.label.length > 0) {
          Text(item.label).fontSize(this.careMode ? 15 : 11).fontColor(T.muted).padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(T.background).borderRadius(8)
        }
      }.width('100%').alignItems(VerticalAlign.Center)
      Text(item.fullAddress()).fontSize(this.careMode ? 17 : 14).fontColor(T.muted).width('100%')
        .lineHeight(this.careMode ? 25 : 20)
      Row({ space: 8 }) {
        Button('编辑', { type: ButtonType.Normal }).layoutWeight(1).height(38).fontSize(this.careMode ? 16 : 13)
          .fontColor(T.text).backgroundColor(T.background).borderRadius(10).onClick(() => this.edit(item))
        Button('删除', { type: ButtonType.Normal }).layoutWeight(1).height(38).fontSize(this.careMode ? 16 : 13)
          .fontColor(T.accent).backgroundColor(T.accentSoft).borderRadius(10).onClick(() => this.confirmDelete(item))
      }.width('100%')
    }.width('100%').padding(14).backgroundColor(T.white).borderRadius(16).border({ width: 0.5, color: T.border })
  }

  build() {
    Column() {
      this.pageToolbar()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(40).height(40).color(T.accent)
          Text('正在加载收货地址…').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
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
            this.formCard()
            if (this.addresses.length === 0) {
              Text('还没有收货地址，先添加一个吧').fontSize(this.careMode ? 17 : 14).fontColor(T.muted).width('100%')
                .textAlign(TextAlign.Center).padding({ top: 20, bottom: 20 })
            } else {
              ForEach(this.addresses, (item: AddressItem) => {
                this.addressCard(item)
              }, (item: AddressItem) => item.addressId.toString() + item.version.toString())
            }
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 20 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
      }
    }.width('100%').height('100%').backgroundColor(T.background)
  }
}
