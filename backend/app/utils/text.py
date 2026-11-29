"""Persian/Arabic digit normalization.

Iranian users routinely type numbers with Persian (۰۱۲۳) or Arabic (٠١٢٣)
digits, and may paste them with thousands separators. Every value that is meant
to be numeric is normalized before validation so the rest of the system only
ever deals with ASCII digits.
"""

from __future__ import annotations

PERSIAN_DIGITS = "۰۱۲۳۴۵۶۷۸۹"
ARABIC_DIGITS = "٠١٢٣٤٥٦٧٨٩"
ASCII_DIGITS = "0123456789"

_TRANSLATION_TABLE = str.maketrans(
    PERSIAN_DIGITS + ARABIC_DIGITS,
    ASCII_DIGITS + ASCII_DIGITS,
)


def normalize_digits(value: str) -> str:
    """Return ``value`` with every Persian/Arabic digit converted to ASCII."""
    return value.translate(_TRANSLATION_TABLE)


def strip_arabic_diacritics(value: str) -> str:
    """Remove tatweel and Arabic diacritics from a name for storage consistency."""
    diacritics = "".join(chr(code) for code in range(0x064B, 0x0653))
    return value.replace("\u0640", "").translate({ord(ch): None for ch in diacritics}).strip()
