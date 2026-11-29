"""Domain-level exceptions.

Services raise these and the API layer translates them into HTTP responses, so
business logic stays independent of the web framework.
"""

from __future__ import annotations


class DomainError(Exception):
    """Base class for expected, user-facing business errors."""

    status_code: int = 400
    code: str = "bad_request"

    def __init__(self, message: str, *, code: str | None = None) -> None:
        super().__init__(message)
        self.message = message
        if code:
            self.code = code


class ValidationError(DomainError):
    status_code = 422
    code = "validation_error"


class ConflictError(DomainError):
    status_code = 409
    code = "conflict"


class UnauthorizedError(DomainError):
    status_code = 401
    code = "unauthorized"


class ForbiddenError(DomainError):
    status_code = 403
    code = "forbidden"


class NotFoundError(DomainError):
    status_code = 404
    code = "not_found"


class RateLimitError(DomainError):
    status_code = 429
    code = "rate_limited"
