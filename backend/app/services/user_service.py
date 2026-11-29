"""User management business logic (owner-initiated account creation, profiles)."""

from __future__ import annotations

from datetime import UTC, datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError, NotFoundError
from app.core.security import hash_password
from app.models.enums import UserRole
from app.models.user import User
from app.repositories.user_repository import UserRepository
from app.schemas.user import CoachCreate, ProfileUpdate


class UserService:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session
        self.users = UserRepository(session)

    async def create_coach(self, payload: CoachCreate) -> User:
        """Create a coach account. Only Club Owners may reach this method."""
        if await self.users.get_by_email(payload.email) is not None:
            raise ConflictError("Email is already registered", code="email_taken")
        if await self.users.get_by_phone(payload.phone) is not None:
            raise ConflictError("Phone number is already registered", code="phone_taken")

        user = User(
            full_name=payload.full_name,
            email=payload.email,
            phone=payload.phone,
            password_hash=hash_password(payload.password),
            role=UserRole.COACH,
            is_active=True,
        )
        await self.users.create(user)
        await self.session.commit()
        await self.session.refresh(user)
        return user

    async def update_profile(self, user: User, payload: ProfileUpdate) -> User:
        """Apply a partial profile update, keeping email/phone unique."""
        if payload.email and payload.email.lower() != user.email.lower():
            existing = await self.users.get_by_email(payload.email)
            if existing is not None and existing.id != user.id:
                raise ConflictError("Email is already registered", code="email_taken")
            user.email = payload.email.lower()

        if payload.phone and payload.phone != user.phone:
            existing = await self.users.get_by_phone(payload.phone)
            if existing is not None and existing.id != user.id:
                raise ConflictError("Phone number is already registered", code="phone_taken")
            user.phone = payload.phone

        if payload.full_name:
            user.full_name = payload.full_name

        user.updated_at = datetime.now(UTC)
        await self.session.commit()
        await self.session.refresh(user)
        return user

    async def list_users(
        self,
        *,
        role: UserRole | None = None,
        search: str | None = None,
        limit: int = 50,
        offset: int = 0,
    ) -> tuple[list[User], int]:
        return await self.users.list_users(
            role=role, search=search, limit=limit, offset=offset
        )

    async def set_active(self, user_id: str, *, is_active: bool) -> User:
        user = await self.users.get_by_id(user_id)
        if user is None:
            raise NotFoundError("User not found", code="user_not_found")
        user.is_active = is_active
        await self.session.commit()
        await self.session.refresh(user)
        return user
