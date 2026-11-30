# PLAN — User Management (Phase 3)

- **Feature:** `user-management`
- **Spec:** [SPEC.md](./SPEC.md)
- **Status:** Planned (documents only; no code written yet)
- **Prerequisite:** `authentication` implemented and green (70 backend tests,
  35 frontend tests at the end of Phase 2)

## 1. Implementation overview

Extend the existing owner-only administration slice instead of building a new
one. On the backend, `UserService` gains read/update/status operations with the
owner-exclusion and conflict rules, `GET /admin/users` moves to a paginated
envelope, and three new routes sit beside `POST /admin/coaches`. On the
frontend, one owner-only list view serves both roles through a route prop, a
Pinia store owns filters/pagination, and the existing HTTP layer and Persian
locale carry the requests and copy.

The work is deliberately additive: no new table, no new dependency, no change
to authentication semantics beyond revoking sessions on deactivation (which
reuses `RefreshTokenRepository.revoke_all_for_user`).

## 2. Technical approach

* **Layering (ADR-0001):** endpoints only parse/authorize and translate domain
  errors; `UserService` owns rules (`user_not_found`, `owner_account_protected`,
  uniqueness) and commits; `UserRepository` owns SQL; schemas validate at the
  edge.
* **Owners outside the directory:** the repository query always adds
  `User.role != club_owner`; the service also rejects owner targets for
  detail/update/status. Defence in depth against hand-crafted IDs.
* **Pagination:** one filtered `SELECT` with `ORDER BY created_at DESC, id DESC`
  plus one filtered `COUNT`. The endpoint assembles `UserListResponse`; the
  service returns `(items, total)` as it already does.
* **Soft deactivation (ADR-0007, to be written):** flip `is_active`, revoke
  tokens, return the profile. No delete path. `get_current_user` already reads
  `is_active` from the database per request, so the effect is immediate.
* **Search normalization:** reuse `normalize_digits` and
  `strip_arabic_diacritics` from `app/utils` on the incoming term, then a
  parameterized `LIKE` on `lower(full_name)`, `lower(email)` and `phone`. Names
  are stored normalized, so both sides of the comparison agree.
* **State refresh over optimism:** after create/edit/status the store re-fetches
  the current page, so `total` and ordering stay server-authored.
* **Shared UI:** `/manage/coaches` and `/manage/students` render the same
  `UsersListView` with `props: { role }`; only the coach route exposes the
  create dialog. Copy lives under `messages.users`.
* **No schema change:** `is_active`, `updated_at` and the existing unique
  indexes cover the feature.

## 3. Components

### Backend (existing files unless noted)

| File | Change |
| --- | --- |
| `app/schemas/user.py` | add `AdminUserUpdate`, `UserStatusUpdate`, `UserListResponse`; reuse existing field validators; require at least one update field |
| `app/repositories/user_repository.py` | owner exclusion on all reads; `is_active` filter; stable ordering with `id` tiebreaker; search normalization |
| `app/services/user_service.py` | `get_manageable_user`, `update_user`, rewrite `set_active` (guards + revocation); list passthrough unchanged in shape |
| `app/api/v1/endpoints/admin.py` | envelope response model, two new routes, status route; `summary` on each |
| `app/core/exceptions.py` | no new class needed — reuse `NotFoundError`/`ConflictError` with `code` |
| `tests/unit/test_user_service.py` *(new)* | unit coverage |
| `tests/integration/test_user_management.py` *(new)* | endpoint/authz coverage |
| `tests/integration/test_rbac.py` | update list assertions to the envelope; add 403 cases for new routes |

### Frontend

