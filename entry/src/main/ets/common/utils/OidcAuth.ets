/**
 * Keycloak OIDC Authorization Code + PKCE for the Harmony app.
 * Tokens live in Preferences; HttpClient retries once after a 401 refresh.
 */
import { preferences } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import {
  OIDC_ISSUER,
  OIDC_CLIENT_ID,
  OIDC_REDIRECT_URI,
  OIDC_SCOPE
} from '../constants/ServerConfig';
import { httpClient } from '../network/HttpClient';
import Logger from './Logger';

export interface OidcClaims {
  sub: string;
  username: string;
  name: string;
  email: string;
  avatar: string;
  expiresAt: number;
  roles: string[];
}

export interface PasswordLoginResult {
  success: boolean;
  needsOtp: boolean;
  message: string;
}

export class OidcAuth {
  private static readonly PREF_NAME = 'oidc_auth_preferences';
  private static prefs: preferences.Preferences | null = null;
  private static accessToken: string = '';
  private static refreshToken: string = '';
  private static idToken: string = '';
  private static claims: OidcClaims = { sub: '', username: '', name: '', email: '', avatar: '', expiresAt: 0, roles: [] };
  private static pendingVerifier: string = '';
  private static pendingState: string = '';

  static async init(context: Context): Promise<void> {
    try {
      OidcAuth.prefs = await preferences.getPreferences(context, OidcAuth.PREF_NAME);
      OidcAuth.accessToken = await OidcAuth.prefs.get('access_token', '') as string;
      OidcAuth.refreshToken = await OidcAuth.prefs.get('refresh_token', '') as string;
      OidcAuth.idToken = await OidcAuth.prefs.get('id_token', '') as string;
      if (OidcAuth.accessToken.length > 0) {
        OidcAuth.claims = OidcAuth.decodeClaims(OidcAuth.accessToken);
        httpClient.setToken(OidcAuth.accessToken);
      }
      httpClient.setRefresher(async (): Promise<boolean> => {
        return OidcAuth.refresh();
      });
      Logger.info('OidcAuth', 'OIDC preferences initialized');
    } catch (err) {
      Logger.error('OidcAuth', `Failed to init OIDC: ${JSON.stringify(err)}`);
    }
  }

  private static randomBase64Url(bytes: number): string {
    const random = cryptoFramework.createRandom();
    const blob = random.generateRandomSync(bytes);
    return OidcAuth.toBase64Url(blob.data);
  }

  private static toBase64Url(bytes: Uint8Array): string {
    const encoded = new util.Base64Helper().encodeToStringSync(bytes);
    return encoded.replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  }

  private static asciiBytes(text: string): Uint8Array {
    const out = new Uint8Array(text.length);
    for (let i = 0; i < text.length; i++) {
      out[i] = text.charCodeAt(i) & 0xff;
    }
    return out;
  }

  private static async sha256Base64Url(text: string): Promise<string> {
    const md = cryptoFramework.createMd('SHA256');
    await md.update({ data: OidcAuth.asciiBytes(text) });
    const digest = await md.digest();
    return OidcAuth.toBase64Url(digest.data);
  }

  private static decodeClaims(token: string): OidcClaims {
    const fallback: OidcClaims = { sub: '', username: '', name: '', email: '', avatar: '', expiresAt: 0, roles: [] };
    try {
      const parts = token.split('.');
      if (parts.length < 2) return fallback;
      let payload = parts[1].replace(/-/g, '+').replace(/_/g, '/');
      while (payload.length % 4 !== 0) payload += '=';
      const bytes = new util.Base64Helper().decodeSync(payload);
      const json = util.TextDecoder.create('utf-8').decodeToString(bytes);
      const data = JSON.parse(json) as Record<string, Object>;
      const roles: string[] = [];
      const realmAccess = data['realm_access'] as Record<string, Object>;
      if (realmAccess) {
        const rawRoles = realmAccess['roles'] as string[];
        if (rawRoles) {
          for (let i = 0; i < rawRoles.length; i++) {
            if (typeof rawRoles[i] === 'string') roles.push(rawRoles[i]);
          }
        }
      }
      const claims: OidcClaims = {
        sub: (data['sub'] as string) || '',
        username: (data['preferred_username'] as string) || (data['name'] as string) || (data['sub'] as string) || '',
        name: (data['name'] as string) || (data['preferred_username'] as string) || '',
        email: (data['email'] as string) || '',
        avatar: (data['picture'] as string) || '',
        expiresAt: ((data['exp'] as number) || 0) * 1000,
        roles: roles
      };
      return claims;
    } catch (err) {
      Logger.warn('OidcAuth', `Failed to decode token claims: ${JSON.stringify(err)}`);
      return fallback;
    }
  }

