import { defineStore } from 'pinia'
import { computed, ref } from 'vue'

import * as authService from '@/services/auth'
import { onUnauthorized, setAccessToken } from '@/services/http'
import type {
  AuthUser,
  LoginPayload,
  ProfileUpdatePayload,
  RegisterPayload,
  TokenResponse,
  UserRole,
} from '@/types/auth'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<AuthUser | null>(null)
  const initializing = ref(false)

  const isAuthenticated = computed(() => user.value !== null)
  const role = computed<UserRole | null>(() => user.value?.role ?? null)
  const displayName = computed(() => user.value?.full_name ?? '')

  function applySession(data: TokenResponse): void {
    setAccessToken(data.access_token)
    user.value = data.user
  }

  function clearSession(): void {
    setAccessToken(null)
    user.value = null
  }

  /** Restore a session after a reload using the httpOnly refresh cookie. */
  async function bootstrap(): Promise<void> {
    if (user.value) return
    initializing.value = true
    try {
      applySession(await authService.refreshSession())
    } catch {
      clearSession()
    } finally {
      initializing.value = false
    }
  }

  async function login(payload: LoginPayload): Promise<AuthUser> {
    const data = await authService.login(payload)
    applySession(data)
    return data.user
  }

  async function register(payload: RegisterPayload): Promise<AuthUser> {
    return authService.register(payload)
  }

  async function logout(): Promise<void> {
    try {
      await authService.logout()
    } finally {
      clearSession()
    }
  }

  async function updateProfile(payload: ProfileUpdatePayload): Promise<AuthUser> {
    const updated = await authService.updateProfile(payload)
    user.value = updated
    return updated
  }

  function hasRole(...roles: UserRole[]): boolean {
    return user.value !== null && roles.includes(user.value.role)
  }

  // A failed silent refresh means the session is gone: drop local state.
  onUnauthorized(clearSession)

  return {
    user,
    initializing,
    isAuthenticated,
    role,
    displayName,
    bootstrap,
    login,
    register,
    logout,
    updateProfile,
    hasRole,
    clearSession,
  }
})
