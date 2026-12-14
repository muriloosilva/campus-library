import json
from datetime import date
from decimal import Decimal
from pathlib import Path
from typing import Self

FINES_FILE = Path(__file__).with_name("fines.json")


class FineCalculator:
    """A value per day late, up to a cap."""

    def __init__(self, per_day: Decimal, cap: Decimal):
        self.per_day = per_day
        self.cap = cap

    @classmethod
    def from_file(cls) -> Self:
        rules = json.loads(FINES_FILE.read_text(encoding="utf-8"))
        return cls(Decimal(rules["per_day"]), Decimal(rules["cap"]))

    def days_late(self, due_date: date, today: date) -> int:
        return max((today - due_date).days, 0)

    def fine(self, days_late: int) -> Decimal:
        return min(days_late * self.per_day, self.cap)
