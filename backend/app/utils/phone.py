"""Iranian mobile phone normalization and validation.

Accepted input formats (with optional separators such as spaces or dashes):

* ``09xxxxxxxxx``
* ``+989xxxxxxxxx``
* ``00989xxxxxxxxx``
* ``989xxxxxxxxx``

Everything is normalized to E.164 (``+989xxxxxxxxx``) before it touches the
database, so a phone number can be used as a stable login identifier.
"""

from __future__ import annotations

import re

from app.utils.text import normalize_digits

IRAN_COUNTRY_CODE = "98"
# Iranian mobile numbers currently start with 9 followed by 9 digits.
_NATIONAL_PATTERN = re.compile(r"^9\d{9}$")
_SEPARATORS = re.compile(r"[\s\-().]")


class InvalidPhoneNumber(ValueError):
    """Raised when a value cannot be interpreted as an Iranian mobile number."""


def normalize_phone(value: str) -> str:
    """Normalize an Iranian mobile number to ``+989xxxxxxxxx``.

    Raises:
        InvalidPhoneNumber: if the value is not a valid Iranian mobile number.
    """
    if not isinstance(value, str):
        raise InvalidPhoneNumber("Phone number must be a string")

    candidate = _SEPARATORS.sub("", normalize_digits(value).strip())

    if candidate.startswith("+"):
        candidate = candidate[1:]
    elif candidate.startswith("00"):
        candidate = candidate[2:]

    # ``0912...``, ``912...`` and ``98912...`` all reduce to the 10-digit national form.
    candidate = candidate.lstrip("0")
    if candidate.startswith(IRAN_COUNTRY_CODE) and len(candidate) == 12:
        candidate = candidate[len(IRAN_COUNTRY_CODE) :]

    if not _NATIONAL_PATTERN.match(candidate):
        raise InvalidPhoneNumber("Phone number is not a valid Iranian mobile number")

    return f"+{IRAN_COUNTRY_CODE}{candidate}"


def is_valid_phone(value: str) -> bool:
    try:
        normalize_phone(value)
    except InvalidPhoneNumber:
        return False
    return True


def mask_phone(value: str) -> str:
    """Mask a phone number for logs and messages (``+98912***4567``)."""
    normalized = normalize_phone(value)
    return f"{normalized[:6]}***{normalized[-4:]}"
