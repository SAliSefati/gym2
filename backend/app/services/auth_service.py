"""Authentication business logic.

The service is framework-agnostic: it knows nothing about HTTP, cookies or JSON.
Endpoints translate its results into transport concerns.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.exceptions import ConflictError, UnauthorizedError
from app.core.security import (
    create_access_token,
    generate_refresh_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.models.enums import UserRole
from app.models.refresh_token import RefreshToken
from app.models.user import User
from app.repositories.refresh_token_repository import RefreshTokenRepository
from app.repositories.user_repository import UserRepository
from app.schemas.auth import LoginRequest, RegisterRequest


@dataclass(frozen=True)
class IssuedTokens:
    """Result of a successful authentication or refresh."""

    access_token: str
    expires_in: int
    refresh_token: str
    refresh_expires_at: datetime
    user: User


class AuthService:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session
        self.users = UserRepository(session)
        self.refresh_tokens = RefreshTokenRepository(session)

    # -- Registration -------------------------------------------------------
    async def register_student(self, payload: RegisterRequest) -> User:
        """Create a student account. Public registration never yields other roles."""
        await self._ensure_unique(payload.email, payload.phone)

        user = User(
            full_name=payload.full_name,
            email=payload.email,
            phone=payload.phone,
            password_hash=hash_password(payload.password),
            role=UserRole.STUDENT,
            is_active=True,
            terms_accepted_at=datetime.now(UTC),
        )
        await self.users.create(user)
        await self.session.commit()
        await self.session.refresh(user)
        return user

    # -- Login --------------------------------------------------------------
    async def authenticate(self, payload: LoginRequest) -> User:
        """Verify credentials. The error message never reveals which part failed."""
        identifier = self._normalize_identifier(payload.identifier)
        user = await self.users.find_by_identifier(identifier)

        if user is None:
            # Hash anyway so a missing account and a wrong password take similar time.
            hash_password(payload.password)
            raise UnauthorizedError("Invalid credentials", code="invalid_credentials")

        if not verify_password(payload.password, user.password_hash):
            raise UnauthorizedError("Invalid credentials", code="invalid_credentials")

        if not user.is_active:
            raise UnauthorizedError("Account is disabled", code="account_disabled")

        user.last_login_at = datetime.now(UTC)
        await self.session.commit()
        await self.session.refresh(user)
        return user

    @staticmethod
    def _normalize_identifier(identifier: str) -> str:
        from app.utils.phone import InvalidPhoneNumber, normalize_phone

        if "@" in identifier:
            return identifier.strip().lower()
        try:
            return normalize_phone(identifier)
        except InvalidPhoneNumber:
            # Unknown format: fall through to an impossible match instead of leaking.
            return identifier.strip()

    # -- Tokens -------------------------------------------------------------
    async def issue_tokens(
        self,
        user: User,
        *,
        remember_me: bool = False,
        user_agent: str | None = None,
    ) -> IssuedTokens:
        """Create an access token plus a persisted (hashed) refresh token."""
        access_token, _ = create_access_token(subject=user.id, role=user.role.value)

        refresh_days = settings.REFRESH_TOKEN_EXPIRE_DAYS
        if remember_me:
            # Remember-me extends the refresh window, never the access token TTL.
            refresh_days = max(refresh_days, 30)

        raw_refresh = generate_refresh_token()
        expires_at = datetime.now(UTC) + timedelta(days=refresh_days)
        await self.refresh_tokens.create(
            RefreshToken(
                user_id=user.id,
                token_hash=hash_refresh_token(raw_refresh),
                expires_at=expires_at,
                user_agent=(user_agent or "")[:255] or None,
            )
        )
        await self.session.commit()

        return IssuedTokens(
            access_token=access_token,
            expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
            refresh_token=raw_refresh,
            refresh_expires_at=expires_at,
            user=user,
        )

    async def refresh(self, raw_refresh_token: str | None) -> IssuedTokens:
        """Rotate a refresh token: the presented token is revoked on success."""
        if not raw_refresh_token:
            raise UnauthorizedError("Refresh token is missing", code="missing_refresh_token")

        stored = await self.refresh_tokens.get_by_hash(hash_refresh_token(raw_refresh_token))
        if stored is None:
            raise UnauthorizedError("Refresh token is invalid", code="invalid_refresh_token")

        now = datetime.now(UTC)
        expires_at = stored.expires_at
        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=UTC)

        if stored.revoked_at is not None or expires_at <= now:
            raise UnauthorizedError("Refresh token is invalid", code="invalid_refresh_token")

        user = await self.users.get_by_id(stored.user_id)
        if user is None or not user.is_active:
            raise UnauthorizedError("Account is unavailable", code="account_disabled")

        await self.refresh_tokens.revoke(stored)
        await self.session.commit()
        return await self.issue_tokens(user, user_agent=stored.user_agent)

    async def logout(self, raw_refresh_token: str | None) -> None:
        """Revoke the presented refresh token. Idempotent by design."""
        if not raw_refresh_token:
            return
        stored = await self.refresh_tokens.get_by_hash(hash_refresh_token(raw_refresh_token))
        if stored is not None and stored.revoked_at is None:
            await self.refresh_tokens.revoke(stored)
            await self.session.commit()

    async def revoke_all_sessions(self, user_id: str) -> None:
        await self.refresh_tokens.revoke_all_for_user(user_id)
        await self.session.commit()

    # -- Helpers ------------------------------------------------------------
    async def _ensure_unique(self, email: str, phone: str) -> None:
        if await self.users.get_by_email(email) is not None:
            raise ConflictError("Email is already registered", code="email_taken")
        if await self.users.get_by_phone(phone) is not None:
            raise ConflictError("Phone number is already registered", code="phone_taken")
