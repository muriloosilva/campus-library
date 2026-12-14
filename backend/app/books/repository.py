from sqlalchemy import exists, select
from sqlalchemy.orm import Session

from ..loans.models import Loan
from .models import Book


class BookRepository:
    """Only sees the collection of one owner: a book of someone else does not exist here."""

    def __init__(self, db: Session, owner_id: int):
        self.db = db
        self.owner_id = owner_id

    def search(self, title: str | None = None, available: bool | None = None) -> list[Book]:
        query = select(Book).where(Book.owner_id == self.owner_id)
        if title:
            query = query.where(Book.title.icontains(title, autoescape=True))
        if available is not None:
            query = query.where(Book.available == available)
        return list(self.db.scalars(query.order_by(Book.title)))

    def get(self, book_id: int) -> Book | None:
        return self.db.scalar(
            select(Book).where(Book.id == book_id, Book.owner_id == self.owner_id)
        )

    def get_by_title(self, title: str) -> Book | None:
        return self.db.scalar(
            select(Book).where(Book.title == title, Book.owner_id == self.owner_id)
        )

    def has_loans(self, book_id: int) -> bool:
        return self.db.scalar(select(exists().where(Loan.book_id == book_id)))

    def add(self, title: str, year: int) -> Book:
        book = Book(title=title, year=year, owner_id=self.owner_id)
        self.db.add(book)
        self.db.commit()
        return book

    def update(self, book: Book, changes: dict) -> Book:
        for field, value in changes.items():
            setattr(book, field, value)
        self.db.commit()
        return book

    def delete(self, book: Book) -> None:
        self.db.delete(book)
        self.db.commit()
