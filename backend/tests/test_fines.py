from datetime import date
from decimal import Decimal

import pytest

from app.loans.fines import FineCalculator

DUE = date(2026, 9, 15)


@pytest.mark.parametrize(
    ("today", "expected"),
    [(date(2026, 9, 10), 0), (DUE, 0), (date(2026, 9, 16), 1), (date(2026, 10, 15), 30)],
)
def test_days_late(today, expected):
    assert FineCalculator.from_file().days_late(DUE, today) == expected


@pytest.mark.parametrize(
    ("days_late", "expected"),
    [(0, "0"), (1, "2.50"), (19, "47.50"), (20, "50.00"), (365, "50.00")],
)
def test_fine_grows_per_day_up_to_the_cap(days_late, expected):
    assert FineCalculator.from_file().fine(days_late) == Decimal(expected)
