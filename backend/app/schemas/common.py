"""Schemas reused across endpoints."""

from __future__ import annotations

from pydantic import BaseModel, Field


class MessageResponse(BaseModel):
    """A plain confirmation message."""

    message: str = Field(examples=["ok"])


class ErrorResponse(BaseModel):
    """Uniform error envelope returned by every failure path."""

    detail: str = Field(examples=["Email is already registered"])
    code: str = Field(examples=["conflict"])
