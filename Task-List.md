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

## Phase 3: User Management

- [ ] Create `SPEC.md`.
- [ ] Create `PLAN.md`.
- [ ] Implement coach management UI.
- [ ] Implement student management UI.
- [ ] Implement role-specific access refinements.
- [ ] Write automated tests.

> Foundation already in place: `POST /api/v1/admin/coaches` and
> `GET /api/v1/admin/users` are implemented and tested for the owner role.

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
