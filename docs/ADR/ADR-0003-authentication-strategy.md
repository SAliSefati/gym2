# ADR-0003: Authentication and token storage strategy

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

Three roles must be authenticated securely in a browser SPA with a separate API.
Storing a long-lived token in `localStorage` exposes it to any XSS. The system
also needs server-side revocation (logout, "log out everywhere", disabling an
account) which stateless JWTs alone cannot provide.

## Decision

**Two-token scheme.**

1. **Access token** — JWT, HS256, 15 minutes, claims `sub` (user id), `role`,
   `type="access"`, `jti`, `iat`, `exp`. Returned in the login response body and
   kept **only in Pinia memory** (never `localStorage`, never `sessionStorage`,
   never a readable cookie).
2. **Refresh token** — 48-byte `secrets.token_urlsafe` value, **opaque**, stored
   server-side only as a **SHA-256 hash** in `refresh_tokens` (user, hash,
   expiry, revoked_at, user agent). Delivered as an `httpOnly`, `SameSite=Lax`
   cookie scoped to `path=/api/v1/auth`, `Secure` when served over HTTPS.
3. **Rotation** — every `/auth/refresh` revokes the presented token and issues a
   new one; a replayed old token fails. Logout revokes the token and clears the
   cookie.
4. **Remember me** extends the refresh window (30 days) but never the access TTL.
5. **Authorization** is decided from the database user record on every request,
   not from the token's role claim alone, so deactivation and role changes apply
   immediately.
6. **Passwords** — bcrypt with per-password salt and a 72-byte guard; login
   returns a generic `invalid_credentials` for both unknown accounts and wrong
   passwords, and hashes even when the account does not exist to reduce timing
   leakage.
7. **Account provisioning** — public registration creates `student` only; coaches
   are created by the Club Owner; the first owner comes from
   `backend/scripts/create_owner.py` (password from env or prompt, never argv).
8. **Rate limiting** — in-process sliding window on login/register (documented
   limitation: single instance; move to Redis when scaling out).

Consequences for the SPA: a page reload loses the access token, and the app
silently calls `/auth/refresh` once at start-up to obtain a new one. No token is
ever rendered into HTML.

## Alternatives considered

1. **Access token in `localStorage`.** Simple, but XSS-readable and not revocable.
2. **Access token in a JS-readable cookie.** Still XSS-readable; adds CSRF surface.
3. **Server-side sessions with a session id cookie.** Solid, but the brief
   mandates JWT; this remains the fallback if JWT requirements change.
4. **Refresh token in the body + `localStorage`.** Reintroduces the XSS problem
   for the longest-lived credential.
5. **Model-level revocation only (no rotation).** A stolen refresh token stays
   valid until expiry; rotation limits the window.

## Consequences

* Positive: XSS cannot read either token from storage; server-side revocation
  works; refresh rotation detects replay.
* Negative: refresh requests need `withCredentials` and correct CORS; the cookie
  path must match the auth prefix; a cross-site frontend would need `SameSite=None`
  plus HTTPS.
* CSRF: the refresh endpoint only issues tokens and is protected by `SameSite=Lax`;
  state-changing endpoints require the `Authorization` header, which a
  cross-site form cannot set.
