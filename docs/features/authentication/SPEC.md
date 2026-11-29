# SPEC — Authentication and Authorization

- **Feature:** `authentication`
- **Status:** Implemented (initial milestone)
- **Owners:** Backend + Frontend
- **Related ADRs:** ADR-0001, ADR-0003, ADR-0005

## 1. Feature overview

Secure account creation, sign-in, session renewal and sign-out for the three
roles of the platform, with backend-enforced role-based access control. It is
the only milestone implemented at this stage and the foundation every later
module depends on.

## 2. Business objectives

* Replace phone/paper-based membership with a self-service account for students.
* Keep coach and owner accounts under the club's control (no self-service
  escalation).
* Provide a trustworthy session model that survives a page reload without
  exposing long-lived credentials to JavaScript.
* Be immediately usable in Persian, RTL, with Iranian phone numbers.

## 3. User stories

| # | As a | I want | So that |
| --- | --- | --- | --- |
| US-1 | visitor | to register with my name, email, mobile and password | I can book sessions later |
| US-2 | student | to sign in with my email **or** mobile number | login is convenient |
| US-3 | student | to see my profile after signing in | I know I am authenticated |
| US-4 | student | to stay signed in after a page reload | I do not retype my password |
| US-5 | student | to sign out on this device | my session ends |
| US-6 | student | to fix a typo in my name/phone | my details stay correct |
| US-7 | club owner | to create coach accounts | coaches can work without public sign-up |
| US-8 | club owner | to list and filter accounts | I can oversee the club |
| US-9 | visitor | to get clear Persian validation messages | I can fix my input |

## 4. Functional requirements

* **FR-1** Public registration creates a `student` account only. The payload has
  no role field; a supplied role is ignored.
* **FR-2** Registration requires full name, email, Iranian mobile, password and
  explicit acceptance of terms.
* **FR-3** Email and phone are unique (case-insensitive email, E.164 phone).
* **FR-4** Passwords are hashed with bcrypt; plaintext is never stored or logged.
* **FR-5** Login accepts an email address or an Iranian mobile number.
* **FR-6** Successful login returns a short-lived JWT access token plus an
  httpOnly refresh cookie.
* **FR-7** `GET /auth/refresh` rotates the refresh token and returns a new access
  token; a revoked/expired/replayed token fails with 401.
* **FR-8** Logout revokes the refresh token and clears the cookie (idempotent).
* **FR-9** `GET /auth/me` and `GET /users/me` return the caller's profile.
* **FR-10** `PATCH /users/me` updates name/email/phone only — never role.
* **FR-11** Club Owner can create coaches and list/filter users; other roles
  receive 403.
* **FR-12** The initial Club Owner is provisioned by `scripts/create_owner.py`.
* **FR-13** Authentication endpoints are rate limited.

## 5. Non-functional requirements

* Password verification is constant-time and resistant to hash corruption.
* Access token TTL 15 minutes; refresh TTL 7 days (30 with remember-me).
* Login failures do not reveal whether the account exists.
* All timestamps stored as timezone-aware UTC; presented in `Asia/Tehran`.
* Responses never include `password_hash`.
* p95 latency of login < 400 ms on a single instance (bcrypt dominates).

## 6. User roles and permissions

| Capability | Club Owner | Coach | Student | Anonymous |
| --- | --- | --- | --- | --- |
| Register | – | – | – (public) | ✅ |
| Login / logout / refresh | ✅ | ✅ | ✅ | ✅ (login) |
| Read own profile | ✅ | ✅ | ✅ | ❌ |
| Update own profile | ✅ | ✅ | ✅ | ❌ |
| Create coach | ✅ | ❌ | ❌ | ❌ |
| List users | ✅ | ❌ | ❌ | ❌ |
| Change own role | ❌ | ❌ | ❌ | ❌ |

## 7. Business rules

* BR-1 A phone number is a first-class login identifier; it is normalized to
  E.164 before uniqueness checks.
* BR-2 An inactive account cannot log in or refresh (`account_disabled`).
* BR-3 Refresh tokens are single-use; rotation invalidates the previous token.
* BR-4 A role claim in a token is informational — authorization always reads the
  database record.
* BR-5 At most one Club Owner can be bootstrapped by the provisioning script.
* BR-6 Terms acceptance is timestamped at registration.

## 8. API requirements

Base path `/api/v1`. Errors use `{ "detail": string, "code": string }`.

| Method | Path | Auth | Body / Result |
| --- | --- | --- | --- |
| POST | `/auth/register` | – | `RegisterRequest` → 201 `UserRead` |
| POST | `/auth/login` | – | `LoginRequest` → 200 `TokenResponse` + Set-Cookie |
| POST | `/auth/refresh` | cookie | → 200 `TokenResponse` + rotated cookie |
| POST | `/auth/logout` | cookie | → 200 `{message}` + cookie cleared |
| GET | `/auth/me` | bearer | → 200 `UserRead` |
| GET | `/users/me` | bearer | → 200 `UserRead` |
| PATCH | `/users/me` | bearer | `ProfileUpdate` → 200 `UserRead` |
| POST | `/admin/coaches` | bearer + owner | `CoachCreate` → 201 `UserRead` |
| GET | `/admin/users` | bearer + owner | `?role&search&limit&offset` → 200 `UserRead[]` |
| GET | `/health` | – | → 200 `{status, environment}` |

