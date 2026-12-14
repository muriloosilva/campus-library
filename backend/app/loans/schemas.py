from datetime import date
from decimal import Decimal

from pydantic import BaseModel, ConfigDict


class LoanCreate(BaseModel):
    book_id: int
    borrower_id: int
    # A plain str on purpose: the accepted types live in rules.json, not in a second list here.
    borrower_type: str


class LoanOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    book_id: int
    borrower_id: int
    borrower_type: str
    due_date: date
    returned_on: date | None


class ReturnReceipt(BaseModel):
    loan_id: int
    book_id: int
    days_late: int
    fine: Decimal
    message: str


class OverdueLoan(BaseModel):
    loan_id: int
    title: str
    borrower_id: int
    borrower_type: str
    due_date: date
    days_late: int
    fine: Decimal
