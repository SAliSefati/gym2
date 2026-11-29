/**
 * Jalali (Solar Hijri) date helpers.
 *
 * Conversion is delegated to the platform's ICU data through `Intl`
 * (`fa-IR-u-ca-persian`) instead of hand-written arithmetic, and every
 * timestamp is rendered in `Asia/Tehran` (ADR-0005).
 */

export const TEHRAN_TIME_ZONE = 'Asia/Tehran'
const PERSIAN_NUMERALS = 'fa-IR-u-ca-persian-nu-arabext'

export function formatJalaliDate(
  value: Date | string | number,
  options: Intl.DateTimeFormatOptions = { year: 'numeric', month: '2-digit', day: '2-digit' },
): string {
  const date = value instanceof Date ? value : new Date(value)
  if (Number.isNaN(date.getTime())) return ''
  return new Intl.DateTimeFormat(PERSIAN_NUMERALS, {
    timeZone: TEHRAN_TIME_ZONE,
    ...options,
  }).format(date)
}

export function formatJalaliLong(value: Date | string | number): string {
  return formatJalaliDate(value, { year: 'numeric', month: 'long', day: 'numeric' })
}

export function formatJalaliWeekday(value: Date | string | number): string {
  return formatJalaliDate(value, { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' })
}

export function formatTehranTime(value: Date | string | number): string {
  return formatJalaliDate(value, { hour: '2-digit', minute: '2-digit' })
}

/** ISO date (Gregorian) of the Tehran day, used for API filters. */
export function toTehranIsoDate(value: Date): string {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: TEHRAN_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(value)
  return parts
}
