"""The facade with fake parts: what it calls, in which order, and what it hands over."""

from datetime import date
from decimal import Decimal

import pytest

from app.books.models import Book
from app.loans.errors import LoanAlreadyReturned
from app.loans.fines import FineCalculator
from app.loans.models import Loan
from app.loans.notifier import Notifier
from app.loans.returns import ReturnFacade

TODAY = date(2026, 9, 18)


class FakeLoans:
    def __init__(self, calls, error=None):
        self.calls = calls
        self.error = error

    def give_back(self, loan_id, today):
        self.calls.append("give_back")
        if self.error:
            raise self.error
        book = Book(id=7, title="Dom Casmurro")
        return Loan(id=loan_id, book_id=7, book=book, borrower_id=10, due_date=date(2026, 9, 15))


class FakeFines(FineCalculator):
    def __init__(self, calls):
        super().__init__(Decimal("2.50"), Decimal("50.00"))
        self.calls = calls

    def fine(self, days_late):
        self.calls.append("fine")
        return super().fine(days_late)


class FakeNotifier(Notifier):
    def __init__(self, calls):
        self.calls = calls

    def book_returned(self, borrower_id, title, fine):
        self.calls.append("notify")
        return f"{borrower_id}/{title}/{fine}"


def test_steps_run_in_order_and_fill_the_receipt():
    calls = []
    facade = ReturnFacade(FakeLoans(calls), FakeFines(calls), FakeNotifier(calls))

    receipt = facade.return_book(1, TODAY)

    assert calls == ["give_back", "fine", "notify"]
    assert (receipt.loan_id, receipt.book_id, receipt.days_late) == (1, 7, 3)
    assert receipt.fine == Decimal("7.50")
    assert receipt.message == "10/Dom Casmurro/7.50"


def test_a_refused_return_charges_and_notifies_nobody():
    calls = []
    loans = FakeLoans(calls, error=LoanAlreadyReturned("already returned"))
    facade = ReturnFacade(loans, FakeFines(calls), FakeNotifier(calls))

    with pytest.raises(LoanAlreadyReturned):
        facade.return_book(1, TODAY)
    assert calls == ["give_back"]


def test_the_message_mentions_the_fine_only_when_there_is_one():
    notifier = Notifier()
    assert notifier.book_returned(1, "Emma", Decimal("0")) == "Emma was returned."
    assert notifier.book_returned(1, "Emma", Decimal("5")) == "Emma was returned. Fine: 5.00."
