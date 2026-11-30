# ADR-0007 — Serve the local application through XAMPP Apache

- **Status:** Accepted
- **Date:** 2026-11-30
- **Deciders:** project owner
- **Related:** ADR-0001 (four-layer backend), ADR-0003 (token storage), ADR-0004
  (frontend architecture)

## Context

The project is developed through Freebuff and GitHub, but the product must be
usable on the owner's Windows 11 machine through XAMPP at a single, stable local
address: `http://localhost/club-management/`. Until now the only way to see the
UI locally was the Vite dev server on another port with a proxy, which is a
development tool, not a production-like entry point.

Constraints that shaped the decision:

- The existing architecture must not be replaced: FastAPI (Uvicorn) stays the
  API, Vue 3 + Vite stays the SPA, SQLite stays the local database and
  PostgreSQL stays the production database.
- XAMPP ships Apache and MariaDB; only Apache is used. The database is **not**
  migrated to MariaDB — ADR-0002 still governs it.
- The refresh token is an `httpOnly` cookie scoped to `/api/v1/auth` (ADR-0003).
  Splitting the UI and the API across different origins or ports would force
  CORS and cookie configuration that is easy to get wrong.
- Apache and Python are separate processes; Apache cannot execute FastAPI.

## Decision

1. **Apache serves the static SPA.** The Vite production build is deployed to
   `C:/xampp/htdocs/club-management/` and served at
   `http://localhost/club-management/`. `deploy/apache/httpd-club-management.conf`
   provides the `Alias`/`<Directory>` block; the `deploy/apache/.htaccess`
   shipped next to `index.html` provides the Vue Router history fallback.
2. **`/api` is reverse-proxied, not mounted under the base path.** `mod_proxy`
   and `mod_proxy_http` forward `http://localhost/api/...` to
   `http://127.0.0.1:8000/api/...`, preserving every existing API route. The API
   therefore stays available at its documented paths and the browser sees a
   single origin, so no CORS and no cookie `SameSite`/`Domain` changes are
   needed.
3. **The frontend base path is a build-time value.** `vite.config.ts` uses
   `/club-management/` for `command === 'build'` (override: `VITE_BASE_PATH`) and
   `/` for the dev server; the router uses `import.meta.env.BASE_URL`.
   `VITE_API_BASE_URL` stays empty so requests are same-origin.
4. **The backend is bound to loopback.** Uvicorn listens on `127.0.0.1:8000`
   only, started by `scripts/start-backend.ps1`. Apache's proxy and directory
   blocks use `Require local`, so neither the API nor the site is reachable from
   the network.
5. **Deployment is scripted.** `scripts/build-and-deploy-xampp.ps1` installs from
   the lockfile only when needed, builds, validates the output, and copies the
   bundle plus `.htaccess` into htdocs, deleting only its own artefacts.

## Alternatives considered

| Alternative | Why it was rejected |
| --- | --- |
| Keep using only the Vite dev server (`:3000`) | Not a production-like entry point, needs a second port, no history fallback served by a real web server, and does not match the requested `http://localhost/club-management/`. |
| Serve the SPA from FastAPI (`StaticFiles` + history fallback) | Would make Apache unnecessary and couple static hosting to Python; the requirement is XAMPP as the local web entry point. |
| Software as a `httpd` virtual host on its own port (e.g. `:8080`) | More configuration for the same result; `localhost/club-management/` was explicitly requested. |
| nginx for Windows | Adds a third stack the owner does not have; XAMPP/Apache is already installed and requested. |
| Move the API under `/club-management/api` | Breaks every documented API path and the cookie path contract in ADR-0003 for no benefit. |
| Switch to MariaDB because XAMPP includes it | Contradicts ADR-0002, risks the existing data and breaks PostgreSQL production parity. |

## Consequences

Positive:

- One URL for the owner: `http://localhost/club-management/`, with working deep
  links and refreshes, and `/api` behaving exactly as in production behind a
  reverse proxy.
- Same-origin cookies remove a whole class of CORS and `SameSite` bugs.
- The backend port stays private; nothing new is exposed.
- `dist/` remains a plain static bundle, so switching hosts later only means
  re-pointing a web server.

Negative / accepted costs:

- **Two processes to start**: Apache (XAMPP Control Panel) and Uvicorn
  (`scripts/start-backend.ps1`). If the backend is down, the SPA still loads but
  `/api` returns 503.
- The base path `/club-management/` is now baked into the production build,
  `.htaccess` and the Apache `Alias`; renaming the folder means changing all
  three.
- Windows-only tooling (`PowerShell` scripts, `C:\xampp` paths). Linux CI cannot
  exercise them; the Apache rules must be reviewed when they change.
- The local setup depends on Apache modules (`mod_rewrite`, `mod_proxy`,
  `mod_proxy_http`) that must be enabled manually once and documented.
- Builds are no longer served by `vite preview` at the root, so a stale `dist/`
  can look "broken" until the deploy script runs again.
