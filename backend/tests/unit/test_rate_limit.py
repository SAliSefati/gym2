"""Unit tests for the sliding-window rate limiter."""

from __future__ import annotations

import pytest

from app.core.exceptions import RateLimitError
from app.core.rate_limit import SlidingWindowRateLimiter


class FakeClock:
    def __init__(self) -> None:
        self.now = 1000.0

    def __call__(self) -> float:
        return self.now

    def advance(self, seconds: float) -> None:
        self.now += seconds


async def test_allows_up_to_the_limit() -> None:
    limiter = SlidingWindowRateLimiter(2, 60, clock=FakeClock())
    await limiter.hit("client")
    await limiter.hit("client")


async def test_blocks_beyond_the_limit() -> None:
    limiter = SlidingWindowRateLimiter(2, 60, clock=FakeClock())
    await limiter.hit("client")
    await limiter.hit("client")

    with pytest.raises(RateLimitError):
        await limiter.hit("client")


async def test_window_slides() -> None:
    clock = FakeClock()
    limiter = SlidingWindowRateLimiter(2, 60, clock=clock)
    await limiter.hit("client")
    await limiter.hit("client")
    clock.advance(61)

    await limiter.hit("client")
    await limiter.hit("client")


async def test_keys_are_independent() -> None:
    clock = FakeClock()
    limiter = SlidingWindowRateLimiter(1, 60, clock=clock)
    await limiter.hit("a")
    with pytest.raises(RateLimitError):
        await limiter.hit("a")

    await limiter.hit("b")


async def test_reset_clears_the_counter() -> None:
    limiter = SlidingWindowRateLimiter(1, 60, clock=FakeClock())
    await limiter.hit("client")
    await limiter.reset("client")
    await limiter.hit("client")
