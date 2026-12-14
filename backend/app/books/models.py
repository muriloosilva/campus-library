from sqlalchemy import ForeignKey, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from ..database import Base


class Book(Base):
    __tablename__ = "books"
    __table_args__ = (UniqueConstraint("owner_id", "title", name="uq_books_owner_title"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    title: Mapped[str] = mapped_column(String(120))
    year: Mapped[int]
    available: Mapped[bool] = mapped_column(default=True)
