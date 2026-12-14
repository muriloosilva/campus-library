from ..errors import LibraryError, NotFound


class LoanNotFound(NotFound):
    pass


class BookUnavailable(LibraryError):
    pass


class LoanLimitReached(LibraryError):
    pass


class LoanAlreadyReturned(LibraryError):
    pass


class UnknownBorrowerType(LibraryError):
    status_code = 422
