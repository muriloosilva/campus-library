from datetime import timedelta

import jwt
import pytest

from app import security

ANA = {"name": "Ana", "email": "ana@example.com", "password": "secret-123"}


def login(client, email, password):
    return client.post("/users/login", data={"username": email, "password": password})


def test_register_never_returns_the_password(anonymous):
    response = anonymous.post("/users", json=ANA)
    assert response.status_code == 201
    assert response.json() == {"id": 1, "name": "Ana", "email": "ana@example.com"}


def test_password_is_stored_as_a_hash():
    password_hash = security.hash_password("secret-123")
    assert "secret-123" not in password_hash
    assert security.verify_password("secret-123", password_hash)
    assert not security.verify_password("another", password_hash)


def test_email_is_unique_and_ignores_case(anonymous):
    anonymous.post("/users", json=ANA)
    response = anonymous.post("/users", json=ANA | {"email": "ANA@example.com"})
    assert response.status_code == 409
    assert "ana@example.com" in response.json()["detail"]


@pytest.mark.parametrize(
    "change",
    [{"name": "A"}, {"email": "not-an-email"}, {"password": "short"}, {"password": "é" * 40}],
)
def test_invalid_registration(anonymous, change):
    assert anonymous.post("/users", json=ANA | change).status_code == 422


def test_login_gives_a_token_that_works(anonymous):
    anonymous.post("/users", json=ANA)
    response = login(anonymous, "Ana@example.com", "secret-123")
    assert response.status_code == 200
    assert response.json()["token_type"] == "bearer"

    headers = {"Authorization": f"Bearer {response.json()['access_token']}"}
    assert anonymous.get("/users/me", headers=headers).json()["email"] == "ana@example.com"


def test_wrong_password_and_unknown_email_get_the_same_answer(anonymous):
    anonymous.post("/users", json=ANA)
    wrong_password = login(anonymous, "ana@example.com", "wrong-password")
    unknown_email = login(anonymous, "nobody@example.com", "secret-123")
    assert wrong_password.status_code == unknown_email.status_code == 401
    assert wrong_password.json() == unknown_email.json()


@pytest.mark.parametrize(
    ("method", "path"),
    [
        ("GET", "/users/me"),
        ("GET", "/books"),
        ("POST", "/books"),
        ("GET", "/books/1"),
        ("PATCH", "/books/1"),
        ("DELETE", "/books/1"),
        ("POST", "/loans"),
        ("POST", "/loans/1/return"),
        ("GET", "/loans/overdue"),
    ],
)
def test_every_route_with_data_needs_a_token(anonymous, method, path):
    response = anonymous.request(method, path, json={})
    assert response.status_code == 401
    assert response.headers["WWW-Authenticate"] == "Bearer"


def test_refused_tokens(ana, anonymous, monkeypatch):
    def status(token):
        headers = {"Authorization": f"Bearer {token}"}
        return anonymous.get("/users/me", headers=headers).status_code

    assert status("not-a-token") == 401
    forged = jwt.encode({"sub": "1"}, "another-key-with-more-than-32-characters", algorithm="HS256")
    assert status(forged) == 401
    assert status(security.create_token(999)) == 401

    monkeypatch.setattr(security, "TOKEN_LIFETIME", timedelta(minutes=-1))
    assert status(security.create_token(1)) == 401


def test_health_is_public(anonymous):
    assert anonymous.get("/health").json() == {"status": "ok"}
