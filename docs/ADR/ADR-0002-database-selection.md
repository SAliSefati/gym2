# ADR-0002: Database selection and access strategy

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

The project brief specifies PostgreSQL. The current environment has no
PostgreSQL server available, and developers/tests need a zero-setup database.
The data model is relational (users, roles, sessions, later bookings and
payments with strong consistency requirements).

## Decision

* **Production:** PostgreSQL accessed through `asyncpg` and SQLAlchemy 2.x async
  sessions (`postgresql+asyncpg://...`).
* **Development and tests:** SQLite through `aiosqlite`
  (`sqlite+aiosqlite:///...`), configured purely by `DATABASE_URL`.
* Schema evolution through **Alembic** only; no `create_all` outside test fixtures.
* Portable column types: enums are stored as `VARCHAR` with a Python enum
  (`native_enum=False`), so no PostgreSQL-only type is needed in migrations.
* Foreign keys use `ON DELETE CASCADE` where ownership implies deletion, and
  SQLite's `PRAGMA foreign_keys=ON` is enabled per connection so behaviour
  matches production.

## Alternatives considered

1. **PostgreSQL only.** Blocks local development and CI in this environment.
2. **SQLite only.** No concurrency control for booking, weaker types, no
   production story.
3. **NoSQL document store.** The domain is relational and needs transactions for
   booking capacity; rejected.

## Consequences

* Positive: identical code paths, instant local setup, real PostgreSQL in
  production, migrations verified against SQLite in CI.
* Negative: two dialects must be kept compatible; features such as `SELECT ... FOR
  UPDATE` used in booking are no-ops on SQLite, so concurrency must be verified
  against PostgreSQL before release.
* Follow-up: add a PostgreSQL service to CI when the booking module lands.
