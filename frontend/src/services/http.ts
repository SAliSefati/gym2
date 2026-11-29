import axios, { type AxiosError, type InternalAxiosRequestConfig } from 'axios'

import type { TokenResponse } from '@/types/auth'

const AUTH_PREFIX = '/api/v1/auth'
const baseURL = import.meta.env.VITE_API_BASE_URL ?? ''

/**
 * The access token is kept in module memory only (ADR-0003): it is never written
 * to localStorage/sessionStorage and is lost on reload, which is why the app
 * calls `/auth/refresh` once at start-up.
 */
let accessToken: string | null = null
let refreshPromise: Promise<string | null> | null = null
let unauthorizedHandler: (() => void) | null = null

export function getAccessToken(): string | null {
  return accessToken
}

export function setAccessToken(token: string | null): void {
  accessToken = token
}

export function onUnauthorized(handler: () => void): void {
  unauthorizedHandler = handler
}

export const http = axios.create({
  baseURL,
  withCredentials: true,
  headers: { 'Content-Type': 'application/json' },
  timeout: 15000,
})

http.interceptors.request.use((config) => {
  if (accessToken) {
    config.headers.Authorization = `Bearer ${accessToken}`
  }
  return config
})

type RetriableConfig = InternalAxiosRequestConfig & { _retry?: boolean }

async function requestNewAccessToken(): Promise<string | null> {
  try {
    // A bare axios call: going through `http` would recurse into this interceptor.
    const { data } = await axios.post<TokenResponse>(
      `${baseURL}${AUTH_PREFIX}/refresh`,
      null,
      { withCredentials: true, timeout: 15000 },
    )
    setAccessToken(data.access_token)
    return data.access_token
  } catch {
    setAccessToken(null)
    return null
  }
}

http.interceptors.response.use(
  (response) => response,
  async (error: AxiosError) => {
    const config = error.config as RetriableConfig | undefined
    const status = error.response?.status
    const url = config?.url ?? ''
    const isAuthCall = ['/login', '/register', '/refresh'].some((suffix) => url.endsWith(suffix))

    if (status !== 401 || !config || config._retry || isAuthCall) {
      return Promise.reject(error)
    }

    config._retry = true
    refreshPromise ??= requestNewAccessToken().finally(() => {
      refreshPromise = null
    })

    const token = await refreshPromise
    if (!token) {
      unauthorizedHandler?.()
      return Promise.reject(error)
    }

    config.headers.Authorization = `Bearer ${token}`
    return http.request(config)
  },
)
