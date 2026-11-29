"""Enumerations shared by models and schemas."""

from __future__ import annotations

from enum import StrEnum


class UserRole(StrEnum):
    """Roles recognised by the system.

    Stored as a portable ``VARCHAR`` with a check constraint instead of a native
    database enum, so switching between SQLite and PostgreSQL needs no migration
    of the type system.
    """

    CLUB_OWNER = "club_owner"
    COACH = "coach"
    STUDENT = "student"
