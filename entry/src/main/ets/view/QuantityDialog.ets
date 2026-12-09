import { Theme as T } from '../common/constants/Theme';
import { quantityFromDraft } from '../viewmodel/CheckoutSummary';

@CustomDialog
export default struct QuantityDialog {
  controller: CustomDialogController;
  initialQuantity: number = 1;
  onConfirm: (quantity: number) => Promise<boolean> = async () => false;
  @StorageProp('careMode') careMode: boolean = false;
  @State private quantityText: string = '1';
  @State private saving: boolean = false;

  aboutToAppear(): void { this.quantityText = this.initialQuantity.toString(); }

  private cancel(): void {
    if (!this.saving) this.controller.close();
  }

  private async confirm(): Promise<void> {
    if (this.saving) return;
    const quantity = quantityFromDraft(this.quantityText, this.initialQuantity);
    this.quantityText = quantity.toString();
    if (quantity === this.initialQuantity) { this.controller.close(); return; }
    this.saving = true;
    try {
      if (await this.onConfirm(quantity)) this.controller.close();
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '数量未保存，请重试' });
    } finally { this.saving = false; }
  }

  build() {
    Column({ space: 16 }) {
      Text('修改数量').fontSize(this.careMode ? 25 : 20).fontWeight(FontWeight.Bold).fontColor(T.text)
      Text('请输入1至99件').fontSize(this.careMode ? 18 : 14).fontColor(T.muted)
      TextInput({ text: this.quantityText }).type(InputType.Number).enterKeyType(EnterKeyType.Done)
        .maxLength(Math.max(3, this.initialQuantity.toString().length)).defaultFocus(true)
        .fontSize(this.careMode ? 24 : 20).fontColor(T.text).textAlign(TextAlign.Center)
        .width('100%').height(52).backgroundColor(T.background).borderRadius(10)
        .accessibilityText('商品数量，1至99件').enabled(!this.saving)
        .onChange((value: string) => this.quantityText = value)
        .onSubmit(() => this.confirm())
      Row({ space: 12 }) {
        Button('取消').layoutWeight(1).height(48).fontSize(this.careMode ? 20 : 16)
          .fontColor(T.text).backgroundColor(T.background).enabled(!this.saving).onClick(() => this.cancel())
        Button(this.saving ? '保存中…' : '确定').layoutWeight(1).height(48).fontSize(this.careMode ? 20 : 16)
          .fontColor(T.white).backgroundColor(T.accent).enabled(!this.saving).onClick(() => this.confirm())
      }.width('100%')
    }.width('90%').constraintSize({ maxWidth: 400 }).padding(20).backgroundColor(T.white).borderRadius(20)
  }
}
