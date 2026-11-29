"""User-facing schemas.

Validation lives here so every entry point (public registration, owner-created
coaches, profile updates) applies the same rules.
"""

from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, field_validator

from app.core.config import settings
from app.models.enums import UserRole
from app.utils.phone import InvalidPhoneNumber, normalize_phone
from app.utils.text import normalize_digits, strip_arabic_diacritics


def _validate_full_name(value: str) -> str:
    cleaned = strip_arabic_diacritics(normalize_digits(value))
    cleaned = " ".join(cleaned.split())
    if len(cleaned) < 3:
        raise ValueError("Full name must be at least 3 characters long")
    if len(cleaned) > 150:
        raise ValueError("Full name must be at most 150 characters long")
    if not any(char.isalpha() for char in cleaned):
        raise ValueError("Full name must contain letters")
    return cleaned


def _validate_phone(value: str) -> str:
    try:
        return normalize_phone(value)
    except InvalidPhoneNumber as exc:
        raise ValueError("Phone number is not a valid Iranian mobile number") from exc


def _validate_password(value: str) -> str:
    if len(value) < settings.PASSWORD_MIN_LENGTH:
        raise ValueError(
            f"Password must be at least {settings.PASSWORD_MIN_LENGTH} characters long"
        )
    if len(value.encode("utf-8")) > 72:
        raise ValueError("Password must be at most 72 bytes long")
    if not any(char.isalpha() for char in value):
        raise ValueError("Password must contain at least one letter")
    if not any(char.isdigit() for char in value):
        raise ValueError("Password must contain at least one digit")
    return value


class UserRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    full_name: str
    email: EmailStr
    phone: str
    role: UserRole
    is_active: bool
    created_at: datetime


class ProfileUpdate(BaseModel):
    """Fields a user may change on their own profile. Role is never editable."""

    full_name: str | None = None
    email: EmailStr | None = None
    phone: str | None = None

    _normalize_name = field_validator("full_name")(_validate_full_name)
    _normalize_phone = field_validator("phone")(_validate_phone)

    @field_validator("email")
    @classmethod
    def _normalize_email(cls, value: str) -> str:
        return value.strip().lower()


class CoachCreate(BaseModel):
    """Payload used by a Club Owner to create a coach account."""

    full_name: str
    email: EmailStr
    phone: str
    password: str

    _normalize_name = field_validator("full_name")(_validate_full_name)
    _normalize_phone = field_validator("phone")(_validate_phone)
    _validate_password_field = field_validator("password")(_validate_password)

    @field_validator("email")
    @classmethod
    def _normalize_email(cls, value: str) -> str:
        return value.strip().lower()
