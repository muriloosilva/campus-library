from datetime import date

import pytest

from app.loans.errors import UnknownBorrowerType
from app.loans.policies import policy_for

ORDINARY_DAY = date(2026, 9, 1)


@pytest.mark.parametrize(
    ("borrower_type", "days", "books"),
    [("student", 14, 3), ("teacher", 30, 5), ("staff", 21, 4), ("visitor", 7, 1)],
)
def test_each_type_has_its_deadline_and_limit(borrower_type, days, books):
    policy = policy_for(borrower_type)
    assert policy.days(ORDINARY_DAY) == days
    assert policy.book_limit() == books


@pytest.mark.parametrize(
    ("today", "days"),
    [
        (date(2026, 12, 17), 30),
        (date(2026, 12, 18), 60),
        (date(2026, 12, 31), 60),
        (date(2027, 1, 1), 60),
        (date(2027, 2, 1), 60),
        (date(2027, 2, 2), 30),
    ],
)
def test_teacher_keeps_books_longer_during_the_break(today, days):
    assert policy_for("teacher").days(today) == days


def test_the_break_does_not_change_the_other_types():
    assert policy_for("student").days(date(2026, 12, 25)) == 14


def test_unknown_type_lists_the_accepted_ones():
    with pytest.raises(UnknownBorrowerType, match="student, teacher, staff, visitor"):
        policy_for("alien")
