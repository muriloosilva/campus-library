from datetime import date

from sqlalchemy import ForeignKey, Index, String, text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from ..books.models import Book
from ..database import Base

_ACTIVE = text("returned_on IS NULL")


class Loan(Base):
    __tablename__ = "loans"
    __table_args__ = (
        # The service checks availability first, but two requests can pass that
        # check together. This index lets a book have only one active loan.
        Index(
            "uq_loans_active_book",
            "book_id",
            unique=True,
            sqlite_where=_ACTIVE,
            postgresql_where=_ACTIVE,
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    book_id: Mapped[int] = mapped_column(ForeignKey("books.id"))
    borrower_id: Mapped[int] = mapped_column(index=True)
    borrower_type: Mapped[str] = mapped_column(String(20))
    due_date: Mapped[date]
    returned_on: Mapped[date | None]

    book: Mapped[Book] = relationship()

    @property
    def active(self) -> bool:
        return self.returned_on is None
