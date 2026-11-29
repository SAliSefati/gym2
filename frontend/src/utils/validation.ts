import { messages } from '@/locales/fa-IR'
import { toEnglishDigits } from '@/utils/format'

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/
const IRAN_NATIONAL_MOBILE = /^9\d{9}$/
const SEPARATORS = /[\s\-().]/g

/** Normalize Persian/Arabic digits and separators to an E.164 Iranian mobile. */
export function normalizePhone(input: string): string {
  if (!input) return ''
  let candidate = toEnglishDigits(input).replace(SEPARATORS, '').trim()

  if (candidate.startsWith('+')) candidate = candidate.slice(1)
  else if (candidate.startsWith('00')) candidate = candidate.slice(2)

  candidate = candidate.replace(/^0+/, '')
  if (candidate.startsWith('98') && candidate.length === 12) candidate = candidate.slice(2)

  return IRAN_NATIONAL_MOBILE.test(candidate) ? `+98${candidate}` : ''
}

export function isValidPhone(input: string): boolean {
  return normalizePhone(input) !== ''
}

export function validatePhone(input: string): string | null {
  if (!input.trim()) return messages.validation.phoneRequired
  return isValidPhone(input) ? null : messages.validation.phoneInvalid
}

export function validateEmail(input: string): string | null {
  if (!input.trim()) return messages.validation.emailRequired
  return EMAIL_PATTERN.test(input.trim()) ? null : messages.validation.emailInvalid
}

export function validateFullName(input: string): string | null {
  const trimmed = input.trim()
  if (!trimmed) return messages.validation.fullNameRequired
  if (trimmed.length < 3) return messages.validation.fullNameShort
  return null
}

export function validatePassword(input: string): string | null {
  if (!input) return messages.validation.passwordRequired
  if (input.length < 8) return messages.validation.passwordShort
  if (!/[A-Za-z]/.test(input)) return messages.validation.passwordNeedsLetter
  if (!/\d/.test(input)) return messages.validation.passwordNeedsDigit
  return null
}

export function validateConfirmation(password: string, confirmation: string): string | null {
  if (!confirmation) return messages.validation.passwordRequired
  return password === confirmation ? null : messages.validation.passwordMismatch
}

export type StrengthLevel = 0 | 1 | 2 | 3 | 4

export interface PasswordStrength {
  score: StrengthLevel
  label: string
}

/** Heuristic strength for user feedback; the backend enforces the real policy. */
export function passwordStrength(password: string): PasswordStrength {
  if (!password) return { score: 0, label: '' }

  let score = 0
  if (password.length >= 8) score += 1
  if (password.length >= 12) score += 1
  if (/[A-Z]/.test(password) && /[a-z]/.test(password)) score += 1
  if (/\d/.test(password) && /[^A-Za-z0-9]/.test(password)) score += 1

  const bounded = Math.min(score, 4) as StrengthLevel
  const labels: Record<number, string> = {
    0: messages.auth.strength.weak,
    1: messages.auth.strength.weak,
    2: messages.auth.strength.fair,
    3: messages.auth.strength.good,
    4: messages.auth.strength.strong,
  }
  return { score: bounded, label: labels[bounded] ?? '' }
}

/** A login identifier is either an email address or an Iranian mobile number. */
export function validateIdentifier(input: string): string | null {
  const trimmed = input.trim()
  if (!trimmed) return messages.validation.identifierRequired
  if (trimmed.includes('@')) return EMAIL_PATTERN.test(trimmed) ? null : messages.validation.emailInvalid
  return isValidPhone(trimmed)
    ? null
    : messages.validation.phoneInvalid
}

/** Normalize a login identifier before sending it to the API. */
export function normalizeIdentifier(input: string): string {
  const trimmed = input.trim()
  return trimmed.includes('@') ? trimmed.toLowerCase() : normalizePhone(trimmed) || trimmed
}
