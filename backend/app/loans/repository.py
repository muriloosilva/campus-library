from datetime import date

from sqlalchemy import func, select
from sqlalchemy.orm import Session, contains_eager

from ..books.models import Book
from .models import Loan


class LoanRepository:
    """Only sees books and loans of one owner's collection."""

    def __init__(self, db: Session, owner_id: int):
        self.db = db
        self.owner_id = owner_id

    def get_book(self, book_id: int) -> Book | None:
        return self.db.scalar(
            select(Book).where(Book.id == book_id, Book.owner_id == self.owner_id)
        )

    def get(self, loan_id: int) -> Loan | None:
        return self.db.scalar(
            select(Loan).join(Loan.book).where(Loan.id == loan_id, Book.owner_id == self.owner_id)
        )

    def count_active(self, borrower_id: int) -> int:
        return self.db.scalar(
            select(func.count(Loan.id))
            .join(Loan.book)
            .where(
                Loan.borrower_id == borrower_id,
                Loan.returned_on.is_(None),
                Book.owner_id == self.owner_id,
            )
        )

    def list_overdue(self, today: date) -> list[Loan]:
        query = (
            select(Loan)
            .join(Loan.book)
            .options(contains_eager(Loan.book))  # the title comes in the same query
            .where(
                Book.owner_id == self.owner_id,
                Loan.returned_on.is_(None),
                Loan.due_date < today,
            )
            .order_by(Loan.due_date, Loan.id)
        )
        return list(self.db.scalars(query))

    def open(self, book: Book, borrower_id: int, borrower_type: str, due_date: date) -> Loan:
        """Creates the loan and takes the book off the shelf in one transaction."""
        loan = Loan(
            book_id=book.id,
            borrower_id=borrower_id,
            borrower_type=borrower_type,
            due_date=due_date,
        )
        self.db.add(loan)
        book.available = False
        self.db.commit()
        return loan

    def close(self, loan: Loan, returned_on: date) -> None:
        """Closes the loan and puts the book back in one transaction."""
        loan.returned_on = returned_on
        loan.book.available = True
        self.db.commit()
