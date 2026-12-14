from .errors import BookInUse, BookNotFound, TitleAlreadyRegistered
from .models import Book
from .repository import BookRepository


class BookService:
    def __init__(self, repository: BookRepository):
        self.repository = repository

    def search(self, title: str | None = None, available: bool | None = None) -> list[Book]:
        return self.repository.search(title, available)

    def get(self, book_id: int) -> Book:
        book = self.repository.get(book_id)
        if book is None:
            raise BookNotFound(f"Book {book_id} is not in your collection")
        return book

    def create(self, title: str, year: int) -> Book:
        self._require_new_title(title)
        return self.repository.add(title, year)

    def update(self, book_id: int, changes: dict) -> Book:
        book = self.get(book_id)
        new_title = changes.get("title", book.title)
        if new_title != book.title:
            self._require_new_title(new_title)
        return self.repository.update(book, changes)

    def delete(self, book_id: int) -> None:
        book = self.get(book_id)
        if not book.available:
            raise BookInUse(f"Book {book_id} is on loan")
        if self.repository.has_loans(book_id):
            raise BookInUse(f"Book {book_id} has a loan history and cannot be deleted")
        self.repository.delete(book)

    def _require_new_title(self, title: str) -> None:
        if self.repository.get_by_title(title):
            raise TitleAlreadyRegistered(f"There is already a book called {title}")
