"""A minimal in-process sliding-window rate limiter.

Scope and limitation: state lives in this process only. It protects a single
API instance against brute-force attempts on the auth endpoints, which is
sufficient for the first milestone. A multi-instance deployment must move the
counters to a shared store (Redis); that change will be recorded in an ADR when
horizontal scaling becomes a requirement.
"""

from __future__ import annotations

import asyncio
import time
from collections import deque
from collections.abc import Callable

from fastapi import Request

from app.core.config import settings
from app.core.exceptions import RateLimitError


class SlidingWindowRateLimiter:
    """Allow at most ``max_attempts`` hits per ``window_seconds`` for each key."""

    def __init__(
        self,
        max_attempts: int,
        window_seconds: int,
        *,
        clock: Callable[[], float] = time.monotonic,
    ) -> None:
        self.max_attempts = max_attempts
        self.window_seconds = window_seconds
        self._clock = clock
        self._hits: dict[str, deque[float]] = {}
        self._lock = asyncio.Lock()

    async def hit(self, key: str) -> None:
        """Record one attempt, raising :class:`RateLimitError` when exceeded."""
        if self.max_attempts <= 0:
            return
        now = self._clock()
        async with self._lock:
            hits = self._hits.setdefault(key, deque())
            cutoff = now - self.window_seconds
            while hits and hits[0] <= cutoff:
                hits.popleft()
            if len(hits) >= self.max_attempts:
                retry_after = int(hits[0] + self.window_seconds - now) + 1
                raise RateLimitError(
                    f"Too many attempts. Retry in {max(retry_after, 1)} seconds.",
                    code="rate_limited",
                )
            hits.append(now)

    async def reset(self, key: str) -> None:
        """Clear the counters for a key (used after a successful login)."""
        async with self._lock:
            self._hits.pop(key, None)


_limiters: dict[str, SlidingWindowRateLimiter] = {}


def _client_key(request: Request) -> str:
    client = request.client
    return client.host if client else "unknown"


def rate_limit(name: str, *, reset_on_success: bool = False) -> Callable[[Request], object]:
    """Build a FastAPI dependency enforcing a named rate limit per client address."""

    def _get_limiter() -> SlidingWindowRateLimiter:
        limiter = _limiters.get(name)
        if limiter is None:
            limiter = SlidingWindowRateLimiter(
                settings.AUTH_RATE_LIMIT_ATTEMPTS,
                settings.AUTH_RATE_LIMIT_WINDOW_SECONDS,
            )
            _limiters[name] = limiter
        return limiter

    async def dependency(request: Request) -> None:
        limiter = _get_limiter()
        key = _client_key(request)
        if reset_on_success:
            # The endpoint calls ``request.state.rate_limit_key`` after success.
            request.state.rate_limit_limiter = limiter
            request.state.rate_limit_key = key
        await limiter.hit(key)

    return dependency
