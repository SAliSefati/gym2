"""Unit tests for ``app.utils.phone`` (Iranian mobile normalization)."""

from __future__ import annotations

import pytest

from app.utils.phone import InvalidPhoneNumber, is_valid_phone, mask_phone, normalize_phone


@pytest.mark.parametrize(
    "raw",
    [
        "09121234567",
        "+989121234567",
        "00989121234567",
        "989121234567",
        "0912 123 4567",
        "0912-123-4567",
        "۰۹۱۲۱۲۳۴۵۶۷",
        "٠٩١٢١٢٣٤٥٦٧",
    ],
)
def test_normalizes_all_supported_formats(raw: str) -> None:
    assert normalize_phone(raw) == "+989121234567"


@pytest.mark.parametrize(
    "raw",
    [
        "",
        "12345",
        "0812123456",
        "0912123456",  # too short
        "091212345678",  # too long
        "+15551234567",  # not Iranian
        "not-a-phone",
    ],
)
def test_rejects_invalid_numbers(raw: str) -> None:
    with pytest.raises(InvalidPhoneNumber):
        normalize_phone(raw)
    assert is_valid_phone(raw) is False


def test_is_valid_phone_accepts_valid_number() -> None:
    assert is_valid_phone("09121234567") is True


def test_mask_phone_hides_middle_digits() -> None:
    assert mask_phone("09121234567") == "+98912***4567"