| File | Change |
| --- | --- |
| `src/types/user.ts` *(new)* | `UserListParams`, `UserListResponse`, `AdminUserUpdatePayload`, `CoachCreatePayload` |
| `src/services/users.ts` *(new)* | `listUsers`, `getUser`, `updateUser`, `setUserStatus`, `createCoach` |
| `src/stores/users.ts` *(new)* | per-role list state, filters, pagination, loading/error, actions |
| `src/views/UsersListView.vue` *(new)* | header, filters, table, pagination, dialogs, states |
| `src/components/users/UserTable.vue` *(new)* | RTL table, status badge, row actions |
| `src/components/users/UserFilters.vue` *(new)* | search input, status select, result count |
| `src/components/users/CoachCreateDialog.vue` *(new)* | validated coach form |
| `src/components/users/UserEditDialog.vue` *(new)* | name/email/phone form |
| `src/components/users/StatusConfirmDialog.vue` *(new)* | activate/deactivate confirmation |
| `src/components/users/PaginationBar.vue` *(new)* | previous/next with page info |
| `src/layouts/DashboardLayout.vue` | owner-only nav links |
| `src/router/index.ts` | two routes with `meta.roles` |
| `src/locales/fa-IR/index.ts` | `users` namespace; `owner_account_protected`, `user_not_found` messages |
| `src/views/DashboardView.vue` | owner shortcut cards to both lists |
| `tests/usersStore.spec.ts`, `tests/UsersListView.spec.ts` *(new)* | store + view coverage |
| `tests/e2e/users.spec.ts` *(new)* | owner create/deactivate/reactivate flow |

`AuthUser` in `src/types/auth.ts` is reused as the row type; no duplicate shape.

## 4. Backend tasks

- [ ] Write failing unit tests for service rules (list filters, guards, update
      conflicts, status + revocation).
- [ ] Write failing integration tests for all five admin routes and authz.
- [ ] Add `AdminUserUpdate` (≥ 1 field) and `UserStatusUpdate` schemas with the
      existing name/email/phone validators.
- [ ] Add `UserListResponse` and switch `GET /admin/users` to it.
- [ ] Update `UserRepository.list_users`: exclude owners, accept `is_active`,
      normalize the search term, order by `created_at DESC, id DESC`.
- [ ] Add `UserRepository.get_manageable(user_id)` returning only coaches and
      students.
- [ ] Implement `UserService.get_manageable_user` → 404 / 409 on owner.
- [ ] Implement `UserService.update_user` with uniqueness checks excluding the
      target itself.
- [ ] Rework `UserService.set_active`: guard target, no-op when unchanged,
      revoke tokens on deactivation, single commit.
- [ ] Add `GET`, `PATCH` and `PATCH …/status` routes with `response_model` and
      `summary`; keep the router-level owner dependency.
- [ ] Run `pytest`, `ruff check`, and report actual output.

## 5. Frontend tasks

- [ ] Add types and the API service module.
- [ ] Add the Pinia store: `role`, `items`, `total`, `limit`, `offset`,
      `search`, `isActive`, `loading`, `error`; `fetchList`, `createCoach`,
      `updateUser`, `setStatus`, `reset`; guard against out-of-order responses
      with a request sequence counter.
- [ ] Register owner-only routes (`/manage/coaches`, `/manage/students`) with
      `meta.requiresAuth` and `meta.roles: ['club_owner']`.
- [ ] Add owner-only sidebar links; hide them for coach/student.
- [ ] Build `UsersListView` with debounced search (≈ 350 ms), status filter,
      page size 20, empty/loading/error states.
- [ ] Build the table with Jalali `created_at` (`formatJalaliDate`), Persian
      digits (`toPersianDigits`), LTR email/phone cells, text + colour status.
- [ ] Build the coach create dialog (client validation mirroring the backend,
      password strength hint, duplicate-email/phone messages).
- [ ] Build the edit dialog (prefilled, only changed fields sent) and the
      status confirmation dialog; restore focus on close.
- [ ] Add Persian strings under `messages.users` and the two new error codes.
- [ ] Add owner shortcut cards on the dashboard.
- [ ] Run `npm run typecheck`, `npm run test`, `npm run build`; report output.

## 6. Database changes

None. `users.role`, `users.is_active`, `users.updated_at`, unique
`email`/`phone` indexes and `refresh_tokens` already exist from migration
`0001_initial_schema`. No Alembic revision is created in this phase, and
`0001` is not edited.

If a later phase needs `deactivated_at` / `deactivated_by`, it arrives with its
own revision and audit-log ADR.

