"""Integration tests for role-based access control."""

from __future__ import annotations

from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import UserRole
from app.models.user import User
from tests.helpers import DEFAULT_PASSWORD, create_user, login

COACH_PAYLOAD = {
    "full_name": "مریم کاظمی",
    "email": "coach2@example.com",
    "phone": "09123334444",
    "password": DEFAULT_PASSWORD,
}


async def test_admin_endpoints_require_authentication(client: AsyncClient) -> None:
    assert (await client.get("/api/v1/admin/users")).status_code == 401
    assert (await client.post("/api/v1/admin/coaches", json=COACH_PAYLOAD)).status_code == 401


async def test_student_cannot_list_users(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(db_session, email="student@example.com")
    headers = await login(client, "student@example.com")

    response = await client.get("/api/v1/admin/users", headers=headers)

    assert response.status_code == 403
    assert response.json()["code"] == "insufficient_permissions"


async def test_student_cannot_create_coach(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(db_session, email="student@example.com")
    headers = await login(client, "student@example.com")

    response = await client.post(
        "/api/v1/admin/coaches", json=COACH_PAYLOAD, headers=headers
    )

    assert response.status_code == 403


async def test_coach_cannot_create_coach(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(
        db_session, email="coach@example.com", phone="09120001111", role=UserRole.COACH
    )
    headers = await login(client, "coach@example.com")

    response = await client.post(
        "/api/v1/admin/coaches", json=COACH_PAYLOAD, headers=headers
    )

    assert response.status_code == 403


async def test_owner_creates_coach(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(
        db_session, email="owner@example.com", phone="09120002222", role=UserRole.CLUB_OWNER
    )
    headers = await login(client, "owner@example.com")

    response = await client.post(
        "/api/v1/admin/coaches", json=COACH_PAYLOAD, headers=headers
    )

    assert response.status_code == 201, response.text
    assert response.json()["role"] == UserRole.COACH.value
    assert response.json()["phone"] == "+989123334444"

    stored = await db_session.get(User, response.json()["id"])
    assert stored is not None and stored.role is UserRole.COACH


async def test_owner_creating_duplicate_coach_conflicts(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(
        db_session, email="owner@example.com", phone="09120002222", role=UserRole.CLUB_OWNER
    )
    headers = await login(client, "owner@example.com")
    await client.post("/api/v1/admin/coaches", json=COACH_PAYLOAD, headers=headers)

    response = await client.post(
        "/api/v1/admin/coaches",
        json={**COACH_PAYLOAD, "phone": "09129990000"},
        headers=headers,
    )

    assert response.status_code == 409
    assert response.json()["code"] == "email_taken"


async def test_owner_lists_and_filters_users(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(
        db_session, email="owner@example.com", phone="09120002222", role=UserRole.CLUB_OWNER
    )
    await create_user(
        db_session, email="coach@example.com", phone="09120003333", role=UserRole.COACH
    )
    await create_user(db_session, email="student@example.com", phone="09120004444")
    headers = await login(client, "owner@example.com")

    response = await client.get("/api/v1/admin/users?role=coach", headers=headers)

    assert response.status_code == 200, response.text
    body = response.json()
    assert len(body) == 1
    assert body[0]["email"] == "coach@example.com"


async def test_owner_can_search_users(
    client: AsyncClient, db_session: AsyncSession
) -> None:
    await create_user(
        db_session, email="owner@example.com", phone="09120002222", role=UserRole.CLUB_OWNER
    )
    await create_user(
        db_session,
        email="sara.coach@example.com",
        phone="09120005555",
        full_name="Sara Coach",
        role=UserRole.COACH,
    )
    headers = await login(client, "owner@example.com")

    response = await client.get(
        "/api/v1/admin/users?search=sara", headers=headers
    )

    assert response.status_code == 200
    assert [user["email"] for user in response.json()] == ["sara.coach@example.com"]
