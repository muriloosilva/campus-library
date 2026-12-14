"""The loan rules alone: a fake repository in place of the database."""

from datetime import date

import pytest

from app.books.errors import BookNotFound
from app.books.models import Book
from app.loans.errors import (
    BookUnavailable,
    LoanAlreadyReturned,
    LoanLimitReached,
    LoanNotFound,
    UnknownBorrowerType,
)
from app.loans.models import Loan
from app.loans.service import LoanService

TODAY = date(2026, 9, 1)


class FakeRepository:
    def __init__(self, book=None, active=0, loan=None):
        self.book = book
        self.active = active
        self.loan = loan
        self.closed = []

    def get_book(self, book_id):
        return self.book

    def count_active(self, borrower_id):
        return self.active

    def get(self, loan_id):
        return self.loan

    def open(self, book, borrower_id, borrower_type, due_date):
        return Loan(
            book_id=book.id,
            borrower_id=borrower_id,
            borrower_type=borrower_type,
            due_date=due_date,
        )

    def close(self, loan, returned_on):
        self.closed.append((loan, returned_on))


def a_book(available=True):
    return Book(id=1, owner_id=1, title="Dom Casmurro", year=1899, available=available)


def test_due_date_comes_from_the_policy():
    loan = LoanService(FakeRepository(book=a_book())).lend(1, 10, "student", TODAY)
    assert loan.due_date == date(2026, 9, 15)


def test_unknown_book():
    with pytest.raises(BookNotFound):
        LoanService(FakeRepository(book=None)).lend(1, 10, "student", TODAY)


def test_book_already_on_loan():
    with pytest.raises(BookUnavailable):
        LoanService(FakeRepository(book=a_book(available=False))).lend(1, 10, "student", TODAY)


def test_unknown_borrower_type():
    with pytest.raises(UnknownBorrowerType):
        LoanService(FakeRepository(book=a_book())).lend(1, 10, "alien", TODAY)


@pytest.mark.parametrize(
    ("borrower_type", "limit"), [("student", 3), ("teacher", 5), ("staff", 4), ("visitor", 1)]
)
def test_limit_of_each_type(borrower_type, limit):
    last_allowed = LoanService(FakeRepository(book=a_book(), active=limit - 1))
    assert last_allowed.lend(1, 10, borrower_type, TODAY)

    with pytest.raises(LoanLimitReached):
        LoanService(FakeRepository(book=a_book(), active=limit)).lend(1, 10, borrower_type, TODAY)


def test_return_closes_the_loan_today():
    loan = Loan(id=1, returned_on=None)
    repository = FakeRepository(loan=loan)
    LoanService(repository).give_back(1, TODAY)
    assert repository.closed == [(loan, TODAY)]


def test_return_of_unknown_loan():
    with pytest.raises(LoanNotFound):
        LoanService(FakeRepository(loan=None)).give_back(1, TODAY)


def test_a_loan_is_returned_only_once():
    repository = FakeRepository(loan=Loan(id=1, returned_on=TODAY))
    with pytest.raises(LoanAlreadyReturned):
        LoanService(repository).give_back(1, TODAY)
    assert repository.closed == []
