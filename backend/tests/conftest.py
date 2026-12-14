import os

# Set before the app is imported, so the tests never use the developer's .env or database.
os.environ["DATABASE_URL"] = "sqlite://"
os.environ["SECRET_KEY"] = "a-key-used-only-by-the-automated-tests"

from datetime import date

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.loans.dependencies import get_today
from app.main import app

TODAY = date(2026, 9, 1)


class Clock:
    """The date the API sees. A test moves it to create a late return."""

    def __init__(self):
        self.today = TODAY


@pytest.fixture
def clock():
    return Clock()


@pytest.fixture
def session_factory():
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    event.listen(engine, "connect", lambda conn, _: conn.execute("PRAGMA foreign_keys=ON"))
    Base.metadata.create_all(engine)
    yield sessionmaker(bind=engine, autoflush=False)
    engine.dispose()


@pytest.fixture
def anonymous(session_factory, clock):
    """A client without a token, on an empty in-memory database."""

    def test_db():
        with session_factory() as db:
            yield db

    app.dependency_overrides[get_db] = test_db
    app.dependency_overrides[get_today] = lambda: clock.today
    yield TestClient(app)
    app.dependency_overrides.clear()


def sign_up(email: str) -> TestClient:
    """Registers a user, logs in and returns a client that sends the token."""
    client = TestClient(app)
    data = {"name": "Test User", "email": email, "password": "secret-123"}
    assert client.post("/users", json=data).status_code == 201
    response = client.post("/users/login", data={"username": email, "password": "secret-123"})
    client.headers["Authorization"] = f"Bearer {response.json()['access_token']}"
    return client


@pytest.fixture
def ana(anonymous):
    return sign_up("ana@example.com")


@pytest.fixture
def bruno(anonymous):
    return sign_up("bruno@example.com")
