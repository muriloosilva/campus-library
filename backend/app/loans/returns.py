from datetime import date

from .fines import FineCalculator
from .notifier import Notifier
from .schemas import ReturnReceipt
from .service import LoanService


class ReturnFacade:
    """Facade: one call for the steps of a return, in the right order.

    It has no rules of its own. Each step belongs to the object that performs
    it; the route only knows this class.
    """

    def __init__(self, loans: LoanService, fines: FineCalculator, notifier: Notifier):
        self.loans = loans
        self.fines = fines
        self.notifier = notifier

    def return_book(self, loan_id: int, today: date) -> ReturnReceipt:
        loan = self.loans.give_back(loan_id, today)
        days_late = self.fines.days_late(loan.due_date, today)
        fine = self.fines.fine(days_late)
        message = self.notifier.book_returned(loan.borrower_id, loan.book.title, fine)
        return ReturnReceipt(
            loan_id=loan.id, book_id=loan.book_id, days_late=days_late, fine=fine, message=message
        )
