"""Unit tests for password hashing and JWT helpers."""

from __future__ import annotations

from datetime import timedelta

import pytest

from app.core.security import (
    TokenError,
    create_access_token,
    decode_access_token,
    generate_refresh_token,
    hash_password,
    hash_refresh_token,
    refresh_token_matches,
    verify_password,
)


def test_password_hash_is_salted_and_verifiable() -> None:
    first = hash_password("Sup3rSecret")
    second = hash_password("Sup3rSecret")

    assert first != second  # different salts
    assert "Sup3rSecret" not in first
    assert verify_password("Sup3rSecret", first) is True
    assert verify_password("Sup3rSecret", second) is True


def test_wrong_password_does_not_verify() -> None:
    stored = hash_password("Sup3rSecret")
    assert verify_password("wrong-password", stored) is False


def test_malformed_hash_never_authenticates() -> None:
    assert verify_password("whatever", "not-a-bcrypt-hash") is False


def test_password_longer_than_bcrypt_limit_is_rejected() -> None:
    with pytest.raises(ValueError):
        hash_password("a" * 73)


def test_access_token_roundtrip_carries_subject_and_role() -> None:
    token, expires_at = create_access_token(subject="user-1", role="student")
    payload = decode_access_token(token)

    assert payload["sub"] == "user-1"
    assert payload["role"] == "student"
    assert payload["type"] == "access"
    assert payload["jti"]
    assert expires_at > __import__("datetime").datetime.now(
        __import__("datetime").timezone.utc
    )


def test_tampered_token_is_rejected() -> None:
    token, _ = create_access_token(subject="user-1", role="student")
    tampered = token[:-4] + ("aaaa" if token[-4:] != "aaaa" else "bbbb")

    with pytest.raises(TokenError):
        decode_access_token(tampered)


def test_expired_token_is_rejected() -> None:
    token, _ = create_access_token(
        subject="user-1", role="student", expires_delta=timedelta(seconds=-5)
    )
    with pytest.raises(TokenError):
        decode_access_token(token)


def test_refresh_tokens_are_random_and_hash_matches() -> None:
    first = generate_refresh_token()
    second = generate_refresh_token()

    assert first != second
    assert len(first) > 40
    assert hash_refresh_token(first) != first
    assert refresh_token_matches(first, hash_refresh_token(first)) is True
    assert refresh_token_matches(second, hash_refresh_token(first)) is False
