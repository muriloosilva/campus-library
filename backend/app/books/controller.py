from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..security import get_current_user
from ..users.models import User
from .repository import BookRepository
from .schemas import BookCreate, BookOut, BookUpdate
from .service import BookService

router = APIRouter(prefix="/books", tags=["Books"])


def get_service(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> BookService:
    return BookService(BookRepository(db, user.id))


@router.get("", response_model=list[BookOut])
def list_books(
    title: str | None = None,
    available: bool | None = None,
    service: BookService = Depends(get_service),
):
    return service.search(title, available)


@router.post("", response_model=BookOut, status_code=201)
def create_book(data: BookCreate, service: BookService = Depends(get_service)):
    return service.create(data.title, data.year)


@router.get("/{book_id}", response_model=BookOut)
def get_book(book_id: int, service: BookService = Depends(get_service)):
    return service.get(book_id)


@router.patch("/{book_id}", response_model=BookOut)
def update_book(book_id: int, data: BookUpdate, service: BookService = Depends(get_service)):
    return service.update(book_id, data.model_dump(exclude_unset=True))


@router.delete("/{book_id}", status_code=204)
def delete_book(book_id: int, service: BookService = Depends(get_service)):
    service.delete(book_id)
