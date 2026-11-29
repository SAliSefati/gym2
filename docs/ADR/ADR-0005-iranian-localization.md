# ADR-0005: Iranian localization (language, RTL, Jalali, timezone, phone, digits)

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

The product is built *for* Iran, not translated into Persian afterwards. Users
expect Persian copy, RTL layout, Solar Hijri (Jalali) dates, Tehran local time,
Iranian mobile formats and Persian digits. Getting this wrong later means
rewriting every screen.

## Decision

1. **Language** — Persian (fa-IR) is the only UI language for the initial
   release. All user-facing strings live in `frontend/src/locales/fa-IR/index.ts`.
   Identifiers, code comments, DB columns and API payloads stay English.
2. **Direction** — `<html lang="fa-IR" dir="rtl">`. Layouts use logical CSS
   properties (`margin-inline-*`, `padding-inline-*`, `inset-inline-*`); no
   blanket `direction: rtl` on components.
3. **Typography** — Vazirmatn as the primary family with a system fallback stack
   and line heights tuned for Persian diacritics.
4. **Jalali calendar** — every displayed date is Solar Hijri, produced with
   `Intl.DateTimeFormat('fa-IR-u-ca-persian', { timeZone: 'Asia/Tehran' })`
   and Persian digits. No hand-written conversion math.
5. **Storage** — all persisted timestamps are **timezone-aware UTC Gregorian**
   (`DateTime(timezone=True)`); conversion happens at the display edge only.
   Jalali strings are never primary keys for time.
6. **Timezone** — `Asia/Tehran` as the single display zone, resolved from the
   system tz database (no hard-coded `+03:30`). Iran abolished DST in 2022, so
   the offset must always come from the tz database, not from rules in code.
7. **Phone numbers** — accept `09xxxxxxxxx`, `+989xxxxxxxxx`, `00989xxxxxxxxx`,
   `989xxxxxxxxx`, with optional spaces/dashes and Persian/Arabic digits;
   normalize to E.164 `+989xxxxxxxxx` on both client (UX) and server (truth).
8. **Digits** — Persian (۰-۹) and Arabic (٠-٩) digits are normalized to ASCII
   before validation/arithmetic; display uses Persian digits for dates, money and
   statistics.
9. **Currency** — integer Rial internally, Toman for display (ADR-0006).
10. **Notifications and payments** — defined as ports/interfaces, with Iranian
    providers (SMS, ZarinPal/IDPay) as future adapters; no provider is hard-wired
    into business logic.

## Alternatives considered

1. **i18n framework (vue-i18n) now.** Useful the day a second language appears;
   the brief explicitly does not ask for English. A typed locale module gives the
   same centralization with no dependency and full type-safety.
2. **Third-party Jalali library.** Adds weight and maintenance for something ICU
   already does correctly, including leap years and month lengths.
3. **Storing Jalali strings in the DB.** Breaks sorting, arithmetic, timezone
   handling and future integrations.
4. **Hard-coded `+03:30` offset.** Wrong for historical data and breaks the day
   boundaries the booking module depends on.

## Consequences

* Positive: localization is architectural, testable (unit tests for phone, digits,
  Jalali and currency formatting) and consistent across future modules.
* Negative: contributors must add copy to the locale file and use the formatting
  helpers; Persian text shaping requires the Vazirmatn font to load.
