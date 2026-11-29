/**
 * Display formatting for Iranian users: Persian digits and Toman/Rial amounts.
 * Amounts are stored and transported as integer Rial (see ADR-0006).
 */

const PERSIAN_DIGITS = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹']
const ARABIC_DIGITS = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩']
const THOUSANDS_SEPARATOR = '٬'

export function toPersianDigits(value: string | number): string {
  return String(value).replace(/[0-9]/g, (digit) => PERSIAN_DIGITS[Number(digit)] ?? digit)
}

export function toEnglishDigits(value: string): string {
  let result = value
  for (let index = 0; index < 10; index += 1) {
    result = result.split(PERSIAN_DIGITS[index] ?? '').join(String(index))
    result = result.split(ARABIC_DIGITS[index] ?? '').join(String(index))
  }
  return result
}

export function groupThousands(value: number | string): string {
  const digits = toEnglishDigits(String(value)).replace(/[^\d-]/g, '')
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, THOUSANDS_SEPARATOR)
}

export function formatToman(amountRial: number): string {
  const toman = Math.trunc(amountRial / 10)
  return `${toPersianDigits(groupThousands(toman))} تومان`
}

export function formatRial(amountRial: number): string {
  return `${toPersianDigits(groupThousands(Math.trunc(amountRial)))} ریال`
}

export function formatNumber(value: number): string {
  return toPersianDigits(groupThousands(Math.trunc(value)))
}
