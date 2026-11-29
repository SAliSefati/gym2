import { describe, expect, it } from 'vitest'

import { messages } from '@/locales/fa-IR'
import { formatJalaliDate, formatJalaliWeekday } from '@/utils/date'
import { formatNumber, formatRial, formatToman, toEnglishDigits, toPersianDigits } from '@/utils/format'
import {
  normalizeIdentifier,
  normalizePhone,
  passwordStrength,
  validateConfirmation,
  validateEmail,
  validateFullName,
  validateIdentifier,
  validatePassword,
  validatePhone,
} from '@/utils/validation'

describe('phone normalization', () => {
  it.each([
    ['09121234567', '+989121234567'],
    ['+989121234567', '+989121234567'],
    ['00989121234567', '+989121234567'],
    ['989121234567', '+989121234567'],
    ['0912 123 4567', '+989121234567'],
    ['۰۹۱۲۱۲۳۴۵۶۷', '+989121234567'],
    ['٠٩١٢١٢٣٤٥٦٧', '+989121234567'],
  ])('normalizes %s', (input, expected) => {
    expect(normalizePhone(input)).toBe(expected)
  })

  it.each(['', '12345', '0812123456', '091212345678', '+15551234567'])(
    'rejects %s',
    (input) => {
      expect(normalizePhone(input)).toBe('')
      expect(validatePhone(input)).not.toBeNull()
    },
  )

  it('accepts a valid number without an error', () => {
    expect(validatePhone('09121234567')).toBeNull()
  })
})

describe('other validators', () => {
  it('validates email addresses', () => {
    expect(validateEmail('ali@example.com')).toBeNull()
    expect(validateEmail('not-an-email')).toBe(messages.validation.emailInvalid)
    expect(validateEmail('')).toBe(messages.validation.emailRequired)
  })

  it('validates full names', () => {
    expect(validateFullName('علی رضایی')).toBeNull()
    expect(validateFullName('ا')).toBe(messages.validation.fullNameShort)
    expect(validateFullName('   ')).toBe(messages.validation.fullNameRequired)
  })

  it('enforces password policy', () => {
    expect(validatePassword('Passw0rd!')).toBeNull()
    expect(validatePassword('short1')).toBe(messages.validation.passwordShort)
    expect(validatePassword('12345678')).toBe(messages.validation.passwordNeedsLetter)
    expect(validatePassword('abcdefgh')).toBe(messages.validation.passwordNeedsDigit)
  })

  it('checks password confirmation', () => {
    expect(validateConfirmation('Passw0rd!', 'Passw0rd!')).toBeNull()
    expect(validateConfirmation('Passw0rd!', 'other')).toBe(
      messages.validation.passwordMismatch,
    )
  })

  it('accepts email or phone as a login identifier', () => {
    expect(validateIdentifier('ali@example.com')).toBeNull()
    expect(validateIdentifier('09121234567')).toBeNull()
    expect(validateIdentifier('')).toBe(messages.validation.identifierRequired)
    expect(validateIdentifier('0912')).not.toBeNull()
  })

  it('normalizes the login identifier', () => {
    expect(normalizeIdentifier('Ali@Example.COM ')).toBe('ali@example.com')
    expect(normalizeIdentifier('۰۹۱۲۱۲۳۴۵۶۷')).toBe('+989121234567')
  })

  it('reports password strength', () => {
    expect(passwordStrength('').score).toBe(0)
    expect(passwordStrength('abc').score).toBeLessThan(2)
    expect(passwordStrength('Passw0rd!1234').score).toBe(4)
    expect(passwordStrength('Passw0rd!1234').label).toBe(messages.auth.strength.strong)
  })
})

describe('formatting', () => {
  it('converts digits in both directions', () => {
    expect(toPersianDigits('1405/09/08')).toBe('۱۴۰۵/۰۹/۰۸')
    expect(toEnglishDigits('۱۲۳۴۵۶۷۸۹۰')).toBe('1234567890')
  })

  it('formats money from Rial storage', () => {
    expect(formatToman(5_000_000)).toBe('۵۰۰٬۰۰۰ تومان')
    expect(formatRial(5_000_000)).toBe('۵٬۰۰۰٬۰۰۰ ریال')
    expect(formatNumber(1250)).toBe('۱٬۲۵۰')
  })

  it('formats Jalali dates in Tehran time', () => {
    const sample = new Date('2026-11-29T12:00:00Z')
    expect(formatJalaliDate(sample)).toBe('۱۴۰۵/۰۹/۰۸')
    expect(formatJalaliWeekday(sample)).toContain('۱۴۰۵')
    expect(formatJalaliDate('not-a-date')).toBe('')
  })
})
