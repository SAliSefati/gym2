# AGENTS.md — Club Management System

This document is the contract for any AI agent (or human) working on this
repository. Read it before changing code. If a rule here conflicts with a
one-off request, raise the conflict instead of silently breaking the rule.

---

## 1. Project overview

Club Management System (سامانه مدیریت باشگاه ورزشی) is a platform for Iranian
sports clubs. It connects three roles — **Club Owner** (مدیر باشگاه), **Coach**
(مربی) and **Student** (ورزشکار) — and replaces paper schedules, manual
attendance and phone-based booking with one system.

Current milestone: **foundation + authentication**. Later modules (booking,
training, membership, payments, notifications, reporting) are planned but must
not be implemented before their `SPEC.md` and `PLAN.md` exist.

## 2. Technology stack

| Layer | Technology |
| --- | --- |
| Frontend | Vue 3 (Composition API) + TypeScript, Vue Router, Pinia, Axios, Vite |
| Frontend tests | Vitest, Vue Test Utils, Playwright (e2e) |
| Backend | Python 3.11+, FastAPI, Pydantic v2, SQLAlchemy 2 (async), Alembic |
| Database | PostgreSQL in production; SQLite (aiosqlite) for local dev and tests |
| Auth | JWT access tokens (HS256) + opaque rotating refresh tokens |
| Quality | pytest, pytest-asyncio, HTTPX, Ruff, vue-tsc |
| Local hosting (Windows) | XAMPP Apache 2.4 — serves the built SPA and reverse-proxies `/api` |

Do not replace a listed technology without an ADR and explicit approval.

## 3. Architecture

Backend is a four-layer stack; each layer may only call the one below it:

```
api/  ->  services/  ->  repositories/  ->  models/
             |
          schemas/ (contract with the outside world)
          core/    (config, security, errors, logging, rate limiting)
```

* **api** — HTTP only: parse, authorize route, translate domain errors.
* **services** — business rules, transaction boundaries, authorization logic.
* **repositories** — the only place that writes SQL.
* **models** — ORM entities; no business methods that need I/O.
* **schemas** — Pydantic models for request/response; validation lives here.

Frontend: `views` compose `components`, `stores` hold state, `services` own HTTP,
`router` guards access, `locales/fa-IR` owns every Persian string, `utils`
holds pure helpers.

## 4. Directory structure

```
backend/
  app/api/v1/endpoints/   # one module per resource
  app/api/deps.py         # auth + RBAC dependencies
  app/core/               # config, security, exceptions, logging, rate_limit
  app/db/                 # engine, session, declarative base
  app/models/             # SQLAlchemy models
  app/repositories/       # data access
  app/schemas/            # Pydantic contract
  app/services/           # business logic
  app/utils/              # phone, digits, text helpers
  alembic/versions/       # migrations
  scripts/                # operational scripts (owner provisioning)
  tests/unit/             # pure logic
  tests/integration/      # HTTP against the ASGI app

frontend/
  src/components/         # reusable UI
  src/layouts/            # auth + dashboard shells
  src/views/              # route-level pages
  src/router/             # routes and guards
  src/stores/             # Pinia
  src/services/           # axios instance + API modules
  src/locales/fa-IR/      # all user-facing Persian text
  src/types/              # shared TypeScript types
  src/utils/              # validation, formatting, Jalali dates
  tests/                  # Vitest specs, e2e/

docs/
  ADR/                    # architecture decision records
  features/<feature>/     # SPEC.md + PLAN.md
```

## 5. Coding conventions

* Python: 4 spaces, `from __future__ import annotations`, full type hints on
  public functions, docstrings explaining *why*. Line length 100 (Ruff).
* TypeScript: strict mode, `<script setup lang="ts">`, no `any` in committed
  code, props/emits typed.
* No business logic in endpoints, no SQL outside repositories, no HTTP inside
  services.
* Errors: raise a `DomainError` subclass in services; `app/main.py` maps it to
  `{"detail": ..., "code": ...}`. The frontend maps `code` to Persian text.
* Never log passwords, tokens, cookies or request bodies.

