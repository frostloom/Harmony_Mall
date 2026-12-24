/**
 * my-market backend and Keycloak OIDC configuration.
 * The emulator reaches the host Vite customer-web proxy via hdc rport
 * (device 127.0.0.1:5273 -> host 5273) and Keycloak via 8080.
 */

export const SERVER_ENABLED: boolean = true;

export const SERVER_BASE_URL: string = 'http://127.0.0.1:5273';

export const API_BASE_PATH: string = '/api';

export const REQUEST_TIMEOUT: number = 30000;

// Token storage keys
export const TOKEN_STORAGE_KEY: string = 'auth_token';
export const USER_ID_STORAGE_KEY: string = 'server_user_id';

// Keycloak OIDC (public client, Authorization Code + PKCE)
export const OIDC_ISSUER: string = 'http://127.0.0.1:8080/realms/my-market';
export const OIDC_CLIENT_ID: string = 'harmony-mall';
export const OIDC_REDIRECT_URI: string = 'harmonymall://callback';
export const OIDC_SCOPE: string = 'openid profile email';
