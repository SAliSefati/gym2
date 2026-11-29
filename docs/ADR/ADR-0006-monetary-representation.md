# ADR-0006: Monetary representation

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

Club fees, memberships and payments are expressed in Iranian Rial (IRR), while
Iranians speak and read prices in **Toman** (1 Toman = 10 Rial). Mixing the two
produces ten-fold errors; floating-point money produces rounding errors. Iranian
amounts are large (a monthly fee can be millions of Rial), so the storage type
must be wide enough and exact.

## Decision

1. **Storage:** integer **Rial**, in a 64-bit integer column, field names suffixed
   `_rial` (e.g. `amount_rial`). No `float`, `REAL` or `Decimal`-as-string.
2. **API:** every monetary field is an integer in Rial with an explicit name and
   unit; responses carry a companion currency code when ambiguity is possible.
3. **Display:** default currency for users is **Toman**. The frontend divides by
   10 for display using integer math (`Math.floor(rial / 10)`) and always renders
   the label (`تومان` / `ریال`) next to the number.
4. **Formatting:** Persian digits with the Persian thousands separator `٬`
   (U+066C), e.g. `۵۰۰٬۰۰۰ تومان` and `۵٬۰۰۰٬۰۰۰ ریال`.
5. **Configuration:** the Club Owner may choose the display currency in club
   settings; the stored value never changes because of a display preference.
6. **Never** accept a bare number without a unit at an API boundary where money
   is involved; conversions happen exactly once, at the display edge.

## Alternatives considered

1. **Store Toman.** Closer to what users speak, but loses the Rial precision that
   Iranian gateways expect and forces conversion on every integration.
2. **`Decimal`/`NUMERIC`.** Exact, but heavier in SQLite and unnecessary for
   integer Rial amounts.
3. **Floating point.** Rejected outright: rounding errors in financial data.

## Consequences

* Positive: exact arithmetic, one canonical unit, no ten-fold mistakes, gateways
  (which settle in Rial) integrate without conversion.
* Negative: every Toman display requires a division by 10 and a label; UI code
  must use the shared formatter instead of ad-hoc `toLocaleString` calls.
* Follow-up: when the payment module lands, add tests for Rial↔Toman conversion
  and for amounts exceeding 2^32.
