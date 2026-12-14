from ..errors import LibraryError, NotFound


class BookNotFound(NotFound):
    pass


class TitleAlreadyRegistered(LibraryError):
    pass


class BookInUse(LibraryError):
    """The book is on loan, or has a loan history that must be kept."""
