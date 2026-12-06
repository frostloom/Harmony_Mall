/**
 * ArkTS 兼容的 HTTP 客户端
 * 使用 @ohos.net.http 模块
 */
import http from '@ohos.net.http';
import { SERVER_ENABLED, SERVER_BASE_URL, API_BASE_PATH, REQUEST_TIMEOUT } from '../constants/ServerConfig';

/**
 * HTTP 响应结果类
 */
export class HttpResponse {
  code: number = 0;
  data: string = '';
  headers: Map<string, string> = new Map();
  
  constructor(code: number, data: string) {
    this.code = code;
    this.data = data;
  }
}

/**
 * HTTP 错误类
 */
export class HttpError extends Error {
  code: number;
  
  constructor(message: string, code: number) {
    super(message);
    this.code = code;
  }
}

/**
 * 请求头类
 */
export class RequestHeaders {
  contentType: string = 'application/json';
  authorization: string = '';
  accept: string = 'application/json';
  
  toObject(): Object {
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

/**
 * HTTP 客户端类
 * 封装 HarmonyOS 的 http 模块
 */
export class HttpClient {
  private static instance: HttpClient | null = null;
  private authToken: string = '';
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  static getInstance(): HttpClient {
    if (HttpClient.instance === null) {
      HttpClient.instance = new HttpClient();
    }
    return HttpClient.instance;
  }
  
  /**
   * 设置认证 Token
   */
  setToken(token: string): void {
    this.authToken = token;
  }
  
  /**
   * 获取当前 Token
   */
  getToken(): string {
    return this.authToken;
  }
  
  /**
   * 清除 Token
   */
  clearToken(): void {
    this.authToken = '';
  }
  
  /**
   * 构建完整 URL
   */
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
  
  /**
   * 构建请求头
   */
  private buildHeaders(): Object {
    const headers = new RequestHeaders();
    if (this.authToken.length > 0) {
      headers.authorization = 'Bearer ' + this.authToken;
    }
    return headers.toObject();
  }
  
  /**
   * GET 请求
   */
  async get(path: string): Promise<HttpResponse> {
    const url = this.buildUrl(path);
    const httpRequest = http.createHttp();
    
    try {
      const response = await httpRequest.request(
        url,
        {
          method: http.RequestMethod.GET,
          header: this.buildHeaders(),
          connectTimeout: REQUEST_TIMEOUT,
          readTimeout: REQUEST_TIMEOUT
        }
      );
      
      httpRequest.destroy();
      
      const responseCode = response.responseCode as number;
      const responseData = response.result as string;
      
      return new HttpResponse(responseCode, responseData);
    } catch (err) {
      httpRequest.destroy();
      const error = err as Error;
      throw new HttpError(error.message || 'Network request failed', -1);
    }
  }
  
  /**
   * POST 请求
   */
  async post(path: string, body: string): Promise<HttpResponse> {
    const url = this.buildUrl(path);
    const httpRequest = http.createHttp();
    const headers = this.buildHeaders();
    
    console.info('HttpClient POST: ' + url);
    
    try {
      const response = await httpRequest.request(
        url,
        {
          method: http.RequestMethod.POST,
          header: headers,
          extraData: body,
          connectTimeout: REQUEST_TIMEOUT,
          readTimeout: REQUEST_TIMEOUT
        }
      );
      
      httpRequest.destroy();
      
      const responseCode = response.responseCode as number;
      const responseData = response.result as string;
      
      console.info('HttpClient POST response code: ' + responseCode);
      
      return new HttpResponse(responseCode, responseData);
    } catch (err) {
      httpRequest.destroy();
      const error = err as Error;
      console.error('HttpClient POST error: ' + error.message);
      throw new HttpError(error.message || 'Network request failed', -1);
    }
  }
  
  /**
   * PUT 请求
   */
  async put(path: string, body: string): Promise<HttpResponse> {
    const url = this.buildUrl(path);
    const httpRequest = http.createHttp();
    
    try {
      const response = await httpRequest.request(
        url,
        {
          method: http.RequestMethod.PUT,
          header: this.buildHeaders(),
          extraData: body,
          connectTimeout: REQUEST_TIMEOUT,
          readTimeout: REQUEST_TIMEOUT
        }
      );
      
      httpRequest.destroy();
      
      const responseCode = response.responseCode as number;
      const responseData = response.result as string;
      
      return new HttpResponse(responseCode, responseData);
    } catch (err) {
      httpRequest.destroy();
      const error = err as Error;
      throw new HttpError(error.message || 'Network request failed', -1);
    }
  }
  
  /**
   * DELETE 请求
   */
  async delete(path: string): Promise<HttpResponse> {
    const url = this.buildUrl(path);
    const httpRequest = http.createHttp();
    
    try {
      const response = await httpRequest.request(
        url,
        {
          method: http.RequestMethod.DELETE,
          header: this.buildHeaders(),
          connectTimeout: REQUEST_TIMEOUT,
          readTimeout: REQUEST_TIMEOUT
        }
      );
      
      httpRequest.destroy();
      
      const responseCode = response.responseCode as number;
      const responseData = response.result as string;
      
      return new HttpResponse(responseCode, responseData);
    } catch (err) {
      httpRequest.destroy();
      const error = err as Error;
      throw new HttpError(error.message || 'Network request failed', -1);
    }
  }
}

// 导出默认实例
export const httpClient = HttpClient.getInstance();
