from ..errors import LibraryError


class EmailAlreadyRegistered(LibraryError):
    pass


class InvalidCredentials(LibraryError):
    """The message never says which part was wrong: that would confirm the e-mail exists."""

    status_code = 401
