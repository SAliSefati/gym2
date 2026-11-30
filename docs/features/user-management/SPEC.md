# SPEC — User Management (Phase 3)

- **Feature:** `user-management`
- **Status:** Specification approved for implementation (no code written yet)
- **Owners:** Backend + Frontend
- **Related ADRs:** ADR-0001, ADR-0003, ADR-0005, ADR-0007 (planned: soft deactivation)
- **Depends on:** `authentication` (implemented)

## 1. Feature overview

Give the Club Owner one place to manage the club's people: create coach
accounts, browse and search coaches and students, keep their contact details
correct, and deactivate accounts that should no longer sign in — without
deleting their history.

Authentication already provides registration, login, rotating sessions, RBAC
and two owner-only endpoints (`POST /admin/coaches`, `GET /admin/users`). This
phase turns that foundation into a complete management surface: a paginated and
filterable directory API, per-user read/update endpoints, a reversible
activation switch, and Persian RTL screens for coaches and students.

## 2. Business objectives

* Let a club owner onboard a coach in under a minute, without developer help.
* Give the owner a trustworthy directory of every coach and student, searchable
  by name, email or mobile number.
* Keep records correct when a member changes their phone number, without
  opening a duplicate account.
* End a member's access immediately when they leave, while keeping their
  historical data for later modules (booking, attendance, payments).
* Expose nothing to coaches or students that only the club's management should
  see.

## 3. User stories

| # | As a | I want | So that |
| --- | --- | --- | --- |
| US-1 | club owner | to create a coach account with name, email, mobile and initial password | the coach can sign in the same day |
| US-2 | club owner | to see all coaches in a paged table | I can find someone without scrolling forever |
| US-3 | club owner | to see all students in a paged table | I know who trains at the club |
| US-4 | club owner | to search by name, email or mobile | I can answer a phone call quickly |
| US-5 | club owner | to filter by active/inactive status | I can review who has left |
| US-6 | club owner | to correct a member's name, email or mobile | our records stay accurate |
| US-7 | club owner | to deactivate a member | they can no longer sign in |
| US-8 | club owner | to reactivate a member | a returning member keeps their history |
| US-9 | club owner | to see when an account was created (Jalali) | I can judge how long they have been with us |
| US-10 | coach | to be denied the management screens | member data stays private |
| US-11 | student | to be denied the management screens | member data stays private |
| US-12 | club owner | to get clear Persian errors when an email or mobile is taken | I can fix the conflict myself |

## 4. Functional requirements

### Directory

* **FR-1** `GET /admin/users` returns a paginated envelope
  `{ items, total, limit, offset }` instead of a bare array. `total` is the
  count of matching accounts before `limit`/`offset` are applied.
* **FR-2** The directory always excludes `club_owner` accounts. Owners are
  provisioned only by `scripts/create_owner.py` and are not manageable through
  the API.
* **FR-3** Filters: `role` (`coach` | `student`), `is_active` (`true` |
  `false`, omitted = both), `search` (name, email or mobile), `limit`
  (1–200, default 50) and `offset` (≥ 0). `role=club_owner` is rejected with
  422 — silently returning an empty page would hide a client bug.
* **FR-4** Ordering is stable: `created_at DESC, id DESC`. The `id` tiebreaker
  guarantees that paging never repeats or skips a row created in the same
  second.
* **FR-5** `search` is trimmed, digit-normalized (Persian/Arabic → ASCII),
  diacritic-stripped and case-insensitive; it matches substrings of full name,
  email and phone. An empty or whitespace-only term is treated as absent.

### Per-account operations

* **FR-6** `GET /admin/users/{user_id}` returns one manageable account, or 404
  with `user_not_found`.
* **FR-7** `PATCH /admin/users/{user_id}` updates `full_name`, `email` and/or
  `phone`. At least one field is required; an empty body is 422.
* **FR-8** `PATCH /admin/users/{user_id}` never changes `role`, `password`,
  `is_active`, `email_verified`-style flags or timestamps. Unknown fields are
  ignored, as with registration role escalation.
* **FR-9** `PATCH /admin/users/{user_id}/status` with `{ is_active: boolean }`
  activates or deactivates a manageable account and returns the updated
  profile. The call is idempotent: repeating the same value returns 200 and
  changes nothing.
* **FR-10** Deactivating a member revokes every outstanding refresh token for
  that account. Because `get_current_user` re-reads the account on every
  request, the very next API call fails with 401 `account_disabled`, not only
  after the access token expires.
* **FR-11** Reactivating a member restores login; it does not revive revoked
  refresh tokens — the member signs in again.
* **FR-12** Accounts may be edited while inactive so typos can be fixed before
  reactivation.
