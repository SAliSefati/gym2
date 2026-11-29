"""Unit tests for the authentication service business rules."""

from __future__ import annotations

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError, UnauthorizedError
from app.core.security import verify_password
from app.models.enums import UserRole
from app.repositories.user_repository import UserRepository
from app.schemas.auth import LoginRequest, RegisterRequest
from app.services.auth_service import AuthService
from tests.helpers import DEFAULT_PASSWORD, create_user


def register_payload(**overrides: object) -> RegisterRequest:
    data = {
        "full_name": "سارا محمدی",
        "email": "sara@example.com",
        "phone": "09121234567",
        "password": DEFAULT_PASSWORD,
        "terms_accepted": True,
    }
    data.update(overrides)
    return RegisterRequest(**data)


async def test_register_creates_hashed_student_account(db_session: AsyncSession) -> None:
    user = await AuthService(db_session).register_student(register_payload())

    assert user.role == UserRole.STUDENT
    assert user.is_active is True
    assert user.terms_accepted_at is not None
    assert user.password_hash != DEFAULT_PASSWORD
    assert verify_password(DEFAULT_PASSWORD, user.password_hash) is True


async def test_register_normalizes_phone_and_email(db_session: AsyncSession) -> None:
    user = await AuthService(db_session).register_student(
        register_payload(email="Sara@Example.COM", phone="۰۹۱۲۱۲۳۴۵۶۷")
    )

    assert user.email == "sara@example.com"
    assert user.phone == "+989121234567"


async def test_duplicate_email_is_rejected(db_session: AsyncSession) -> None:
    service = AuthService(db_session)
    await service.register_student(register_payload())

    with pytest.raises(ConflictError) as exc_info:
        await service.register_student(register_payload(phone="09129999999"))
    assert exc_info.value.code == "email_taken"


async def test_duplicate_phone_is_rejected(db_session: AsyncSession) -> None:
    service = AuthService(db_session)
    await service.register_student(register_payload())

    with pytest.raises(ConflictError) as exc_info:
        await service.register_student(register_payload(email="other@example.com"))
    assert exc_info.value.code == "phone_taken"


async def test_login_with_email_and_phone(db_session: AsyncSession) -> None:
    service = AuthService(db_session)
    await service.register_student(register_payload())

    by_email = await service.authenticate(
        LoginRequest(identifier="sara@example.com", password=DEFAULT_PASSWORD)
    )
    by_phone = await service.authenticate(
        LoginRequest(identifier="09121234567", password=DEFAULT_PASSWORD)
    )

    assert by_email.id == by_phone.id
    assert by_email.last_login_at is not None


async def test_login_with_wrong_password_fails(db_session: AsyncSession) -> None:
    service = AuthService(db_session)
    await service.register_student(register_payload())

    with pytest.raises(UnauthorizedError) as exc_info:
        await service.authenticate(
            LoginRequest(identifier="sara@example.com", password="WrongPass1")
        )
    assert exc_info.value.code == "invalid_credentials"


async def test_login_with_unknown_account_fails(db_session: AsyncSession) -> None:
    with pytest.raises(UnauthorizedError):
        await AuthService(db_session).authenticate(
            LoginRequest(identifier="ghost@example.com", password=DEFAULT_PASSWORD)
        )


async def test_inactive_account_cannot_log_in(db_session: AsyncSession) -> None:
    await create_user(
        db_session, email="inactive@example.com", phone="09120000000", is_active=False
    )

    with pytest.raises(UnauthorizedError) as exc_info:
        await AuthService(db_session).authenticate(
            LoginRequest(identifier="inactive@example.com", password=DEFAULT_PASSWORD)
        )
    assert exc_info.value.code == "account_disabled"


async def test_issue_tokens_persists_only_the_hash(db_session: AsyncSession) -> None:
    user = await create_user(db_session)
    tokens = await AuthService(db_session).issue_tokens(user)

    stored = await AuthService(db_session).refresh_tokens.get_by_hash(
        __import__("app.core.security", fromlist=["hash_refresh_token"]).hash_refresh_token(
            tokens.refresh_token
        )
    )
    assert stored is not None
    assert stored.token_hash != tokens.refresh_token


async def test_refresh_rotates_and_invalidates_the_old_token(db_session: AsyncSession) -> None:
    user = await create_user(db_session)
    service = AuthService(db_session)
    issued = await service.issue_tokens(user)

    rotated = await service.refresh(issued.refresh_token)
    assert rotated.refresh_token != issued.refresh_token
    assert rotated.access_token

    with pytest.raises(UnauthorizedError) as exc_info:
        await service.refresh(issued.refresh_token)
    assert exc_info.value.code == "invalid_refresh_token"


async def test_refresh_with_unknown_token_fails(db_session: AsyncSession) -> None:
    with pytest.raises(UnauthorizedError):
        await AuthService(db_session).refresh("not-a-real-token")


async def test_logout_revokes_the_token(db_session: AsyncSession) -> None:
    user = await create_user(db_session)
    service = AuthService(db_session)
    issued = await service.issue_tokens(user)

    await service.logout(issued.refresh_token)

    with pytest.raises(UnauthorizedError):
        await service.refresh(issued.refresh_token)


async def test_remember_me_extends_refresh_expiry(db_session: AsyncSession) -> None:
    user = await create_user(db_session)
    service = AuthService(db_session)

    short = await service.issue_tokens(user)
    long = await service.issue_tokens(user, remember_me=True)

    assert long.refresh_expires_at > short.refresh_expires_at


async def test_registered_user_is_retrievable_by_repository(db_session: AsyncSession) -> None:
    user = await AuthService(db_session).register_student(register_payload())
    found = await UserRepository(db_session).get_by_id(user.id)
    assert found is not None and found.email == "sara@example.com"
