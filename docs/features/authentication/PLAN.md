# PLAN — Authentication and Authorization

- **Feature:** `authentication`
- **Spec:** [SPEC.md](./SPEC.md)
- **Status:** Implemented and verified

## 1. Implementation overview

Deliver the auth milestone end to end: database schema and migration, security
primitives, layered service and endpoints, RBAC dependencies, owner provisioning
script, and a Persian RTL login/registration UI wired through a single HTTP
service with silent token refresh.

## 2. Technical approach

* **Two-token auth** (ADR-0003): JWT access token in the response body, opaque
  rotating refresh token in an httpOnly cookie.
* **Layering** (ADR-0001): `api → services → repositories → models`; schemas at
  the edge; domain errors mapped to a uniform JSON envelope in `main.py`.
* **Portable schema** (ADR-0002): enums as `VARCHAR`, UUID string keys, Alembic
  migration valid on SQLite and PostgreSQL.
* **Localization** (ADR-0005): Persian copy in a locale module, logical CSS
  properties, `Intl` Jalali formatting, phone normalization on both ends.

## 3. Required components

Backend: `core/{config,security,exceptions,logging,rate_limit}`, `db/{base,session}`,
`models/{user,refresh_token,enums}`, `schemas/{auth,user,common}`, `services/{auth,user}`,
repositories for users and refresh tokens, `api/deps.py`, v1 endpoints
(`auth`, `users`, `admin`), `main.py`, Alembic, `scripts/create_owner.py`.

Frontend: `services/http.ts` + `services/auth.ts`, `stores/auth.ts`,
`router/index.ts` with guards, `locales/fa-IR/index.ts`, `utils/{validation,format,date}.ts`,
layouts (`AuthLayout`, `DashboardLayout`), components (`AppButton`, `AppInput`,
`AlertBanner`, `PasswordStrength`), views (`Login`, `Register`, `Dashboard`,
`ForgotPassword`, `NotFound`), tests.

## 4. Backend tasks

1. Configuration and security primitives. ✅
2. Async engine/session and declarative base. ✅
3. `User` and `RefreshToken` models + initial migration. ✅
4. Repositories (users, refresh tokens). ✅
5. `AuthService` (register, authenticate, issue, refresh, logout) and
   `UserService` (create coach, list, profile update). ✅
6. Endpoints + RBAC dependencies. ✅
7. Uniform error handling, logging, CORS, rate limiting. ✅
8. Owner provisioning script. ✅
9. Unit + integration tests. ✅ (70 passing)
10. Lint clean with Ruff. ✅

## 5. Frontend tasks

1. Vite/Vue/TS project, tsconfig, RTL `index.html`, base CSS with Vazirmatn. ✅
2. Persian locale module and typed API contracts. ✅
3. Axios layer with bearer injection and single-flight refresh. ✅
4. Pinia auth store (bootstrap, login, register, logout, profile). ✅
5. Router with auth/role guards. ✅
6. Layouts and UI primitives. ✅
7. Login and registration pages with validation, loading and errors. ✅
8. Role dashboards (shells) and not-found page. ✅
9. Vitest specs for helpers and pages. ✅

## 6. Database changes

* New table `users` with unique email/phone and indexed role.
* New table `refresh_tokens` (`token_hash` unique, FK cascade, revocation column).
* Alembic revision `0001_initial_schema` (up and down implemented).

## 7. API implementation steps

1. Define Pydantic schemas with the validation matrix from SPEC §10.
2. Implement services and commit boundaries.
3. Expose endpoints with `response_model`, `status_code` and summaries.
4. Add `get_current_user` (DB-checked) and `require_roles`.
5. Set/clear the refresh cookie with httpOnly/SameSite/path attributes.
6. Register exception handlers and the aggregate v1 router.
7. Document endpoints through OpenAPI (`/docs`).

## 8. TDD test cases

| Layer | Case |
| --- | --- |
| Unit | hash/verify, long password rejected, malformed hash |
| Unit | JWT roundtrip, tamper, expiry, refresh hash/mismatch |
| Unit | phone: 8 accepted formats, 6 rejected, masking |
| Unit | rate limiter: limit, block, sliding window, reset, key isolation |
| Unit | service: register student, duplicates, login email/phone, wrong password, inactive, rotation, logout, remember-me |
| Integration | register 201 / role escalation ignored / terms / weak password / invalid phone / Persian digits / duplicates |
| Integration | login body + cookie attributes, wrong password 401, `/me` with/without/tampered token |
| Integration | refresh rotation, refresh without cookie, logout + replay |
| Integration | profile update (role ignored, duplicate phone 409) |
| Integration | RBAC: 401 unauthenticated, 403 student/coach, owner create + list + filter + search |
| Component | login renders labels, blocks empty submit, shows API error, disables during submit |
| Component | registration: password mismatch, terms required, invalid phone, strength meter |

## 9. Dependencies

Backend: `fastapi`, `pydantic`, `pydantic-settings`, `email-validator`,
`sqlalchemy[asyncio]`, `aiosqlite`, `asyncpg`, `alembic`, `pyjwt`, `bcrypt`,
`python-multipart`; dev: `pytest`, `pytest-asyncio`, `httpx`, `ruff`.

Frontend: `vue`, `vue-router`, `pinia`, `axios`; dev: `vite`,
`@vitejs/plugin-vue`, `typescript`, `vue-tsc`, `vitest`, `@vue/test-utils`,
`jsdom`.

## 10. Potential risks

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Refresh token theft | Session takeover | Rotation, hashing, httpOnly, revocation, short TTL |
| XSS | Full compromise | Access token in memory only; no secrets in storage |
| Brute force | Account takeover | Rate limit, generic errors, bcrypt cost |
| CORS/cookie misconfiguration | Login works locally, fails deployed | Documented `SameSite`/`Secure` settings, `withCredentials` |
| SQLite vs PostgreSQL drift | Booking concurrency bugs later | Portable types, migration tested on SQLite, PG in CI later |
| Rate limiter is per-process | Bypass with multiple instances | Redis-backed limiter when horizontally scaled |
| Persian text shaping | Unreadable UI | Vazirmatn font + tuned line height |
| Missing `gh` CLI | Cannot create a new GitHub repo | Report honestly; push to the connected remote |

## 11. Definition of Done

- [x] SPEC.md and PLAN.md reviewed before implementation.
- [x] Schema migrated (`0001_initial_schema` applies cleanly).
- [x] Registration creates students only; password hashed.
- [x] Login by email or phone; JWT + rotating refresh cookie.
- [x] RBAC enforced on the backend and covered by tests.
- [x] Owner provisioning script without hard-coded credentials.
- [x] Persian RTL login/registration pages with validation and messages.
- [x] Jalali/date, digit, phone and currency helpers with tests.
- [x] Backend tests executed and green; Ruff clean.
- [x] Frontend typecheck, build and Vitest executed and green.
- [x] ADRs 0001–0006 present; `Task-List.md` updated.
- [x] `.gitignore` and `.env.example` reviewed; no secrets committed.
