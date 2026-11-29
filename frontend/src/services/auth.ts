import { http } from '@/services/http'
import type {
  AuthUser,
  LoginPayload,
  ProfileUpdatePayload,
  RegisterPayload,
  TokenResponse,
} from '@/types/auth'

const AUTH = '/api/v1/auth'
const USERS = '/api/v1/users'

export async function login(payload: LoginPayload): Promise<TokenResponse> {
  const { data } = await http.post<TokenResponse>(`${AUTH}/login`, payload)
  return data
}

export async function register(payload: RegisterPayload): Promise<AuthUser> {
  const { data } = await http.post<AuthUser>(`${AUTH}/register`, payload)
  return data
}

export async function refreshSession(): Promise<TokenResponse> {
  const { data } = await http.post<TokenResponse>(`${AUTH}/refresh`)
  return data
}

export async function logout(): Promise<void> {
  await http.post(`${AUTH}/logout`)
}

export async function fetchProfile(): Promise<AuthUser> {
  const { data } = await http.get<AuthUser>(`${AUTH}/me`)
  return data
}

export async function updateProfile(payload: ProfileUpdatePayload): Promise<AuthUser> {
  const { data } = await http.patch<AuthUser>(`${USERS}/me`, payload)
  return data
}