  /** Build the browser authorize URL and remember the PKCE verifier/state. */
  static async startAuthorization(register: boolean = false): Promise<string> {
    OidcAuth.pendingVerifier = OidcAuth.randomBase64Url(48);
    OidcAuth.pendingState = OidcAuth.randomBase64Url(16);
    const challenge = await OidcAuth.sha256Base64Url(OidcAuth.pendingVerifier);
    const params = 'response_type=code'
      + '&client_id=' + encodeURIComponent(OIDC_CLIENT_ID)
      + '&redirect_uri=' + encodeURIComponent(OIDC_REDIRECT_URI)
      + '&scope=' + encodeURIComponent(OIDC_SCOPE)
      + '&state=' + encodeURIComponent(OidcAuth.pendingState)
      + '&code_challenge=' + encodeURIComponent(challenge)
      + '&code_challenge_method=S256';
    const endpoint = register
      ? '/protocol/openid-connect/registrations?'
      : '/protocol/openid-connect/auth?';
    return OIDC_ISSUER + endpoint + params;
  }

  private static parseQuery(url: string): Record<string, string> {
    const result: Record<string, string> = {};
    const queryIndex = url.indexOf('?');
    if (queryIndex < 0) return result;
    const query = url.substring(queryIndex + 1);
    const pairs = query.split('&');
    for (let i = 0; i < pairs.length; i++) {
      const pair = pairs[i];
      const eq = pair.indexOf('=');
      const key = eq >= 0 ? pair.substring(0, eq) : pair;
      const value = eq >= 0 ? pair.substring(eq + 1) : '';
      result[decodeURIComponent(key)] = decodeURIComponent(value.replace(/\+/g, ' '));
    }
    return result;
  }

  /** Exchange the authorization code from harmonymall://callback for tokens. */
  static async handleCallback(callbackUrl: string): Promise<boolean> {
    const params = OidcAuth.parseQuery(callbackUrl);
    if (params['error']) {
      throw new Error(params['error_description'] || params['error']);
    }
    const code = params['code'] || '';
    const state = params['state'] || '';
    if (code.length === 0) {
      throw new Error('登录回调缺少授权码');
    }
    if (OidcAuth.pendingState.length > 0 && state !== OidcAuth.pendingState) {
      throw new Error('登录状态校验失败，请重试');
    }
    const form = 'grant_type=authorization_code'
      + '&client_id=' + encodeURIComponent(OIDC_CLIENT_ID)
      + '&code=' + encodeURIComponent(code)
      + '&redirect_uri=' + encodeURIComponent(OIDC_REDIRECT_URI)
      + '&code_verifier=' + encodeURIComponent(OidcAuth.pendingVerifier);
    const response = await httpClient.postAbsoluteForm(
      OIDC_ISSUER + '/protocol/openid-connect/token', form);
    if (response.code !== 200) {
      Logger.error('OidcAuth', `Token exchange failed with HTTP ${response.code}`);
      throw new Error('登录凭证交换失败，请重试');
    }
    const data = JSON.parse(response.data) as Record<string, Object>;
    OidcAuth.accessToken = (data['access_token'] as string) || '';
    OidcAuth.refreshToken = (data['refresh_token'] as string) || '';
    OidcAuth.idToken = (data['id_token'] as string) || '';
    if (OidcAuth.accessToken.length === 0) {
      throw new Error('登录响应缺少访问令牌');
    }
    OidcAuth.claims = OidcAuth.decodeClaims(OidcAuth.accessToken);
    await OidcAuth.persist();
    httpClient.setToken(OidcAuth.accessToken);
    OidcAuth.pendingVerifier = '';
    OidcAuth.pendingState = '';
    return true;
  }

  /** Native username/password login through Keycloak Direct Access Grants. */
  static async loginWithPassword(username: string, password: string,
    otp: string = ''): Promise<PasswordLoginResult> {
    if (username.length === 0 || password.length === 0) {
      return { success: false, needsOtp: false, message: '请输入账号和密码' };
    }
    let form = 'grant_type=password'
      + '&client_id=' + encodeURIComponent(OIDC_CLIENT_ID)
      + '&username=' + encodeURIComponent(username)
      + '&password=' + encodeURIComponent(password)
      + '&scope=' + encodeURIComponent(OIDC_SCOPE);
    if (otp.length > 0) {
      form += '&otp=' + encodeURIComponent(otp);
    }
    try {
      const response = await httpClient.postAbsoluteForm(
        OIDC_ISSUER + '/protocol/openid-connect/token', form);
      if (response.code !== 200) {
        let errorCode = '';
        try {
          const errData = JSON.parse(response.data) as Record<string, Object>;
          errorCode = (errData['error'] as string) || '';
        } catch (_) {}
        Logger.warn('OidcAuth', `Password login failed with HTTP ${response.code} ${errorCode}`);
        if (errorCode === 'unauthorized_client') {
          return { success: false, needsOtp: false, message: '当前账号暂不支持应用内登录，请联系管理员' };
        }
        if (response.code === 400 || response.code === 401) {
          if (otp.length > 0) {
            return { success: false, needsOtp: true, message: '动态验证码不正确，请重新输入' };
          }
          return { success: false, needsOtp: true, message: '账号或密码不正确；如账号已开启动态验证码，请填写后重试' };
        }
        return { success: false, needsOtp: false, message: '登录服务暂不可用，请稍后重试' };
      }
      const data = JSON.parse(response.data) as Record<string, Object>;
      OidcAuth.accessToken = (data['access_token'] as string) || '';
      OidcAuth.refreshToken = (data['refresh_token'] as string) || '';
      OidcAuth.idToken = (data['id_token'] as string) || '';
      if (OidcAuth.accessToken.length === 0) {
        return { success: false, needsOtp: false, message: '登录响应缺少访问令牌' };
      }
      OidcAuth.claims = OidcAuth.decodeClaims(OidcAuth.accessToken);
      await OidcAuth.persist();
      httpClient.setToken(OidcAuth.accessToken);
      return { success: true, needsOtp: false, message: '' };
    } catch (err) {
      Logger.error('OidcAuth', `Password login request failed: ${JSON.stringify(err)}`);
      return { success: false, needsOtp: false, message: '无法连接登录服务，请稍后重试' };
    }
  }

