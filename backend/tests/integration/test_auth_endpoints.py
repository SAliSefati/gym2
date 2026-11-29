"""End-to-end tests of the authentication endpoints through HTTP."""

from __future__ import annotations

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.enums import UserRole
from app.models.user import User
from tests.helpers import DEFAULT_PASSWORD, create_user, login

REGISTER_PAYLOAD = {
    "full_name": "علی رضایی",
    "email": "ali@example.com",
    "phone": "09121234567",
    "password": DEFAULT_PASSWORD,
    "terms_accepted": True,
}


async def test_health_endpoint(client: AsyncClient) -> None:
    response = await client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


async def test_register_creates_student_and_hides_password(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    response = await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)

    assert response.status_code == 201, response.text
    body = response.json()
    assert body["role"] == UserRole.STUDENT.value
    assert body["phone"] == "+989121234567"
    assert "password" not in body
    assert "password_hash" not in body

    stored = await db_session.get(User, body["id"])
    assert stored is not None


async def test_registration_cannot_escalate_role(client: AsyncClient) -> None:
    """A role supplied in the payload must be ignored: public sign-ups are students."""
    payload = {**REGISTER_PAYLOAD, "role": "club_owner"}
    response = await client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 201, response.text
    assert response.json()["role"] == UserRole.STUDENT.value


async def test_register_requires_terms_acceptance(client: AsyncClient) -> None:
    payload = {**REGISTER_PAYLOAD, "terms_accepted": False}
    response = await client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 422
    assert response.json()["code"] == "validation_error"


async def test_register_rejects_weak_password(client: AsyncClient) -> None:
    payload = {**REGISTER_PAYLOAD, "password": "short"}
    response = await client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 422


async def test_register_rejects_invalid_phone(client: AsyncClient) -> None:
    payload = {**REGISTER_PAYLOAD, "phone": "12345"}
    response = await client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 422


async def test_register_accepts_persian_digit_phone(client: AsyncClient) -> None:
    payload = {**REGISTER_PAYLOAD, "phone": "۰۹۱۲۱۲۳۴۵۶۷"}
    response = await client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 201, response.text
    assert response.json()["phone"] == "+989121234567"


async def test_register_duplicate_email_conflicts(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    response = await client.post(
        "/api/v1/auth/register", json={**REGISTER_PAYLOAD, "phone": "09129999999"}
    )

    assert response.status_code == 409
    assert response.json()["code"] == "email_taken"


async def test_login_returns_access_token_and_sets_secure_cookie(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(db_session, email="coach@example.com", phone="09121111111")

    response = await client.post(
        "/api/v1/auth/login",
        json={"identifier": "coach@example.com", "password": DEFAULT_PASSWORD},
    )

    assert response.status_code == 200, response.text
    body = response.json()
    assert body["token_type"] == "bearer"
    assert body["access_token"]
    assert body["expires_in"] == settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60
    assert body["user"]["email"] == "coach@example.com"

    set_cookie = response.headers["set-cookie"].lower()
    assert settings.REFRESH_COOKIE_NAME in set_cookie
    assert "httponly" in set_cookie
    assert "path=/api/v1/auth" in set_cookie


async def test_login_with_wrong_password_returns_401(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    response = await client.post(
        "/api/v1/auth/login",
        json={"identifier": "ali@example.com", "password": "WrongPass1"},
    )

    assert response.status_code == 401
    assert response.json()["code"] == "invalid_credentials"


async def test_me_requires_authentication(client: AsyncClient) -> None:
    response = await client.get("/api/v1/auth/me")
    assert response.status_code == 401
    assert response.json()["code"] == "not_authenticated"


async def test_me_returns_profile_with_valid_token(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    headers = await login(client, "ali@example.com")

    response = await client.get("/api/v1/auth/me", headers=headers)

    assert response.status_code == 200
    assert response.json()["full_name"] == "علی رضایی"


async def test_me_rejects_tampered_token(client: AsyncClient) -> None:
    response = await client.get(
        "/api/v1/auth/me", headers={"Authorization": "Bearer not.a.token"}
    )
    assert response.status_code == 401


async def test_refresh_rotates_the_cookie(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    await login(client, "ali@example.com")

    first = await client.post("/api/v1/auth/refresh")
    assert first.status_code == 200, first.text
    assert first.json()["access_token"]

    # The old refresh token was revoked by rotation.
    old_token = client.cookies.get(settings.REFRESH_COOKIE_NAME)
    assert old_token
    await client.post("/api/v1/auth/refresh")
    new_token = client.cookies.get(settings.REFRESH_COOKIE_NAME)
    assert new_token != old_token


async def test_refresh_without_cookie_returns_401(client: AsyncClient) -> None:
    response = await client.post("/api/v1/auth/refresh")
    assert response.status_code == 401
    assert response.json()["code"] == "missing_refresh_token"


async def test_logout_revokes_refresh_and_clears_cookie(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    await login(client, "ali@example.com")
    refresh_token = client.cookies.get(settings.REFRESH_COOKIE_NAME)
    assert refresh_token

    logout_response = await client.post("/api/v1/auth/logout")
    assert logout_response.status_code == 200
    assert settings.REFRESH_COOKIE_NAME not in client.cookies

    client.cookies.set(settings.REFRESH_COOKIE_NAME, refresh_token)
    replay = await client.post("/api/v1/auth/refresh")
    assert replay.status_code == 401


async def test_profile_update_changes_name_but_not_role(client: AsyncClient) -> None:
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    headers = await login(client, "ali@example.com")

    response = await client.patch(
        "/api/v1/users/me",
        headers=headers,
        json={"full_name": "علی رضایی‌نژاد", "role": "club_owner"},
    )

    assert response.status_code == 200, response.text
    assert response.json()["full_name"] == "علی رضایی‌نژاد"
    assert response.json()["role"] == UserRole.STUDENT.value


async def test_profile_update_rejects_duplicate_phone(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(db_session, email="taken@example.com", phone="09125555555")
    await client.post("/api/v1/auth/register", json=REGISTER_PAYLOAD)
    headers = await login(client, "ali@example.com")

    response = await client.patch(
        "/api/v1/users/me", headers=headers, json={"phone": "09125555555"}
    )

    assert response.status_code == 409
    assert response.json()["code"] == "phone_taken"
