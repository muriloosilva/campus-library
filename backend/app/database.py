import os

from dotenv import load_dotenv
from sqlalchemy import create_engine, event
from sqlalchemy.orm import DeclarativeBase, sessionmaker

load_dotenv()

# No default on purpose: a missing variable must stop the app, not point it at the wrong database.
URL = os.environ["DATABASE_URL"]
IS_SQLITE = URL.startswith("sqlite")

engine = create_engine(URL, connect_args={"check_same_thread": False} if IS_SQLITE else {})
SessionLocal = sessionmaker(bind=engine, autoflush=False)

if IS_SQLITE:
    # SQLite ignores foreign keys unless asked; this makes it behave like PostgreSQL.
    @event.listens_for(engine, "connect")
    def enforce_foreign_keys(connection, _record):
        connection.execute("PRAGMA foreign_keys=ON")


class Base(DeclarativeBase):
    pass


def get_db():
    """One session per request, closed even when the request fails."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