## 6. Naming conventions

| Kind | Convention | Example |
| --- | --- | --- |
| Python module | snake_case | `auth_service.py` |
| Python class | PascalCase | `AuthService` |
| DB table | plural snake_case | `refresh_tokens` |
| DB column | snake_case | `password_hash` |
| API path | kebab/noun, plural | `/api/v1/admin/coaches` |
| Vue component | PascalCase file | `AppButton.vue` |
| Pinia store | `use<Name>Store` | `useAuthStore` |
| TS type | PascalCase | `AuthUser` |

Code, identifiers, comments and API payloads stay **English**. Only text shown
to the user is Persian.

## 7. Backend development rules

* Every endpoint declares `response_model` and a `summary`.
* Authorization is enforced with `get_current_user` / `require_roles`; never
  trust a role from the client or from the token alone — read it from the DB.
* Public registration always creates `student`. Coach accounts are created by
  the Club Owner; the first owner comes from `scripts/create_owner.py`.
* Services own transaction boundaries (`commit()` in the service, not the repo).
* Validate at the edge (schemas) *and* in services for business rules.
* New tables require a new Alembic revision; never edit an applied migration.

## 8. Frontend development rules

* All user-facing strings come from `src/locales/fa-IR/` — no hard-coded
  Persian text inside components.
* `<html lang="fa-IR" dir="rtl">`; use logical CSS properties
  (`margin-inline-*`, `padding-inline-*`, `inset-inline-*`). Never set
  `direction: rtl` on a component as a workaround for a layout bug.
* Persian digits for display; ASCII digits in payloads.
* Phone input is normalized before sending; validate on the client for UX and
  rely on the backend for correctness.
* Access tokens live in Pinia memory only (see ADR-0003). Refresh tokens are
  httpOnly cookies the JS never reads.
* Every route that needs a session declares `meta.requiresAuth`; role-restricted
  routes declare `meta.roles`.

## 9. TDD requirements

1. Write the failing test.
2. Run it and confirm it fails for the right reason.
3. Implement the minimum.
4. Run the test again — green.
5. Refactor with tests green.

Rules: never weaken an assertion to get green, never delete a failing test
without recording why, and never claim a test passed without pasting the actual
run. Coverage expectations: every service method, every endpoint's happy path
and each authorization denial, plus validation edge cases.

## 10. Documentation requirements

Before implementing any feature, create:

* `docs/features/<feature>/SPEC.md` — overview, business objectives, user
  stories, functional and non-functional requirements, roles and permissions,
  business rules, API requirements, database requirements, validation rules,
  error scenarios, security considerations, acceptance criteria, testing
  requirements.
* `docs/features/<feature>/PLAN.md` — implementation overview, technical
  approach, components, backend/frontend tasks, database changes, API steps,
  TDD test cases, dependencies, risks, Definition of Done.

Add the feature to `Task-List.md` and tick items as they land.

## 11. ADR requirements

Significant, hard-to-reverse decisions get an ADR in `docs/ADR/` with Title,
Status, Date, Context, Decision, Alternatives, Consequences. Sequential
numbering, never renumbered. Minor coding choices do not need an ADR.

## 12. Security rules

* Passwords: bcrypt, cost as provided by the library, 72-byte guard.
* Refresh tokens: 48-byte `secrets` values, stored only as SHA-256 hashes,
  rotated on every use, revocable, delivered in an httpOnly/SameSite cookie.
* Access tokens: 15 minutes, claims `sub`, `role`, `type`, `jti`, `exp`.
* Rate-limit authentication endpoints; return generic credential errors.
* CORS restricted to configured origins; secrets only via environment variables.
* Never commit `.env`; keep `.env.example` current without real values.

## 13. Iranian localization rules

Persian (fa-IR) is the only UI language for now. Jalali (Solar Hijri) dates for
display, `Asia/Tehran` for time, Gregorian UTC in the database. Persian/Arabic/
ASCII digits are accepted on input and normalized. Mobile numbers normalize to
E.164 `+989xxxxxxxxx`. Money is stored as integer **Rial**, displayed as Toman
by default (see ADR-0006). Notifications and payments are abstractions, not
provider-specific code.

