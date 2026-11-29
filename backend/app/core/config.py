"""Application configuration.

All configuration is read from environment variables (optionally via a local
``.env`` file). Nothing secret is ever hard-coded here.
"""

from __future__ import annotations

from functools import lru_cache
from typing import Literal

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime settings for the API."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    # --- Application -------------------------------------------------------
    PROJECT_NAME: str = "Club Management System"
    API_V1_PREFIX: str = "/api/v1"
    ENVIRONMENT: Literal["development", "test", "production"] = "development"
    LOG_LEVEL: str = "INFO"

    # --- Security ----------------------------------------------------------
    SECRET_KEY: str = Field(
        default="insecure-development-key-change-me",
        description="HMAC key used to sign JWTs. Must be overridden in production.",
    )
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 15
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7
    PASSWORD_MIN_LENGTH: int = 8

    # Refresh token cookie
    REFRESH_COOKIE_NAME: str = "cms_refresh"
    REFRESH_COOKIE_SECURE: bool = False
    REFRESH_COOKIE_SAMESITE: Literal["lax", "strict", "none"] = "lax"
    REFRESH_COOKIE_DOMAIN: str | None = None

    # --- Database ----------------------------------------------------------
    DATABASE_URL: str = "sqlite+aiosqlite:///./club_management.db"

    # --- HTTP --------------------------------------------------------------
    CORS_ORIGINS: str = "http://localhost:5173,http://127.0.0.1:5173"

    # --- Rate limiting (auth endpoints) ------------------------------------
    AUTH_RATE_LIMIT_ATTEMPTS: int = 10
    AUTH_RATE_LIMIT_WINDOW_SECONDS: int = 60

    @field_validator("SECRET_KEY")
    @classmethod
    def _reject_default_in_production(cls, value: str, info) -> str:  # type: ignore[no-untyped-def]
        environment = (info.data or {}).get("ENVIRONMENT")
        if environment == "production" and value == "insecure-development-key-change-me":
            raise ValueError("SECRET_KEY must be set to a secure value in production")
        return value

    @property
    def cors_origins(self) -> list[str]:
        return [origin.strip() for origin in self.CORS_ORIGINS.split(",") if origin.strip()]

    @property
    def is_production(self) -> bool:
        return self.ENVIRONMENT == "production"


@lru_cache
def get_settings() -> Settings:
    """Return the cached settings instance."""
    return Settings()


settings = get_settings()
