# ADR-0004: Frontend architecture

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

The UI is a Persian, RTL, role-aware application that will grow to many modules
(booking calendar, attendance, payments, reports). It must stay predictable for
several contributors, including AI agents, and must keep all Persian copy in one
place.

## Decision

* **Vue 3 + TypeScript, Composition API, `<script setup>`** — typed props/emits,
  no Options API.
* **Vite** for dev/build; **Vitest + Vue Test Utils + jsdom** for component tests;
  **Playwright** for end-to-end smoke flows.
* **Pinia** with one store per concern (`auth` first). Stores hold state and call
  *services*; components never call Axios directly.
* **Axios instance in `services/http.ts`** with `baseURL` from `VITE_API_BASE_URL`,
  `withCredentials: true`, a request interceptor that attaches the in-memory
  access token, and a response interceptor with a **single-flight refresh queue**
  (concurrent 401s wait for one refresh, then retry once).
* **Vue Router** with `meta.requiresAuth` / `meta.roles` guards; the guard
  consults the auth store, never the DOM.
* **Layouts:** `AuthLayout` (centered card, brand panel) and `DashboardLayout`
  (RTL sidebar from `inset-inline-start`, top bar, content slot).
* **Design system:** small set of accessible primitives (`AppButton`,
  `AppInput`, `AlertBanner`, `PasswordStrength`) driven by CSS custom properties
  in `assets/main.css`.
* **Localization:** all copy in `src/locales/fa-IR/index.ts`; formatting helpers
  in `src/utils/format.ts`; Jalali dates via `Intl.DateTimeFormat('fa-IR-u-ca-persian')`
  rather than a hand-written conversion.

## Alternatives considered

1. **Nuxt/SSR.** Adds a server and deployment complexity; the app is an
   authenticated dashboard behind a separate API.
2. **Component library (Vuetify/PrimeVue).** Heavy RTL overrides and a large
   bundle; a small in-house primitive set keeps the design consistent.
3. **Composition-API composables instead of Pinia.** Fine for one feature, but
   session state is shared across routes and needs a single source of truth.
4. **Fetch a Jalali library (e.g. dayjs-jalali).** A dependency for something the
   platform's ICU data already provides; `Intl` is testable and correct.

## Consequences

* Positive: predictable data flow (component → store → service → API), one place
  for Persian copy, testable pure helpers, no token in browser storage.
* Negative: extra reload round-trip on app start (refresh call) and the need to
  keep `services` thin; contributors must not bypass the store.
