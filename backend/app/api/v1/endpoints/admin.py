"""Club Owner-only administration endpoints."""

from __future__ import annotations

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import require_roles
from app.db.session import get_db
from app.models.enums import UserRole
from app.schemas.user import CoachCreate, UserRead
from app.services.user_service import UserService

router = APIRouter(
    prefix="/admin",
    tags=["administration"],
    dependencies=[Depends(require_roles(UserRole.CLUB_OWNER))],
)


@router.post(
    "/coaches",
    response_model=UserRead,
    status_code=status.HTTP_201_CREATED,
    summary="Create a coach account (Club Owner only)",
)
async def create_coach(
    payload: CoachCreate,
    db: AsyncSession = Depends(get_db),
) -> UserRead:
    coach = await UserService(db).create_coach(payload)
    return UserRead.model_validate(coach)


@router.get("/users", response_model=list[UserRead], summary="List users (Club Owner only)")
async def list_users(
    role: UserRole | None = Query(default=None),
    search: str | None = Query(default=None, max_length=150),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: AsyncSession = Depends(get_db),
) -> list[UserRead]:
    users, _total = await UserService(db).list_users(
        role=role, search=search, limit=limit, offset=offset
    )
    return [UserRead.model_validate(user) for user in users]
