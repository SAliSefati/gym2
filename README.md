# Club Management System

سامانه مدیریت باشگاه ورزشی — a web platform for Iranian sports clubs that
connects **Club Owners** (مدیر باشگاه), **Coaches** (مربی) and **Students**
(ورزشکار) around scheduling, booking, training and membership.

The interface is Persian, RTL, uses the Jalali (Solar Hijri) calendar, the
`Asia/Tehran` timezone and Iranian mobile number formats.

> **Current milestone:** project foundation + authentication (registration,
> login, refresh, logout, profile, RBAC). Booking, training, membership,
> payments and reporting are planned and documented but intentionally not
> implemented yet.

## Stack

| Layer | Technology |
| --- | --- |
| Frontend | Vue 3 + TypeScript, Vue Router, Pinia, Axios, Vite |
| Backend | Python 3.11+, FastAPI, Pydantic v2, SQLAlchemy 2 (async), Alembic |
| Database | PostgreSQL (production), SQLite (development and tests) |
| Tests | pytest, pytest-asyncio, HTTPX, Vitest, Vue Test Utils, Playwright |

## Repository layout

```
backend/          FastAPI service (layered: api → services → repositories → models)
frontend/         Vue 3 SPA
deploy/apache/    Apache (XAMPP) site + reverse-proxy configuration
docs/deployment/  Deployment workflow and troubleshooting guides (Persian)
scripts/          Windows entry points (deploy, publish, start/stop backend)
docs/ADR/         Architecture decision records
docs/features/    Per-feature SPEC.md and PLAN.md
AGENTS.md         Engineering rules for contributors and AI agents
Task-List.md      Progress tracker
```

## Quick start

### Backend

```bash
cd backend
python3 -m venv .venv
./.venv/bin/pip install -e ".[dev]"
cp .env.example .env            # then set a real SECRET_KEY
./.venv/bin/alembic upgrade head
./.venv/bin/uvicorn app.main:app --reload --port 8000
```

API docs: <http://127.0.0.1:8000/docs> · health: `/health`

Create the first Club Owner (public registration creates students only):

```bash
cd backend
./.venv/bin/python scripts/create_owner.py \
  --email owner@example.com --phone 09121234567 --name "مدیر باشگاه"
# OWNER_PASSWORD=... or an interactive prompt supplies the password
```

### Frontend

```bash
cd frontend
npm install
npm run dev        # http://localhost:3000, proxies /api to the backend
```

### Local Windows entry point (XAMPP + Apache)

The production-like local URL is <http://localhost/club-management/>: Apache
serves the built SPA from `C:/xampp/htdocs/club-management/` and reverse-proxies
`/api` to Uvicorn on `127.0.0.1:8000` (same origin, no CORS). See the Persian
guide [docs/XAMPP-LOCALHOST-SETUP.md](docs/XAMPP-LOCALHOST-SETUP.md) and
[ADR-0007](docs/ADR/ADR-0007-xampp-local-deployment.md).

```powershell
.\scripts\deploy-xampp.bat          # build + deploy to XAMPP (with backup)
.\scripts\deploy-xampp.bat -Rollback  # restore the previous build
.\scripts\publish-github.bat       # validate, review, confirm, commit, push
.\scripts\deploy-all.bat           # the whole workflow, step by step
.\scripts\start-backend.ps1        # run the FastAPI backend on 127.0.0.1:8000
```

Every path, command and branch is configured in
`scripts/deployment.config.ps1`. The full walkthrough (in Persian) is
[docs/deployment/README.md](docs/deployment/README.md), with
[troubleshooting](docs/deployment/TROUBLESHOOTING.md). Nothing is committed or
pushed without explicit confirmation, and a failed build never replaces the
live site.

### Tests

```bash
cd backend  && ./.venv/bin/python -m pytest -q
cd frontend && npm run test && npm run typecheck && npm run build
```

## Security notes

* Passwords are hashed with bcrypt; plaintext is never stored or logged.
* Access tokens (15 min JWT) live in memory only; refresh tokens are opaque,
  rotated on every use and delivered as `httpOnly` cookies scoped to
  `/api/v1/auth` — see [ADR-0003](docs/ADR/ADR-0003-authentication-strategy.md).
* Authorization is enforced on the backend from the database record; the
  frontend guard is a UX convenience, not a security boundary.
* Auth endpoints are rate limited (single-instance limiter).

## Documentation

* [AGENTS.md](AGENTS.md) — architecture, conventions, TDD and workflow rules
* [Task-List.md](Task-List.md) — what is done and what is next
* [docs/ADR](docs/ADR) — architecture decision records 0001–0006
* [docs/features/authentication](docs/features/authentication) — auth SPEC/PLAN
* [docs/XAMPP-LOCALHOST-SETUP.md](docs/XAMPP-LOCALHOST-SETUP.md) — راه‌اندازی محلی با XAMPP
* [docs/deployment/README.md](docs/deployment/README.md) — گردش‌کار استقرار و انتشار
