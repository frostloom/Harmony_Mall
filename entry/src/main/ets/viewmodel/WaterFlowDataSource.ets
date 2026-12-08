import { ProductRow } from './ProductRow';

export class WaterFlowDataSource implements IDataSource {
  private dataArray: ProductRow[] = [];
  private listeners: DataChangeListener[] = [];

  public setDataArray(rows: ProductRow[]): void {
    this.dataArray = rows;
  }

  public appendData(rows: ProductRow[]): void {
    this.dataArray = [...this.dataArray, ...rows];
  }

  public totalCount(): number {
    return this.dataArray.length;
  }

  public getData(index: number): ProductRow {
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