"""Data access for user accounts."""

from __future__ import annotations

from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import UserRole
from app.models.user import User


class UserRepository:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    async def get_by_id(self, user_id: str) -> User | None:
        return await self.session.get(User, user_id)

    async def get_by_email(self, email: str) -> User | None:
        result = await self.session.execute(
            select(User).where(func.lower(User.email) == email.strip().lower())
        )
        return result.scalar_one_or_none()

    async def get_by_phone(self, phone: str) -> User | None:
        result = await self.session.execute(select(User).where(User.phone == phone))
        return result.scalar_one_or_none()

    async def find_by_identifier(self, identifier: str) -> User | None:
        """Resolve a login identifier that may be an email address or a phone."""
        if "@" in identifier:
            return await self.get_by_email(identifier)
        return await self.get_by_phone(identifier)

    async def create(self, user: User) -> User:
        self.session.add(user)
        await self.session.flush()
        return user

    async def list_users(
        self,
        *,
        role: UserRole | None = None,
        search: str | None = None,
        limit: int = 50,
        offset: int = 0,
    ) -> tuple[list[User], int]:
        conditions = []
        if role is not None:
            conditions.append(User.role == role)
        if search:
            pattern = f"%{search.strip().lower()}%"
            conditions.append(
                or_(
                    func.lower(User.full_name).like(pattern),
                    func.lower(User.email).like(pattern),
                    User.phone.like(pattern),
                )
            )

        base = select(User)
        count_query = select(func.count()).select_from(User)
        for condition in conditions:
            base = base.where(condition)
            count_query = count_query.where(condition)

        result = await self.session.execute(
            base.order_by(User.created_at.desc()).limit(limit).offset(offset)
        )
        total = await self.session.scalar(count_query)
        return list(result.scalars().all()), int(total or 0)
