"""Authentication request/response schemas."""

from __future__ import annotations

from pydantic import BaseModel, EmailStr, Field, field_validator

from app.schemas.user import (
    UserRead,
    _validate_full_name,
    _validate_password,
    _validate_phone,
)


class RegisterRequest(BaseModel):
    """Public registration payload.

    There is deliberately no ``role`` field: public sign-ups are always students.
    """

    full_name: str
    email: EmailStr
    phone: str
    password: str
    terms_accepted: bool

    _normalize_name = field_validator("full_name")(_validate_full_name)
    _normalize_phone = field_validator("phone")(_validate_phone)
    _validate_password_field = field_validator("password")(_validate_password)

    @field_validator("email")
    @classmethod
    def _normalize_email(cls, value: str) -> str:
        return value.strip().lower()

    @field_validator("terms_accepted")
    @classmethod
    def _terms_must_be_accepted(cls, value: bool) -> bool:
        if not value:
            raise ValueError("Terms and conditions must be accepted")
        return value


class LoginRequest(BaseModel):
    """Login with either an email address or an Iranian mobile number."""

    identifier: str = Field(min_length=3, max_length=255)
    password: str = Field(min_length=1, max_length=128)
    remember_me: bool = False

    @field_validator("identifier")
    @classmethod
    def _strip_identifier(cls, value: str) -> str:
        return value.strip()


class TokenResponse(BaseModel):
    """Access token returned in the body; the refresh token travels in a cookie."""

    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserRead


class RegisterResponse(UserRead):
    """Registration returns the created (student) profile."""
