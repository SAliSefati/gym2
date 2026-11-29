# ADR-0001: Project architecture

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

The repository started as an empty template (`README.md` only). The product is a
multi-role club management platform that must grow module by module (booking,
training, membership, payments, reporting) without rewriting its foundations.
The team includes AI agents, so boundaries must be explicit and enforceable.

## Decision

Adopt a **modular layered monorepo**:

* `backend/` — FastAPI with strict layers `api -> services -> repositories -> models`,
  Pydantic schemas at the edge, `core/` for cross-cutting concerns.
* `frontend/` — Vue 3 + TypeScript SPA with feature-scoped views, Pinia stores,
  a single HTTP service layer and a central Persian locale module.
* Modules are vertical slices inside those layers (`auth`, `users`, later
  `booking`, `training`, `membership`, `payments`), each with its own SPEC/PLAN.

Dependency direction is one-way; a repository never imports a service, a service
never imports FastAPI, and endpoints contain no business rules.

## Alternatives considered

1. **Single-file / "fat router" FastAPI app.** Fastest to start, but business
   rules leak into handlers and cannot be unit-tested without HTTP.
2. **Domain-driven design with aggregates and use-case buses.** Correct for large
   teams but heavy ceremony for a small codebase in its first milestone.
3. **Separate repositories per module (microservices).** Premature: one deployment,
   one database and a small team.

## Consequences

* Positive: testable services, swappable data access, clear ownership, easy to add
  modules without touching unrelated code.
* Negative: more files per feature; contributors must respect the layer rules.
* Mitigation: `AGENTS.md` documents the rules and the review checklist.
