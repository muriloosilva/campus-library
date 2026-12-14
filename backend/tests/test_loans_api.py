from datetime import date

import pytest
from sqlalchemy.exc import IntegrityError

from app.loans.models import Loan


def add_books(client, *names):
    return [client.post("/books", json={"title": n, "year": 2000}).json()["id"] for n in names]


def lend(client, book_id, borrower_id=10, borrower_type="student"):
    data = {"book_id": book_id, "borrower_id": borrower_id, "borrower_type": borrower_type}
    return client.post("/loans", json=data)


def test_lend_takes_the_book_off_the_shelf(ana):
    [book] = add_books(ana, "Emma")
    response = lend(ana, book)
    assert response.status_code == 201
    assert response.json() == {
        "id": 1,
        "book_id": book,
        "borrower_id": 10,
        "borrower_type": "student",
        "due_date": "2026-09-15",
        "returned_on": None,
    }
    assert ana.get(f"/books/{book}").json()["available"] is False


def test_refused_loans(ana):
    [book] = add_books(ana, "Emma")
    assert lend(ana, 99).status_code == 404
    unknown_type = lend(ana, book, borrower_type="alien")
    assert unknown_type.status_code == 422
    assert "alien" in unknown_type.json()["detail"]
    lend(ana, book)
    assert lend(ana, book, borrower_id=11).status_code == 409


def test_limit_frees_up_after_a_return(ana):
    first, second = add_books(ana, "Emma", "Persuasion")
    assert lend(ana, first, borrower_type="visitor").status_code == 201
    assert lend(ana, second, borrower_type="visitor").status_code == 409
    ana.post("/loans/1/return")
    assert lend(ana, second, borrower_type="visitor").status_code == 201


def test_limit_counts_only_this_collection(ana, bruno):
    """Borrower 10 of one owner is not borrower 10 of another."""
    lend(ana, add_books(ana, "Emma")[0], borrower_type="visitor")
    assert lend(bruno, add_books(bruno, "Emma")[0], borrower_type="visitor").status_code == 201


def test_return_on_time(ana, clock):
    [book] = add_books(ana, "Emma")
    lend(ana, book)
    clock.today = date(2026, 9, 15)
    assert ana.post("/loans/1/return").json() == {
        "loan_id": 1,
        "book_id": book,
        "days_late": 0,
        "fine": "0.00",
        "message": "Emma was returned.",
    }
    assert ana.get(f"/books/{book}").json()["available"] is True


def test_late_return_is_fined(ana, clock):
    lend(ana, add_books(ana, "Emma")[0])
    clock.today = date(2026, 9, 18)
    receipt = ana.post("/loans/1/return").json()
    assert (receipt["days_late"], receipt["fine"]) == (3, "7.50")
    assert receipt["message"] == "Emma was returned. Fine: 7.50."


def test_refused_returns(ana, bruno):
    lend(ana, add_books(ana, "Emma")[0])
    assert ana.post("/loans/99/return").status_code == 404
    assert bruno.post("/loans/1/return").status_code == 404
    assert ana.post("/loans/1/return").status_code == 200
    assert ana.post("/loans/1/return").status_code == 409


def test_nobody_lends_someone_elses_book(ana, bruno):
    [book] = add_books(ana, "Emma")
    assert lend(bruno, book).status_code == 404


def test_overdue_report(ana, bruno, clock):
    emma, persuasion, dune = add_books(ana, "Emma", "Persuasion", "Dune")
    lend(ana, emma, borrower_type="student")  # due on 15 Sep
    lend(ana, persuasion, borrower_id=11, borrower_type="visitor")  # due on 8 Sep
    lend(ana, dune, borrower_id=12, borrower_type="visitor")
    ana.post("/loans/3/return")

    clock.today = date(2026, 9, 15)
    assert ana.get("/loans/overdue").json() == [
        {
            "loan_id": 2,
            "title": "Persuasion",
            "borrower_id": 11,
            "borrower_type": "visitor",
            "due_date": "2026-09-08",
            "days_late": 7,
            "fine": "17.50",
        }
    ]
    assert bruno.get("/loans/overdue").json() == []

    clock.today = date(2026, 9, 16)
    assert [loan["title"] for loan in ana.get("/loans/overdue").json()] == ["Persuasion", "Emma"]


def test_the_database_allows_one_active_loan_per_book(ana, session_factory):
    """Two requests at the same time both see the book available. The index stops the second."""
    [book] = add_books(ana, "Emma")
    lend(ana, book)
    with session_factory() as db:
        db.add(Loan(book_id=book, borrower_id=11, borrower_type="staff", due_date=date(2026, 9, 9)))
        with pytest.raises(IntegrityError):
            db.commit()
