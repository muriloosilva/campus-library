"""Where the loan objects are put together. No other file picks an implementation."""

from datetime import date

from fastapi import Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..security import get_current_user
from ..users.models import User
from .fines import FineCalculator
from .notifier import Notifier
from .repository import LoanRepository
from .returns import ReturnFacade
from .service import LoanService


def get_today() -> date:
    """A dependency, so tests can choose the date."""
    return date.today()


def get_service(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
) -> LoanService:
    return LoanService(LoanRepository(db, user.id))


def get_fines() -> FineCalculator:
    return FineCalculator.from_file()


def get_returns(
    loans: LoanService = Depends(get_service), fines: FineCalculator = Depends(get_fines)
) -> ReturnFacade:
    return ReturnFacade(loans, fines, Notifier())