## 7. API implementation steps

1. **Schemas first (TDD red):** add `UserListResponse`, `AdminUserUpdate`
   (validator requiring at least one field, reusing `_validate_full_name`,
   `_validate_phone`, email lowering) and `UserStatusUpdate`.
2. **Repository:** add `get_manageable`; extend `list_users` with
   `is_active`, owner exclusion, normalized search and the `id` tiebreaker.
3. **Service:** implement `get_manageable_user`, `update_user`, and rewrite
   `set_active` to guard, short-circuit no-ops and revoke tokens. Commit once
   per operation and refresh the row before returning.
4. **Endpoints:** `GET /admin/users` returns the envelope; add
   `GET /admin/users/{user_id}`, `PATCH /admin/users/{user_id}`,
   `PATCH /admin/users/{user_id}/status`. Each declares `response_model`,
   `summary` and stays under the existing owner dependency.
5. **Errors:** reuse `DomainError` mappings; new codes are `user_not_found`
   (404) and `owner_account_protected` (409). `main.py` needs no change.
6. **Tests:** update `test_rbac.py` for the envelope, add
   `test_user_management.py` and `test_user_service.py`; ensure each 401/403 is
   asserted explicitly.
7. **Docs:** OpenAPI summaries serve as living API docs at `/docs`; tick
   `Task-List.md` as each item lands.

### Contract change note

`GET /api/v1/admin/users` changes from `UserRead[]` to
`{items, total, limit, offset}`. Nothing in `frontend/src` calls it today
(`services/auth.ts` only uses `/auth/*` and `/users/me`), so the change is
isolated to the backend tests and the new frontend service in this phase.
`test_owner_lists_and_filters_users` and `test_owner_can_search_users` must be
updated in the same commit as the endpoint, not loosened.

## 8. TDD test cases

| Layer | Case |
| --- | --- |
| Unit | `list_users` excludes `club_owner` rows even with no role filter |
| Unit | `role=coach` / `role=student` filtering, `is_active` both values and omitted |
| Unit | search matches name substring, email case-insensitively, phone from Persian digits |
| Unit | search strips Arabic diacritics and handles whitespace-only term as absent |
| Unit | `total` counts all matches while `items` respects `limit`/`offset` |
| Unit | paging by `created_at DESC, id DESC` returns no duplicates across pages |
| Unit | `get_manageable_user`: coach found, student found, owner → 409, unknown → 404 |
| Unit | `update_user`: each field alone, all fields, unchanged values are a no-op |
| Unit | `update_user`: email/phone conflict with another account → 409 with code |
| Unit | `update_user`: conflict check excludes the target's own current email/phone |
| Unit | `update_user`: owner target → 409 before any write |
| Unit | `set_active(false)`: revokes all refresh tokens, sets flag, one commit |
| Unit | `set_active(true)`: restores flag, does not un-revoke tokens |
| Unit | `set_active` with the current value is idempotent and does not revoke tokens |
| Unit | `set_active` unknown ID → 404 `user_not_found`; owner ID → 409 |
| Integration | anonymous: 401 on list, detail, update, status |
| Integration | coach and student: 403 `insufficient_permissions` on all four |
| Integration | owner list: envelope keys, `total` stable across `limit=1` pages |
| Integration | owner list: `role`, `is_active`, combined filters |
| Integration | owner list: `role=club_owner` → 422; `limit=0`, `limit=201`, `offset=-1` → 422 |
| Integration | owner list: search by Persian digits finds E.164-stored phone |
| Integration | detail: 200 for coach and student; 404 unknown; 409 owner |
| Integration | update: 200 with normalized phone; `role` in body ignored; empty body 422 |
| Integration | update: duplicate email → 409 `email_taken`; duplicate phone → 409 `phone_taken` |
| Integration | status: deactivate → target login 401 `account_disabled`; refresh 401; old access token 401 |
| Integration | status: deactivate is idempotent (200 twice), reactivate restores login |
| Integration | create coach still 201 and only owner-allowed (regression) |
| Frontend store | `fetchList` sends role/filters/pagination and stores `total` |
| Frontend store | stale response from an earlier search is ignored (sequence guard) |
| Frontend store | `setStatus`/`updateUser` trigger a list refresh; errors set `error` |
| Frontend view | coach screen renders Persian title, columns, Jalali date and Persian digits |
| Frontend view | search and status filter refetch; empty result shows the empty state |
| Frontend view | API failure shows the Persian message and a working retry |
| Frontend view | create coach: required fields, password rules, `email_taken` message |
| Frontend view | edit dialog prefills; confirm dialog blocks status change until accepted |
| Router | student/coach visiting `/manage/coaches` lands on the dashboard |
| Router | guest visiting a management route lands on login with `redirect` |
| E2E | owner creates coach → deactivates → coach login fails → reactivates → login succeeds |

