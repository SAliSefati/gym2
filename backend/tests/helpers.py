"""Helpers shared by unit and integration tests."""

from __future__ import annotations

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.security import hash_password
from app.models.enums import UserRole
from app.models.user import User
from app.utils.phone import normalize_phone

DEFAULT_PASSWORD = "Passw0rd!123"


async def create_user(
    session: AsyncSession,
    *,
    email: str = "user@example.com",
    phone: str = "09121234567",
    full_name: str = "Test User",
    role: UserRole = UserRole.STUDENT,
    password: str = DEFAULT_PASSWORD,
    is_active: bool = True,
) -> User:
    user = User(
        email=email,
        phone=normalize_phone(phone),
        full_name=full_name,
        password_hash=hash_password(password),
        role=role,
        is_active=is_active,
    )
    session.add(user)
    await session.commit()
    await session.refresh(user)
    return user


async def login(
    client: AsyncClient,
    identifier: str,
    password: str = DEFAULT_PASSWORD,
) -> dict[str, str]:
    """Log in and return an Authorization header dict."""
    response = await client.post(
        "/api/v1/auth/login",
        json={"identifier": identifier, "password": password},
    )
    assert response.status_code == 200, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}