* **FR-13** `club_owner` accounts are rejected as targets of update and status
  changes with 409 `owner_account_protected`. This is defensive: FR-2 already
  hides them, and the check prevents a hand-crafted ID from reaching one.
* **FR-14** No `DELETE` endpoint exists in this phase. Deactivation is the
  supported removal path.

### Club Owner UI

* **FR-15** The sidebar shows **مدیریت مربیان** and **مدیریت ورزشکاران** only to
  a `club_owner`; coach and student sessions never render those links.
* **FR-16** `/manage/coaches` and `/manage/students` are declared with
  `meta.requiresAuth` and `meta.roles: ['club_owner']`. A coach or student who
  types the URL is redirected to the dashboard, not shown a blank screen.
* **FR-17** Both screens share one list implementation: search box, status
  filter, pagination, empty state, loading state and an error state with retry.
* **FR-18** The coach screen adds **افزودن مربی**: a dialog with full name,
  email, mobile, initial password and a confirmation step. Field validation
  mirrors the backend before the request is sent.
* **FR-19** Each row offers **ویرایش** (name, email, mobile) and
  **غیرفعال‌سازی** / **فعال‌سازی**. Status changes require confirmation.
* **FR-20** Created dates are shown in Jalali, phone numbers and counts in
  Persian digits, emails and phone inputs with `dir="ltr"`, and status is shown
  as text plus colour (never colour alone).
* **FR-21** API failures map `code` values to Persian messages; `email_taken`
  and `phone_taken` name the conflicting field.
* **FR-22** After a successful create/edit/status change the list and its
  `total` refresh from the server rather than being patched optimistically.

## 5. Non-functional requirements

* `GET /admin/users` p95 < 300 ms for 10 000 accounts on one instance; one
  `SELECT` plus one `COUNT` per request, no N+1 queries.
* Existing indexes on `role`, `email` and `phone` cover the equality filters.
  Substring search (`lower(...) LIKE '%term%'`) is a sequential scan; the club
  scale target makes that acceptable now, with a trigram index documented as
  the follow-up (see PLAN §10).
* No response ever contains `password_hash`, refresh tokens or session data.
* Timestamps remain timezone-aware UTC; display uses `Asia/Tehran` + Jalali.
* UI must work from 360 px upwards, use logical CSS properties, and never set
  `direction: rtl` on a component.
* Dialogs trap focus, restore focus on close, close with Escape and expose
  labelled controls; tables have a caption or `aria-label`.
* The management screens add no new runtime dependency.

## 6. Roles and permissions

| Capability | Club Owner | Coach | Student | Anonymous |
| --- | --- | --- | --- | --- |
| View dashboard | ✅ | ✅ | ✅ | ❌ |
| Read/update own profile | ✅ | ✅ | ✅ | ❌ |
| List coaches/students (paged, filtered) | ✅ | ❌ | ❌ | ❌ |
| Read a coach/student record | ✅ | ❌ | ❌ | ❌ |
| Create a coach | ✅ | ❌ | ❌ | ❌ |
| Edit a coach/student's details | ✅ | ❌ | ❌ | ❌ |
| Activate/deactivate a coach/student | ✅ | ❌ | ❌ | ❌ |
| View or manage a `club_owner` account | ❌ | ❌ | ❌ | ❌ |
| Change any role | ❌ | ❌ | ❌ | ❌ |
| Delete an account | ❌ | ❌ | ❌ | ❌ |

Coach and student denial is enforced on the backend (`require_roles`), not only
by hidden links or router guards.

## 7. Business rules

* **BR-1** One deployment serves one club. There is no `club_id` yet; every
  manageable account belongs to that club. Multi-club scoping is a later
  decision and would need an ADR.
* **BR-2** A "manageable account" is a `coach` or a `student`. Owners are
  outside the directory by construction.
* **BR-3** Roles are immutable through user management. Promotion, demotion and
  owner transfer are not supported in this phase.
* **BR-4** Deactivation is soft. The row, its `refresh_tokens` and every future
  relation (bookings, attendance, payments) stay in place; only authentication
  stops.
* **BR-5** Email and mobile stay globally unique across owners, coaches and
  students, so an edit can conflict with an account the owner cannot see. The
  conflict response names the field, never the other account.
* **BR-6** A deactivated account cannot log in, cannot refresh and cannot use
  an access token it already holds.
* **BR-7** Deactivation is reversible only by an explicit activation call; no
  timer or automatic expiry exists.
* **BR-8** Editing an account cannot change its `created_at`; the directory
  keeps its original join date.
* **BR-9** Coaches are created only by an owner, with an initial password the
  owner chooses and communicates out of band. There is no coach self-signup.