## 9. Dependencies

No new packages. Backend: existing FastAPI, Pydantic, SQLAlchemy, pytest stack.
Frontend: existing Vue, Pinia, Axios, Vitest, Vue Test Utils. Playwright is
already configured for e2e but its browsers may be unavailable in the sandbox;
that will be reported as "not executed" rather than skipped silently.

## 10. Potential risks

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Envelope change breaks an unseen client | Runtime error | Repo-wide search confirms no consumer; update tests in the same commit; document in SPEC §8 |
| Substring search scans the table | Slow list at scale | Club-scale target; keep `limit ≤ 200`; follow-up `pg_trgm` index or prefix search when volume grows |
| Search normalization drifts from stored names | Missed results | Reuse `normalize_digits`/`strip_arabic_diacritics` on both write and query; unit test Persian digits and diacritics |
| Owner disables the only administrator | Club locked out | Management routes exclude and reject owner targets; provisioning script remains the owner path |
| Deactivated member keeps a session | Unauthorized access | Revoke all refresh tokens; `get_current_user` re-reads `is_active` per request |
| Unique conflicts with invisible owner accounts | Confusing 409 | Field-specific code and Persian message; never reveal the holder |
| Pagination drift on equal timestamps | Duplicate/skipped rows | `id` tiebreaker in `ORDER BY` |
| Table unusable on a phone | Owner cannot manage on mobile | Card layout under 640 px, logical properties, RTL check |
| Focus trapped or lost in dialogs | Keyboard users blocked | Focus trap, restore on close, Escape handling, tested |
| Playwright browsers missing | E2E not run | Keep the spec, report "not executed" explicitly; cover logic with store/view tests |

## 11. Verification commands

```bash
cd backend
./.venv/bin/python -m pytest -q
./.venv/bin/python -m ruff check app tests

cd ../frontend
npm run typecheck
npm run test
npm run build
```

Results are pasted from real runs. A failing check is fixed, not silenced.

## 12. Definition of Done

- [ ] `SPEC.md` and `PLAN.md` reviewed before any code.
- [ ] ADR-0007 (soft deactivation instead of delete) written and linked.
- [ ] `GET /admin/users` returns the paginated envelope with owner exclusion,
      filters, normalized search and stable ordering.
- [ ] `GET /admin/users/{id}`, `PATCH /admin/users/{id}` and
      `PATCH /admin/users/{id}/status` implemented with the documented codes.
- [ ] Owner accounts are unreadable and immutable through the API; roles stay
      immutable.
- [ ] Deactivation revokes sessions and blocks the next request; reactivation
      restores login.
- [ ] Owner-only management routes, sidebar links and guard redirects in the
      frontend.
- [ ] Coach screen: list, search, filter, create, edit, deactivate/reactivate.
- [ ] Student screen: list, search, filter, edit, deactivate/reactivate.
- [ ] All UI copy from `src/locales/fa-IR/`; RTL, Jalali dates, Persian digits,
      LTR email/phone.
- [ ] Backend unit + integration tests and frontend store/view/router tests
      written and actually executed green; Ruff and `vue-tsc` clean.
- [ ] `npm run build` succeeds.
- [ ] `Task-List.md` ticked item by item; no secrets committed.
- [ ] Changes committed with conventional messages.
