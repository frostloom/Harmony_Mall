import { preferences } from '@kit.ArkData';

/**
 * Buyer / seller account mode, chosen on the login or signup page.
 * Persisted locally so the mode survives restarts and applies to Home/Profile/Signup.
 */
export class AccountModeManager {
  static readonly CUSTOMER: string = 'customer';
  static readonly SELLER: string = 'seller';
  private static store: preferences.Preferences | null = null;
  private static context: Context | null = null;

  static async init(context: Context): Promise<void> {
    AccountModeManager.context = context;
    let mode = AccountModeManager.CUSTOMER;
    try {
      AccountModeManager.store = await preferences.getPreferences(context, 'account_mode');
      const saved = await AccountModeManager.store.get('mode', AccountModeManager.CUSTOMER) as string;
      if (saved === AccountModeManager.SELLER || saved === AccountModeManager.CUSTOMER) mode = saved;
    } catch (_) {
      mode = AccountModeManager.CUSTOMER;
    }
    AppStorage.setOrCreate('accountMode', mode);
  }

  static getMode(): string {
    return AppStorage.get<string>('accountMode') || AccountModeManager.CUSTOMER;
  }

  static isSeller(): boolean {
    return AccountModeManager.getMode() === AccountModeManager.SELLER;
  }

  static async setMode(mode: string): Promise<boolean> {
    const next = mode === AccountModeManager.SELLER ? AccountModeManager.SELLER : AccountModeManager.CUSTOMER;
    AppStorage.setOrCreate('accountMode', next);
    try {
      if (!AccountModeManager.store && AccountModeManager.context) {
        AccountModeManager.store = await preferences.getPreferences(AccountModeManager.context, 'account_mode');
      }
      if (AccountModeManager.store) {
        await AccountModeManager.store.put('mode', next);
        await AccountModeManager.store.flush();
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
