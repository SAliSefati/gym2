export type UserRole = 'club_owner' | 'coach' | 'student'

export interface AuthUser {
  id: string
  full_name: string
  email: string
  phone: string
  role: UserRole
  is_active: boolean
  created_at: string
}

export interface TokenResponse {
  access_token: string
  token_type: string
  expires_in: number
  user: AuthUser
}

export interface LoginPayload {
  identifier: string
  password: string
  remember_me: boolean
}

export interface RegisterPayload {
  full_name: string
  email: string
  phone: string
  password: string
  terms_accepted: boolean
}

export interface ProfileUpdatePayload {
  full_name?: string
  email?: string
  phone?: string
}

export interface ApiFieldError {
  field: string
  message: string
}
