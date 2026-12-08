import ProductItem from './ProductItem';

export class WaterFlowDataSource implements IDataSource {
  private dataArray: ProductItem[] = [];
  private listeners: DataChangeListener[] = [];

  public setDataArray(products: ProductItem[]): void {
    this.dataArray = products;
  }

  public appendData(products: ProductItem[]): void {
    this.dataArray = [...this.dataArray, ...products];
  }

  public totalCount(): number {
    return this.dataArray.length;
  }

  public getData(index: number): ProductItem {
    return this.dataArray[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (!this.listeners.includes(listener)) this.listeners.push(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const index = this.listeners.indexOf(listener);
    if (index >= 0) this.listeners.splice(index, 1);
  }

  public notifyDataReload(): void {
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
}
