# Task-List — Club Management System

Central progress tracker. `[x]` means the work is done **and verified**.
Anything not ticked is not claimed as working.

---

## Phase 1: Project Initialization

- [x] Inspect existing project.
- [x] Analyze existing architecture (empty repository, single `README.md`).
- [x] Define project structure (`backend/`, `frontend/`, `docs/`).
- [x] Create `AGENTS.md`.
- [x] Create `Task-List.md`.
- [x] Create documentation directories.
- [x] Create initial ADRs (0001–0006).
- [x] Define Iranian localization strategy (ADR-0005).
- [x] Add `.gitignore` and `.env.example`.

## Phase 2: Authentication

- [x] Create authentication `SPEC.md`.
- [x] Create authentication `PLAN.md`.
- [x] Design authentication database models (`users`, `refresh_tokens`).
- [x] Write failing backend tests (unit + integration).
- [x] Implement password hashing (bcrypt, 72-byte guard).
- [x] Implement registration (students only).
- [x] Implement login (email or Iranian mobile).
- [x] Implement JWT access tokens + rotating refresh tokens.
- [x] Implement RBAC (`club_owner`, `coach`, `student`) on the backend.
- [x] Create login frontend page.
- [x] Create registration frontend page.
- [x] Connect frontend to backend through the API service layer.
- [x] Run automated tests (backend + frontend).
- [x] Provision the initial Club Owner through a controlled script.
- [x] Fix session-restore ordering in `frontend/src/main.ts` so reloading a
      protected route no longer bounces to the login page (found while verifying
      the XAMPP build in a real browser).

## Phase 3: User Management

- [x] Create `SPEC.md` (`docs/features/user-management/SPEC.md`).
- [x] Create `PLAN.md` (`docs/features/user-management/PLAN.md`).
- [ ] Record ADR-0007 (soft deactivation instead of delete).
- [ ] Change `GET /api/v1/admin/users` to a paginated envelope with owner
      exclusion, `role`/`is_active` filters, normalized search and stable order.
- [ ] Add `GET /api/v1/admin/users/{id}`.
- [ ] Add `PATCH /api/v1/admin/users/{id}` (name, email, phone only).
- [ ] Add `PATCH /api/v1/admin/users/{id}/status` (activate/deactivate).
- [ ] Revoke a member's refresh tokens on deactivation; keep roles immutable and
      reject `club_owner` targets.
- [ ] Write failing backend unit tests (service rules, guards, conflicts,
      revocation).
- [ ] Write failing backend integration tests (authz, pagination, filters,
      error codes).
- [ ] Add frontend types, API service and Pinia users store.
- [ ] Implement role-specific access refinements (owner-only routes and nav,
      guard redirects for coach/student).
- [ ] Implement coach management UI (list, search, filter, create, edit,
      deactivate/reactivate).
- [ ] Implement student management UI (list, search, filter, edit,
      deactivate/reactivate).
- [ ] Add Persian locale strings, Jalali dates, Persian digits and RTL layout.
- [ ] Write frontend store, component and router tests.
- [ ] Run backend and frontend suites and report the actual output.

> Foundation already in place: `POST /api/v1/admin/coaches` and
> `GET /api/v1/admin/users` are implemented and tested for the owner role.
> The list endpoint currently returns a bare array; Phase 3 replaces it with a
> paginated envelope, so those tests must be updated with the change.

## Phase 4: Booking System

- [ ] Create `SPEC.md`.
- [ ] Create `PLAN.md`.
- [ ] Design booking database models.
- [ ] Implement coach availability.
- [ ] Implement schedules.
- [ ] Implement reservation creation.
- [ ] Implement reservation cancellation.
- [ ] Prevent double booking.
- [ ] Handle capacity limitations.
- [ ] Implement Jalali booking calendar.
- [ ] Write automated tests.

## Phase 5: Training Management

- [ ] Create `SPEC.md`.
- [ ] Create `PLAN.md`.
- [ ] Implement training sessions.
- [ ] Implement training plans.
- [ ] Implement attendance management.
- [ ] Write automated tests.

## Phase 6: Membership and Payments

- [ ] Create `SPEC.md`.
- [ ] Create `PLAN.md`.
- [ ] Implement membership plans.
- [ ] Implement expiration tracking.
- [ ] Implement payment records.
- [ ] Prepare Iranian payment gateway architecture.
- [ ] Write automated tests.

## Phase 7: Dashboard and Notifications

- [ ] Create `SPEC.md`.
- [ ] Create `PLAN.md`.
- [ ] Implement owner dashboard.
- [ ] Implement coach dashboard.
- [ ] Implement student dashboard.
- [ ] Implement notifications.
- [ ] Write automated tests.

## Phase 8: Final Verification

