"""Provision the initial Club Owner account.

Public registration can only create students, so the first owner is created by an
operator with access to the server environment:

    cd backend
    python scripts/create_owner.py --email owner@example.com --phone 09121234567 \
        --name "مدیر باشگاه"

The password is read from the ``OWNER_PASSWORD`` environment variable or prompted
for interactively; it must never be passed as a command-line argument (shell
history) or hard-coded.
"""

from __future__ import annotations

import argparse
import asyncio
import getpass
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from sqlalchemy import select  # noqa: E402

from app.core.security import hash_password  # noqa: E402
from app.db.session import SessionLocal  # noqa: E402
from app.models.enums import UserRole  # noqa: E402
from app.models.user import User  # noqa: E402
from app.utils.phone import normalize_phone  # noqa: E402
from app.utils.text import strip_arabic_diacritics  # noqa: E402


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Create the initial Club Owner account.")
    parser.add_argument("--email", required=True)
    parser.add_argument("--phone", required=True, help="Iranian mobile, e.g. 09121234567")
    parser.add_argument("--name", required=True, help="Full name")
    parser.add_argument(
        "--force-password-change",
        action="store_true",
        help="Reserved for future use; kept for operational symmetry.",
    )
    return parser.parse_args()


async def _create_owner(email: str, phone: str, full_name: str, password: str) -> None:
    async with SessionLocal() as session:
        existing_owner = await session.scalar(
            select(User).where(User.role == UserRole.CLUB_OWNER).limit(1)
        )
        if existing_owner is not None:
            raise SystemExit(
                "A Club Owner already exists. Refusing to create a second one."
            )

        duplicate = await session.scalar(
            select(User).where((User.email == email) | (User.phone == phone)).limit(1)
        )
        if duplicate is not None:
            raise SystemExit("An account with this email or phone already exists.")

        session.add(
            User(
                full_name=" ".join(strip_arabic_diacritics(full_name).split()),
                email=email.strip().lower(),
                phone=phone,
                password_hash=hash_password(password),
                role=UserRole.CLUB_OWNER,
                is_active=True,
                terms_accepted_at=datetime.now(timezone.utc),
            )
        )
        await session.commit()
    print(f"Club Owner created: {email}")


def main() -> None:
    args = _parse_args()
    password = os.environ.get("OWNER_PASSWORD") or getpass.getpass("Owner password: ")
    if len(password) < 8 or not any(c.isdigit() for c in password) or not any(
        c.isalpha() for c in password
    ):
        raise SystemExit("Password must be at least 8 characters and contain letters and digits.")

    asyncio.run(
        _create_owner(
            email=args.email,
            phone=normalize_phone(args.phone),
            full_name=args.name,
            password=password,
        )
    )


if __name__ == "__main__":
    main()