  private static async persist(): Promise<void> {
    if (!OidcAuth.prefs) return;
    await OidcAuth.prefs.put('access_token', OidcAuth.accessToken);
    await OidcAuth.prefs.put('refresh_token', OidcAuth.refreshToken);
    await OidcAuth.prefs.put('id_token', OidcAuth.idToken);
    await OidcAuth.prefs.flush();
  }

  /** Refresh the access token using the stored refresh token. */
  static async refresh(): Promise<boolean> {
    if (OidcAuth.refreshToken.length === 0) return false;
    try {
      const form = 'grant_type=refresh_token'
        + '&client_id=' + encodeURIComponent(OIDC_CLIENT_ID)
        + '&refresh_token=' + encodeURIComponent(OidcAuth.refreshToken);
      const response = await httpClient.postAbsoluteForm(
        OIDC_ISSUER + '/protocol/openid-connect/token', form);
      if (response.code !== 200) {
        Logger.warn('OidcAuth', `Token refresh failed with HTTP ${response.code}`);
        if (response.code === 400 || response.code === 401) {
          OidcAuth.accessToken = '';
          OidcAuth.refreshToken = '';
          OidcAuth.idToken = '';
          OidcAuth.claims = { sub: '', username: '', name: '', email: '', avatar: '', expiresAt: 0, roles: [] };
          httpClient.clearToken();
          if (OidcAuth.prefs) {
            await OidcAuth.prefs.delete('access_token');
            await OidcAuth.prefs.delete('refresh_token');
            await OidcAuth.prefs.delete('id_token');
            await OidcAuth.prefs.flush();
          }
        }
        return false;
      }
      const data = JSON.parse(response.data) as Record<string, Object>;
      OidcAuth.accessToken = (data['access_token'] as string) || OidcAuth.accessToken;
      OidcAuth.refreshToken = (data['refresh_token'] as string) || OidcAuth.refreshToken;
      OidcAuth.idToken = (data['id_token'] as string) || OidcAuth.idToken;
      OidcAuth.claims = OidcAuth.decodeClaims(OidcAuth.accessToken);
      await OidcAuth.persist();
      httpClient.setToken(OidcAuth.accessToken);
      return OidcAuth.accessToken.length > 0;
    } catch (err) {
      Logger.warn('OidcAuth', `Token refresh failed: ${JSON.stringify(err)}`);
      return false;
    }
  }

  /** Make sure the access token is still fresh before making an API call. */
  static async ensureFresh(): Promise<boolean> {
    if (OidcAuth.accessToken.length === 0) return false;
    if (OidcAuth.claims.expiresAt > 0 && OidcAuth.claims.expiresAt - 30000 <= Date.now()) {
      return OidcAuth.refresh();
    }
    return true;
  }

  static isAuthenticated(): boolean {
    return OidcAuth.accessToken.length > 0;
  }

  static getClaims(): OidcClaims {
    return OidcAuth.claims;
  }

  static getAccessToken(): string {
    return OidcAuth.accessToken;
  }

  static async clear(): Promise<void> {
    OidcAuth.accessToken = '';
    OidcAuth.refreshToken = '';
    OidcAuth.idToken = '';
    OidcAuth.claims = { sub: '', username: '', name: '', email: '', avatar: '', expiresAt: 0, roles: [] };
    httpClient.clearToken();
    if (OidcAuth.prefs) {
      await OidcAuth.prefs.delete('access_token');
      await OidcAuth.prefs.delete('refresh_token');
      await OidcAuth.prefs.delete('id_token');
      await OidcAuth.prefs.flush();
    }
  }
}