* **BR-10** Students are created by public registration only. Owner-created
  student accounts are out of scope for this phase.
* **BR-11** Password reset/change for another user is out of scope; the member
  uses the existing account flow once it exists, and support is manual today.

## 8. API requirements

Base path `/api/v1`. Errors keep the uniform envelope
`{ "detail": string, "code": string }`. All `/admin/*` routes require a bearer
token and the `club_owner` role.

| Method | Path | Query / Body | Success |
| --- | --- | --- | --- |
| POST | `/admin/coaches` | `CoachCreate` | 201 `UserRead` (existing) |
| GET | `/admin/users` | `role`, `is_active`, `search`, `limit`, `offset` | 200 `UserListResponse` |
| GET | `/admin/users/{user_id}` | – | 200 `UserRead` |
| PATCH | `/admin/users/{user_id}` | `AdminUserUpdate` | 200 `UserRead` |
| PATCH | `/admin/users/{user_id}/status` | `UserStatusUpdate` | 200 `UserRead` |

```text
UserListResponse = { items: UserRead[], total: int, limit: int, offset: int }
UserRead         = { id, full_name, email, phone, role, is_active, created_at }
AdminUserUpdate  = { full_name?, email?, phone? }      # at least one required
UserStatusUpdate = { is_active: bool }
CoachCreate      = { full_name, email, phone, password }  # unchanged
```

Contract notes:

* **Breaking change:** `GET /admin/users` changes from `UserRead[]` to
  `UserListResponse`. The frontend has no consumer yet, so the change lands
  with updated integration tests in the same commit.
* `is_active=true|false` is parsed strictly; any other value is 422.
* `limit` above 200 is clamped by validation (422), not silently reduced.
* Responses keep the existing `UserRead` shape; no new fields are added, so the
  frontend `AuthUser` type can be reused as the row type.

## 9. Database requirements

**No schema change and no Alembic revision in this phase.**

| Column used | Purpose |
| --- | --- |
| `users.id` | detail/update/status path parameter |
| `users.role` | directory filter; existing index |
| `users.is_active` | status filter and authentication gate |
| `users.full_name` / `email` / `phone` | search and edit; email/phone unique indexes |
| `users.created_at` | ordering and Jalali join date |
| `users.updated_at` | stamped on every edit and status change |
| `refresh_tokens.user_id` / `revoked_at` | mass revocation on deactivation |

Deactivation time is not stored separately; `updated_at` records when the row
last changed, which is sufficient until audit logging exists (out of scope).
`RefreshTokenRepository.revoke_all_for_user` already exists and is reused.

## 10. Validation rules

| Field | Rule | On failure |
| --- | --- | --- |
| `user_id` | non-empty string; unknown ID | 404 `user_not_found` |
| `full_name` | 3–150 chars, must contain a letter, diacritics/digits normalized | 422 `validation_error` |
| `email` | RFC-compliant, trimmed, lowercased | 422 `validation_error` |
| `phone` | Iranian mobile; Persian/Arabic digits accepted; stored E.164 | 422 `validation_error` |
| `password` (coach create) | ≥ 8 chars, ≤ 72 bytes, ≥ 1 letter, ≥ 1 digit | 422 `validation_error` |
| update body | at least one of `full_name`, `email`, `phone` | 422 `validation_error` |
| `role` query | `coach` or `student` | 422 `validation_error` |
| `is_active` query/body | strict boolean | 422 `validation_error` |
| `limit` | integer 1–200 | 422 `validation_error` |
| `offset` | integer ≥ 0 | 422 `validation_error` |
| `search` | ≤ 150 chars after trim | 422 `validation_error` |

Validation lives in Pydantic schemas at the edge and is repeated where business
meaning matters in `UserService` (target exists, target is manageable, unique
email/phone).

## 11. Error scenarios

| Scenario | HTTP | code |
| --- | --- | --- |
| No bearer token | 401 | `not_authenticated` |
| Invalid/expired token | 401 | `invalid_token` |
| Deactivated caller | 401 | `account_disabled` |
| Caller is coach or student | 403 | `insufficient_permissions` |
| Target ID does not exist | 404 | `user_not_found` |
| Target is a `club_owner` | 409 | `owner_account_protected` |
| Email belongs to another account | 409 | `email_taken` |
| Phone belongs to another account | 409 | `phone_taken` |
| Body/query fails validation | 422 | `validation_error` |
| Duplicate coach on create | 409 | `email_taken` / `phone_taken` |

All 404s and 409s on management routes are reachable only by an owner, so they
leak nothing to other roles. The conflict message never names the account that
holds the value.

## 12. Security considerations

* Authorization is enforced in `require_roles(UserRole.CLUB_OWNER)` on the
  router, and re-checked against the database on every request — never from the
  token claim alone.
