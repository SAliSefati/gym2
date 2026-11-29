"""Shared FastAPI dependencies: database session, current user, RBAC."""

from __future__ import annotations

from collections.abc import Callable

from fastapi import Depends, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ForbiddenError, UnauthorizedError
from app.core.security import TokenError, decode_access_token
from app.db.session import get_db
from app.models.enums import UserRole
from app.models.user import User
from app.repositories.user_repository import UserRepository

ACCESS_TOKEN_COOKIE = "cms_access"  # noqa: S105 - cookie name, not a secret


def _extract_bearer_token(request: Request) -> str | None:
    header = request.headers.get("Authorization")
    if header:
        scheme, _, credentials = header.partition(" ")
        if scheme.lower() == "bearer" and credentials:
            return credentials.strip()
    return None


async def get_current_user(
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> User:
    """Resolve the authenticated user from the access token.

    The role is read from the database rather than trusted from the token, so a
    deactivated account or a role change takes effect immediately.
    """
    token = _extract_bearer_token(request)
    if not token:
        raise UnauthorizedError("Authentication required", code="not_authenticated")

    try:
        payload = decode_access_token(token)
    except TokenError as exc:
        raise UnauthorizedError(str(exc), code="invalid_token") from exc

    subject = payload.get("sub")
    if not subject:
        raise UnauthorizedError("Access token is invalid", code="invalid_token")

    user = await UserRepository(db).get_by_id(str(subject))
    if user is None:
        raise UnauthorizedError("Account not found", code="invalid_token")
    if not user.is_active:
        raise UnauthorizedError("Account is disabled", code="account_disabled")

    request.state.current_user = user
    return user


def require_roles(*roles: UserRole) -> Callable[..., object]:
    """Dependency factory enforcing that the caller holds one of ``roles``."""
    allowed = set(roles)

    async def dependency(user: User = Depends(get_current_user)) -> User:
        if user.role not in allowed:
            raise ForbiddenError(
                "You do not have permission to perform this action",
                code="insufficient_permissions",
            )
        return user

    return dependency


CurrentUser = Depends(get_current_user)
OwnerOnly = require_roles(UserRole.CLUB_OWNER)
