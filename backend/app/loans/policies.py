"""How long and how many: the loan rules of each borrower type.

Strategy: the service asks a policy for the deadline and the limit, and never
tests the borrower type. Factory Method: each policy builds itself from its own
section of rules.json, so a new type with a plain deadline and limit is a new
JSON entry, with no Python change.
"""

import json
from abc import ABC, abstractmethod
from datetime import date
from pathlib import Path
from typing import Self

from .errors import UnknownBorrowerType

RULES_FILE = Path(__file__).with_name("rules.json")


class LoanPolicy(ABC):
    @classmethod
    @abstractmethod
    def create(cls, rules: dict) -> Self:
        """Build the policy from its section of rules.json."""

    @abstractmethod
    def days(self, today: date) -> int:
        """How many days the borrower keeps the book, counting from today."""

    @abstractmethod
    def book_limit(self) -> int:
        """How many books the borrower may have at the same time."""


class StandardPolicy(LoanPolicy):
    def __init__(self, days: int, books: int):
        self._days = days
        self._books = books

    @classmethod
    def create(cls, rules: dict) -> Self:
        return cls(rules["days"], rules["books"])

    def days(self, today: date) -> int:
        return self._days

    def book_limit(self) -> int:
        return self._books


class TeacherPolicy(StandardPolicy):
    """Longer loans during the summer break, which crosses the end of the year."""

    def __init__(self, days: int, books: int, break_days: int, break_start: str, break_end: str):
        super().__init__(days, books)
        self._break_days = break_days
        self._break_start = break_start
        self._break_end = break_end

    @classmethod
    def create(cls, rules: dict) -> Self:
        return cls(
            rules["days"],
            rules["books"],
            rules["break_days"],
            rules["break_start"],
            rules["break_end"],
        )

    def days(self, today: date) -> int:
        month_day = today.strftime("%m-%d")
        on_break = month_day >= self._break_start or month_day <= self._break_end
        return self._break_days if on_break else self._days


# Types that need more than a deadline and a limit. The others use StandardPolicy.
SPECIAL_POLICIES: dict[str, type[LoanPolicy]] = {"teacher": TeacherPolicy}


def policy_for(borrower_type: str) -> LoanPolicy:
    rules = json.loads(RULES_FILE.read_text(encoding="utf-8"))
    if borrower_type not in rules:
        raise UnknownBorrowerType(
            f"Unknown borrower type: {borrower_type!r} (accepted: {', '.join(rules)})"
        )
    return SPECIAL_POLICIES.get(borrower_type, StandardPolicy).create(rules[borrower_type])