* Owner accounts are excluded from the directory and protected as targets, so
  the API cannot be used to disable the club's administrator.
* Roles are not writable, closing the escalation path that registration already
  blocks.
* `password_hash` is never serialized; the create-coach password is write-only
  and never logged (logging rules already forbid request bodies).
* Deactivation revokes all refresh tokens and blocks the next access-token use,
  so a removed member loses access immediately, not after 15 minutes.
* Search input is bound as a SQL parameter; no string interpolation reaches
  SQL. `limit`/`offset` are validated to keep queries bounded.
* Deactivation is preferred over deletion, preserving referential history for
  later modules; an ADR will record the decision (ADR-0007).
* No secrets, tokens or `.env` values are added to the repository.

## 13. Acceptance criteria

1. An anonymous request to any `/admin/users*` route returns 401
   `not_authenticated`.
2. A coach and a student each receive 403 `insufficient_permissions` on list,
   detail, update and status routes.
3. An owner receives `{items, total, limit, offset}` with `total` independent
   of the page size, and paging through the result yields no duplicates and no
   gaps.
4. `role=coach` returns only coaches; `is_active=false` returns only disabled
   accounts; `role=club_owner` returns 422.
5. A search for `۰۹۱۲` finds the account stored as `+98912…`, and a search for
   an accented Persian name finds the normalized stored name.
6. `GET /admin/users/{id}` returns the account; an unknown ID returns 404
   `user_not_found`.
7. `PATCH /admin/users/{id}` updates the name/email/phone, ignores a supplied
   `role`, and returns 409 `email_taken` or `phone_taken` on a collision.
8. An empty PATCH body returns 422.
9. Deactivating a member makes their login fail with 401 `account_disabled`,
   their refresh fail, and their existing access token fail on the next call.
10. Deactivating twice returns 200 both times; activating restores login.
11. Updating or toggling a `club_owner` ID returns 409
    `owner_account_protected`.
12. The owner sees both management links; coach and student sessions do not,
    and navigating to `/manage/coaches` redirects them to the dashboard.
13. The coach screen creates a coach with Persian validation, shows the new row
    with a Jalali date, and displays `email_taken`/`phone_taken` in Persian.
14. The student screen filters, searches and pages without a full page reload,
    showing loading, empty and error states.
15. All new user-facing text comes from `src/locales/fa-IR/`; no Persian string
    is hard-coded in a component.

## 14. Testing requirements

* **Unit (backend):** `UserService` list filters, owner exclusion, search
  normalization, pagination totals, stable ordering; detail/update/status
  rules; owner-target protection; conflict handling against an owner's
  email/phone; token revocation on deactivation; idempotent status changes.
* **Integration (backend):** every endpoint's happy path; 401/403 for each
  non-owner role; envelope shape and `total`; each filter and its invalid
  values; 404/409/422 cases from §11; deactivate → login/refresh/access-token
  denial; reactivate → login restored.
* **Frontend store:** filters, pagination, loading/error flags, refresh after
  mutation, reset on role change.
* **Frontend components/views:** Persian labels, Jalali dates and Persian
  digits, empty/loading/error states, create-coach validation and conflict
  messages, edit prefill, confirmation before status change, focus handling.
* **Router:** non-owner redirect; guest redirect to login with `redirect`
  query; owner access.
* **E2E (Playwright):** owner signs in → creates a coach → deactivates them →
  the coach's login fails → owner reactivates → the coach signs in.
* TDD order applies: failing test, confirmed failure, minimum implementation,
  green, refactor. Test output is reported from an actual run; if the sandbox
  cannot run Playwright, that is reported as "not executed", not as a pass.

## 15. Out of scope

* Hard delete, anonymization or data export.
* Changing roles, transferring ownership, managing `club_owner` accounts.
* Owner-initiated student creation or bulk CSV import.
* Password reset/change by the owner, email/SMS invitations, verification.
* Per-coach student assignment, membership plans or attendance (Phases 4–6).
* Audit-log table, deactivation reasons, `deactivated_at`/`deactivated_by`.
* Advanced sorting (by name/date), saved filter presets, column selection.
* Multi-club tenancy and `club_id` scoping.
* Self-service profile editing UI (the API already exists).

## 16. Assumptions

* One deployment = one club; existing rows all belong to the same club.
* The owner keeps coach credentials out of band; no invitation email exists
  yet (email delivery is a later module).
* Club scale is small enough (≤ 10 000 accounts) that substring search without
  a trigram index is acceptable for this phase.
* The existing `UserRead` contract is sufficient for both list rows and detail;
  no avatar, notes or membership fields are needed yet.
