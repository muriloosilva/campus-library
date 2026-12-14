from datetime import date, timedelta

from ..books.errors import BookNotFound
from .errors import BookUnavailable, LoanAlreadyReturned, LoanLimitReached, LoanNotFound
from .models import Loan
from .policies import policy_for
from .repository import LoanRepository


class LoanService:
    """The loan rules. There is no `if borrower_type == ...` here: see policies.py."""

    def __init__(self, repository: LoanRepository):
        self.repository = repository

    def lend(self, book_id: int, borrower_id: int, borrower_type: str, today: date) -> Loan:
        policy = policy_for(borrower_type)

        book = self.repository.get_book(book_id)
        if book is None:
            raise BookNotFound(f"Book {book_id} is not in your collection")
        if not book.available:
            raise BookUnavailable(f"Book {book_id} is already on loan")

        active = self.repository.count_active(borrower_id)
        if active >= policy.book_limit():
            raise LoanLimitReached(f"Borrower {borrower_id} already has {active} book(s)")

        due_date = today + timedelta(days=policy.days(today))
        return self.repository.open(book, borrower_id, borrower_type, due_date)

    def give_back(self, loan_id: int, today: date) -> Loan:
        loan = self.repository.get(loan_id)
        if loan is None:
            raise LoanNotFound(f"Loan {loan_id} does not exist")
        if not loan.active:
            raise LoanAlreadyReturned(f"Loan {loan_id} was already returned")
        self.repository.close(loan, today)
        return loan

    def overdue(self, today: date) -> list[Loan]:
        return self.repository.list_overdue(today)
