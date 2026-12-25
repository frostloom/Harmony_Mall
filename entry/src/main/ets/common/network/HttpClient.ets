/**
 * ArkTS HTTP client for the my-market gateway/Vite proxy and Keycloak token endpoint.
 */
import http from '@ohos.net.http';
import { SERVER_ENABLED, SERVER_BASE_URL, API_BASE_PATH, REQUEST_TIMEOUT } from '../constants/ServerConfig';

export class HttpResponse {
  code: number = 0;
  data: string = '';

  constructor(code: number, data: string) {
    this.code = code;
    this.data = data;
  }
}

export class HttpError extends Error {
  code: number;

  constructor(message: string, code: number) {
    super(message);
    this.code = code;
  }
}

export class RequestHeaders {
  contentType: string = 'application/json';
  authorization: string = '';
  accept: string = 'application/json';

  toObject(): Record<string, string> {
    const headers: Record<string, string> = {
      'Content-Type': this.contentType,
      'Accept': this.accept
    };
    if (this.authorization.length > 0) {
      headers['Authorization'] = this.authorization;
    }
    return headers;
  }
}

export type TokenRefresher = () => Promise<boolean>;

export class HttpClient {
  private static instance: HttpClient | null = null;
  private authToken: string = '';
  private refresher: TokenRefresher | null = null;
  private unauthorizedHandler: (() => Promise<void>) | null = null;

  private constructor() {}

  static getInstance(): HttpClient {
    if (HttpClient.instance === null) {
      HttpClient.instance = new HttpClient();
    }
    return HttpClient.instance;
  }

  setToken(token: string): void {
    this.authToken = token;
  }

  getToken(): string {
    return this.authToken;
  }

  clearToken(): void {
    this.authToken = '';
  }

  setRefresher(refresher: TokenRefresher | null): void {
    this.refresher = refresher;
  }

  setUnauthorizedHandler(handler: (() => Promise<void>) | null): void {
    this.unauthorizedHandler = handler;
  }

  private buildUrl(path: string): string {
    const baseUrl = SERVER_BASE_URL.trim();
    if (!SERVER_ENABLED || baseUrl.length === 0) {
      throw new HttpError('Server sync is unavailable', -1);
    }
    let fullPath = path;
    if (!path.startsWith('/')) {
      fullPath = '/' + path;
    }
    return baseUrl + API_BASE_PATH + fullPath;
  }

  private buildHeaders(contentType: string = 'application/json'): Record<string, string> {
    const headers = new RequestHeaders();
    headers.contentType = contentType;
    if (this.authToken.length > 0) {
      headers.authorization = 'Bearer ' + this.authToken;
    }
    return headers.toObject();
  }

  private async send(method: http.RequestMethod, url: string, headers: Record<string, string>,
    body: string | undefined): Promise<HttpResponse> {
    const httpRequest = http.createHttp();
    try {
      const options: http.HttpRequestOptions = {
        method: method,
        header: headers,
        connectTimeout: REQUEST_TIMEOUT,
        readTimeout: REQUEST_TIMEOUT
      };
      if (body !== undefined) {
        options.extraData = body;
      }
      const response = await httpRequest.request(url, options);
      const responseCode = response.responseCode as number;
      const responseData = typeof response.result === 'string'
        ? (response.result as string) : JSON.stringify(response.result);
      return new HttpResponse(responseCode, responseData);
    } catch (err) {
      const error = err as Error;
      throw new HttpError(error.message || 'Network request failed', -1);
    } finally {
      httpRequest.destroy();
    }
  }

  /** Form POST to an absolute URL (Keycloak token endpoint); never adds our Bearer token. */
  async postAbsoluteForm(url: string, formBody: string): Promise<HttpResponse> {
    const headers: Record<string, string> = {
      'Content-Type': 'application/x-www-form-urlencoded',
      'Accept': 'application/json'
    };
    return this.send(http.RequestMethod.POST, url, headers, formBody);
  }

  private async requestWithRefresh(method: http.RequestMethod, path: string,
    body: string | undefined, contentType: string): Promise<HttpResponse> {
    const url = this.buildUrl(path);
    let response = await this.send(method, url, this.buildHeaders(contentType), body);
    if (response.code === 401 && this.refresher !== null) {
      let refreshed = false;
      try {
        refreshed = await this.refresher();
      } catch (_) {
        refreshed = false;
      }
      if (refreshed) {
        response = await this.send(method, url, this.buildHeaders(contentType), body);
      }
    }
    if (response.code === 401 && this.unauthorizedHandler !== null) {
      try {
        await this.unauthorizedHandler();
      } catch (_) {}
    }
    return response;
  }

  async get(path: string): Promise<HttpResponse> {
    return this.requestWithRefresh(http.RequestMethod.GET, path, undefined, 'application/json');
  }

  async post(path: string, body: string): Promise<HttpResponse> {
    return this.requestWithRefresh(http.RequestMethod.POST, path, body, 'application/json');
  }

  async put(path: string, body: string): Promise<HttpResponse> {
    return this.requestWithRefresh(http.RequestMethod.PUT, path, body, 'application/json');
  }

  async patch(path: string, body: string): Promise<HttpResponse> {
    return this.requestWithRefresh(http.RequestMethod.PATCH, path, body, 'application/json');
  }

  async delete(path: string): Promise<HttpResponse> {
    return this.requestWithRefresh(http.RequestMethod.DELETE, path, undefined, 'application/json');
  }
}

export const httpClient = HttpClient.getInstance();
