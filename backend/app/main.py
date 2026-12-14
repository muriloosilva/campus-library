import os

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError

from .books.controller import router as books_router
from .errors import LibraryError
from .loans.controller import router as loans_router
from .users.controller import router as users_router

app = FastAPI(title="Campus Library", version="1.0.0")

# The web app is served from another origin. Any local port is accepted for
# development; the deployed address comes from the environment.
app.add_middleware(
    CORSMiddleware,
    allow_origins=[origin for origin in [os.getenv("WEB_ORIGIN")] if origin],
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(users_router)
app.include_router(books_router)
app.include_router(loans_router)


@app.get("/health", tags=["Health"])
def health():
    return {"status": "ok"}


@app.exception_handler(LibraryError)
def refuse(_request: Request, error: LibraryError):
    headers = {"WWW-Authenticate": "Bearer"} if error.status_code == 401 else None
    return JSONResponse({"detail": str(error)}, status_code=error.status_code, headers=headers)


@app.exception_handler(IntegrityError)
def refuse_conflict(_request: Request, _error: IntegrityError):
    """Two requests passed the same check at once and the database stopped the second one."""
    return JSONResponse({"detail": "Conflict with another request, try again"}, status_code=409)
