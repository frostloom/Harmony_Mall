/**
 * 服务器配置
 * 部署时修改此文件中的服务器地址
 */

// 是否启用服务器同步功能
// 设置为 true 启用云端数据同步，设置为 false 仅使用本地存储
export const SERVER_ENABLED: boolean = false;

// 服务器地址（部署时修改为实际地址）
// 本地开发时使用 localhost，部署后修改为服务器IP或域名
// 真机调试时需要使用电脑的局域网IP地址（如 192.168.x.x）
// 鸿蒙模拟器使用 10.0.2.2 代替 localhost
export const SERVER_BASE_URL: string = 'http://182.92.87.206:3000';

// API 基础路径
export const API_BASE_PATH: string = '/api';

// 请求超时时间（毫秒）
export const REQUEST_TIMEOUT: number = 10000;

// Token 存储 key
export const TOKEN_STORAGE_KEY: string = 'auth_token';
export const USER_ID_STORAGE_KEY: string = 'server_user_id';
