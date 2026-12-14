class LibraryError(Exception):
    """A request the library understood and refused.

    Services raise these without touching HTTP. `main.py` is the only place
    that turns them into a response, using `status_code`.
    """

    status_code = 409


class NotFound(LibraryError):
    status_code = 404
