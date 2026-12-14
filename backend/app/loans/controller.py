from datetime import date

from fastapi import APIRouter, Depends

from .dependencies import get_fines, get_returns, get_service, get_today
from .fines import FineCalculator
from .returns import ReturnFacade
from .schemas import LoanCreate, LoanOut, OverdueLoan, ReturnReceipt
from .service import LoanService

router = APIRouter(prefix="/loans", tags=["Loans"])


@router.post("", response_model=LoanOut, status_code=201)
def lend_book(
    data: LoanCreate,
    service: LoanService = Depends(get_service),
    today: date = Depends(get_today),
):
    return service.lend(data.book_id, data.borrower_id, data.borrower_type, today)


@router.post("/{loan_id}/return", response_model=ReturnReceipt)
def return_book(
    loan_id: int,
    returns: ReturnFacade = Depends(get_returns),
    today: date = Depends(get_today),
):
    return returns.return_book(loan_id, today)


@router.get("/overdue", response_model=list[OverdueLoan])
def list_overdue(
    service: LoanService = Depends(get_service),
    fines: FineCalculator = Depends(get_fines),
    today: date = Depends(get_today),
):
    report = []
    for loan in service.overdue(today):
        days_late = fines.days_late(loan.due_date, today)
        report.append(
            OverdueLoan(
                loan_id=loan.id,
                title=loan.book.title,
                borrower_id=loan.borrower_id,
                borrower_type=loan.borrower_type,
                due_date=loan.due_date,
                days_late=days_late,
                fine=fines.fine(days_late),
            )
        )
    return report