## 14. Testing commands

```bash
# Backend
cd backend
python -m venv .venv && ./.venv/bin/pip install -e ".[dev]"
./.venv/bin/python -m pytest -q
./.venv/bin/python -m ruff check app tests

# Frontend
cd frontend
npm install
npm run typecheck
npm run test
npm run build
```

## 15. Git conventions

* Small, coherent commits with imperative subjects, e.g.
  `feat(auth): add rotating refresh tokens`.
* Conventional prefixes: `feat`, `fix`, `test`, `docs`, `refactor`, `chore`.
* Never force-push, never rewrite published history, never commit secrets.
* `.env`, `*.db`, `.venv`, `node_modules`, `dist` stay out of the repository.

## 16. Feature development workflow

1. Add the feature to `Task-List.md`.
2. Write `SPEC.md`.
3. Write `PLAN.md`.
4. Review requirements and plan.
5. Write failing tests.
6. Implement.
7. Run the tests; fix until green.
8. Update `Task-List.md`.
9. Write an ADR if a significant decision was made.
10. Commit.

## 17. Definition of Done

A feature is done when: SPEC and PLAN exist; backend and frontend are
implemented per plan; automated tests cover logic, endpoints, validation and
authorization and were **actually executed**; Persian/RTL/Jalali/phone/currency
requirements hold; documentation and `Task-List.md` are updated; no secrets are
committed; and the change is committed with a meaningful message.

## 18. Local Windows deployment (XAMPP)

The owner runs the application locally on Windows 11 through XAMPP Apache. This
is the production-like local entry point; `vite dev` is only a hot-reload tool.

* URL contract: `http://localhost/club-management/` (frontend) and
  `http://localhost/api/v1/...` (API). API paths never change and are never
  moved under `/club-management/`.
* Apache serves the built SPA from `C:/xampp/htdocs/club-management/`; it
  reverse-proxies only `/api` to `http://127.0.0.1:8000` with `mod_proxy`.
  Apache never executes Python; Uvicorn is a separate process.
* The production build uses Vite base `/club-management/` (override
  `VITE_BASE_PATH`); the dev server keeps `/`. Vue Router must always use
  `import.meta.env.BASE_URL`, never a hard-coded base.
* Same-origin is the rule: `VITE_API_BASE_URL` stays empty, so no CORS and no
  cookie `SameSite`/`Domain` workarounds are needed for the local deployment.
* Configuration lives in `deploy/apache/` (`httpd-club-management.conf` and the
  SPA `.htaccess`). Apache changes must be documented with rollback steps.
* Tooling: `scripts/build-and-deploy-xampp.ps1`, `scripts/start-backend.ps1`,
  `scripts/stop-backend.ps1`. Scripts install only from the lockfile, never
  delete the database, and fail loudly instead of deploying a broken build.
* Deployment workflow (Phase 11): `.bat` entry points for humans
  (`deploy-xampp.bat`, `publish-github.bat`, `deploy-all.bat`) over the
  PowerShell logic in `scripts/*.ps1`, with shared helpers in
  `scripts/lib/deployment-common.ps1`. All settings live in
  `scripts/deployment.config.ps1`; no secret is ever read from or written to
  it.
* Every deployment backs up the live build to `BackupRoot` **outside** the
  deployed folder, restores it automatically when copying fails, and supports
  `-Rollback`. Only `index.html`, `assets/` and `.htaccess` may be replaced;
  the backend, `.env` files and databases are never touched.
* `publish-github.ps1` is the only path to a commit: it validates, refuses
  sensitive or generated paths, stops when the remote has commits the local
  branch lacks, shows the diff, and requires confirmation. It never force-pushes
  and never commits on its own.
* `dist/` and `C:/xampp/htdocs/...` stay out of Git; `.env` and `*.db` are never
  committed. The local database remains SQLite (ADR-0002) even though XAMPP
  ships MariaDB; PostgreSQL remains the production target.