- [x] Run backend tests (`pytest`: 70 passed).
- [x] Run frontend tests (`vitest run`).
- [x] Run integration tests (HTTP through the ASGI app).
- [x] Verify permissions (student/coach denied admin routes; owner allowed).
- [x] Verify RTL (document level, logical CSS properties).
- [x] Verify Jalali dates (formatter + unit tests).
- [x] Verify Iranian timezone (`Asia/Tehran` in the date utilities).
- [x] Verify phone number validation (backend + frontend + tests).
- [x] Verify currency formatting (integer Rial storage, Toman display + tests).
- [x] Review security (hashing, rotating refresh tokens, RBAC, rate limit).
- [x] Review documentation.

## Phase 9: GitHub

- [x] Review Git status.
- [x] Update `.gitignore`.
- [x] Verify `.env.example`.
- [x] Create meaningful commits.
- [ ] Create GitHub repository `Club-Management-System` (blocked: no `gh` CLI and
      no credentials in the sandbox — only the already-connected remote is usable).
- [x] Push project to the connected remote (report the actual remote name).
- [x] Verify remote repository branch.

## Phase 10: Local XAMPP Deployment

- [x] Record `ADR-0007` (XAMPP Apache serves the SPA, `/api` is reverse-proxied).
- [x] Configure the Vite production base path `/club-management/` (dev server
      stays at `/`), and drive Vue Router from `import.meta.env.BASE_URL`.
- [x] Add the Apache configuration fragment (`deploy/apache/`) with `Alias`,
      `AllowOverride FileInfo`, `ProxyPass /api`, and `Require local`.
- [x] Add the SPA history-fallback `.htaccess` deployed beside `index.html`.
- [x] Create `scripts/build-and-deploy-xampp.ps1` (lockfile install, build,
      output validation, safe deploy, never touches the database).
- [x] Create `scripts/start-backend.ps1` and `scripts/stop-backend.ps1`.
- [x] Write the Persian setup guide `docs/XAMPP-LOCALHOST-SETUP.md`.
- [x] Update `README.md` and `AGENTS.md` for the XAMPP local architecture.
- [x] Verify the production build for `/club-management/`: `vue-tsc`, 35 unit
      tests, `npm run build`, the Apache alias/rewrite/proxy rules exercised
      locally, and a real browser run (registration, login, nested-route
      refresh, RTL, Jalali date, assets) against the deployed bundle.
- [ ] Verify on the Windows machine through `http://localhost/club-management/`
      (requires XAMPP, which is not available in the development sandbox).

## Phase 11: Automated Deployment Workflow

- [x] Add `scripts/deployment.config.ps1` (project path, htdocs path, app
      folder, backend address, GitHub remote/branch, build and test commands,
      backup root, backup count) with no credentials in it.
- [x] Add shared helpers `scripts/lib/deployment-common.ps1` (messages, config
      loading, path-safety checks, command execution, validation, confirmation).
- [x] Extend `build-and-deploy-xampp.ps1`: backup before replacing, automatic
      restore on failure, `-Rollback`, backup pruning, `-Yes`, and a guard that
      refuses htdocs root, drive root, the project folder, or a backup folder
      inside the deployed site.
- [x] Add `scripts/publish-github.ps1`: status check, remote-divergence check,
      secret/generated-path refusal, validation, diff review, confirmation,
      commit, non-force push and remote hash verification (`-DryRun` supported).
- [x] Add `scripts/deploy-all.ps1` with four separate steps and fail-fast
      behaviour.
- [x] Add beginner entry points `scripts/deploy-xampp.bat`,
      `scripts/publish-github.bat`, `scripts/deploy-all.bat`.
- [x] Write `docs/deployment/README.md` and `docs/deployment/TROUBLESHOOTING.md`
      in Persian; update `README.md` and `AGENTS.md`.
- [x] Test on Linux PowerShell 7.4.6: all scripts parse; deploy creates the
      site; second deploy backs up; rollback restores byte-identical files;
      pruning keeps `KeepBackups`; user files survive; failed build leaves the
      live site untouched; unsafe paths are refused; publish refuses `.env`/
      `.key` paths, refuses when the remote is ahead, and commits + pushes in an
      isolated test repository.
- [ ] Run the `.bat` files on the Windows machine (a `.bat` cannot be executed
      in the Linux sandbox) and confirm the real XAMPP + Apache hop.

---

## Mandatory Feature Workflow

1. Add the feature to `Task-List.md`.
2. Create its `SPEC.md`.
3. Create its `PLAN.md`.
4. Review the requirements and plan.
5. Write failing tests.
6. Implement the feature.
7. Run tests.
8. Update `Task-List.md`.
9. Create an ADR if a significant architectural decision was made.

Never skip this workflow.
