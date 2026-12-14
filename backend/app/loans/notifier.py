import logging
from decimal import Decimal

logger = logging.getLogger("uvicorn.error")


class Notifier:
    """Tells the borrower about a return. Today it only logs; e-mail would go here."""

    def book_returned(self, borrower_id: int, title: str, fine: Decimal) -> str:
        message = f"{title} was returned."
        if fine > 0:
            message += f" Fine: {fine:.2f}."
        logger.info("notice to borrower %s: %s", borrower_id, message)
        return message