`TokenResponse` = `{ access_token, token_type: "bearer", expires_in, user }`.
`UserRead` = `{ id, full_name, email, phone, role, is_active, created_at }`.

## 9. Database requirements

**`users`**

| Column | Type | Notes |
| --- | --- | --- |
| id | VARCHAR(36) | UUID primary key |
| full_name | VARCHAR(150) | trimmed, Arabic diacritics removed |
| email | VARCHAR(255) | unique, lowercased |
| phone | VARCHAR(16) | unique, E.164 `+989xxxxxxxxx` |
| password_hash | VARCHAR(255) | bcrypt |
| role | VARCHAR(32) | `club_owner` \| `coach` \| `student`, indexed |
| is_active | BOOLEAN | default true |
| terms_accepted_at | TIMESTAMPTZ | nullable |
| last_login_at | TIMESTAMPTZ | nullable |
| created_at / updated_at | TIMESTAMPTZ | server defaults |

**`refresh_tokens`** — `id`, `user_id` (FK → users, ON DELETE CASCADE),
`token_hash` (unique, SHA-256 hex), `expires_at`, `revoked_at`, `user_agent`,
`created_at`, `updated_at`.

## 10. Validation rules

| Field | Rule | Error code |
| --- | --- | --- |
| full_name | 3–150 chars, must contain letters | `validation_error` |
| email | RFC-compliant, lowercased | `validation_error` |
| phone | Iranian mobile; Persian/Arabic digits accepted; normalized | `validation_error` |
| password | ≥ 8 chars, ≤ 72 bytes, ≥1 letter, ≥1 digit | `validation_error` |
| terms_accepted | must be `true` | `validation_error` |
| identifier | 3–255 chars, email or phone | `validation_error` |

## 11. Error scenarios

| Scenario | HTTP | code |
| --- | --- | --- |
| Invalid body | 422 | `validation_error` |
| Email already used | 409 | `email_taken` |
| Phone already used | 409 | `phone_taken` |
| Wrong password / unknown account | 401 | `invalid_credentials` |
| Disabled account | 401 | `account_disabled` |
| Missing bearer token | 401 | `not_authenticated` |
| Invalid/expired access token | 401 | `invalid_token` |
| Missing refresh cookie | 401 | `missing_refresh_token` |
| Revoked/expired refresh token | 401 | `invalid_refresh_token` |
| Role not allowed | 403 | `insufficient_permissions` |
| Too many attempts | 429 | `rate_limited` |

## 12. Security considerations

* bcrypt with per-password salt; 72-byte guard; malformed hash never authenticates.
* Generic credential errors; dummy hash work for unknown accounts.
* Access token in memory only; refresh token httpOnly + SameSite + path-scoped.
* Rotation with server-side revocation; logout invalidates the token.
* RBAC enforced in dependencies and re-validated against the database.
* Rate limiting on login/register (single-instance limitation documented).
* CORS restricted to configured origins with credentials enabled.
* No secrets in the repository; `.env` ignored, `.env.example` documents keys.
* Owner provisioning is a server-side script, not an HTTP endpoint.

## 13. Acceptance criteria

1. Registration with valid data returns 201 and a `student` profile; a payload
   containing `role: "club_owner"` still produces a student.
2. Persian-digit phone input is stored as `+989xxxxxxxxx`.
3. Duplicate email or phone returns 409 with the documented code.
4. Weak password, invalid phone and unaccepted terms each return 422.
5. Login by email and by phone both succeed and set an httpOnly cookie.
6. `/auth/me` works with a valid token and fails with 401 without one.
7. Refresh rotates the cookie and rejects the old token afterwards.
8. Logout revokes the token and a replay fails with 401.
9. Students and coaches receive 403 on both admin endpoints.
10. Owner can create a coach and filter the user list by role.
11. `PATCH /users/me` cannot change `role`.
12. The login and registration pages are Persian, RTL and responsive, validate
    on the client and show Persian error messages.

## 14. Testing requirements

* **Unit:** password hashing/verification, JWT encode/decode/expiry/tamper,
  refresh token hashing and rotation, phone normalization (all formats,
  Persian/Arabic digits), rate limiter window and reset, frontend validation
  and formatting helpers, Jalali and currency formatters.
* **Integration:** every endpoint's happy path, each validation failure, each
  authorization denial, cookie attributes, refresh replay, logout replay.
* **Component:** login/registration render Persian labels, surface validation
  errors, show loading state and disable submit while pending.
* **E2E (Playwright):** register → login → dashboard → logout smoke flow.
* Tests must be executed and their output reported; no test may be weakened to
  reach green.
