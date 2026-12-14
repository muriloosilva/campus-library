import pytest

EMMA = {"title": "Emma", "year": 1815}


def titles(response):
    return [book["title"] for book in response.json()]


def test_create_and_read(ana):
    created = ana.post("/books", json=EMMA)
    assert created.status_code == 201
    assert created.json() == {"id": 1, "title": "Emma", "year": 1815, "available": True}
    assert ana.get("/books/1").json() == created.json()


def test_a_new_user_starts_with_an_empty_list(ana):
    assert ana.get("/books").json() == []


def test_list_is_sorted_and_filtered(ana):
    for title in ["Persuasion", "Emma", "100% Wool"]:
        ana.post("/books", json={"title": title, "year": 1900})
    ana.post("/loans", json={"book_id": 1, "borrower_id": 10, "borrower_type": "student"})

    assert titles(ana.get("/books")) == ["100% Wool", "Emma", "Persuasion"]
    assert titles(ana.get("/books", params={"title": "EMM"})) == ["Emma"]
    assert titles(ana.get("/books", params={"title": "%"})) == ["100% Wool"]
    assert titles(ana.get("/books", params={"available": False})) == ["Persuasion"]
    assert titles(ana.get("/books", params={"title": "persuasion", "available": True})) == []


@pytest.mark.parametrize(
    "change", [{"title": " a "}, {"title": "x" * 121}, {"year": 1449}, {"year": 2101}, {"id": 5}]
)
def test_invalid_book(ana, change):
    assert ana.post("/books", json=EMMA | change).status_code == 422


def test_title_is_trimmed_and_unique(ana):
    assert ana.post("/books", json=EMMA | {"title": "  Emma "}).json()["title"] == "Emma"
    assert ana.post("/books", json=EMMA).status_code == 409


def test_update_only_what_was_sent(ana):
    ana.post("/books", json=EMMA)
    response = ana.patch("/books/1", json={"year": 1816})
    assert response.json() == {"id": 1, "title": "Emma", "year": 1816, "available": True}


def test_update_can_keep_the_title_but_not_take_another(ana):
    ana.post("/books", json=EMMA)
    ana.post("/books", json={"title": "Persuasion", "year": 1817})
    assert ana.patch("/books/1", json={"title": "Emma"}).status_code == 200
    assert ana.patch("/books/1", json={"title": "Persuasion"}).status_code == 409


@pytest.mark.parametrize("change", [{"available": False}, {"title": None}, {"year": 1}])
def test_invalid_update(ana, change):
    ana.post("/books", json=EMMA)
    assert ana.patch("/books/1", json=change).status_code == 422
    assert ana.get("/books/1").json()["available"] is True


def test_delete(ana):
    ana.post("/books", json=EMMA)
    assert ana.delete("/books/1").status_code == 204
    assert ana.get("/books/1").status_code == 404


def test_a_book_with_loans_is_kept(ana):
    ana.post("/books", json=EMMA)
    ana.post("/loans", json={"book_id": 1, "borrower_id": 10, "borrower_type": "student"})
    assert ana.delete("/books/1").status_code == 409
    ana.post("/loans/1/return")
    assert ana.delete("/books/1").status_code == 409
    assert ana.get("/books/1").status_code == 200


def test_someone_elses_book_does_not_exist(ana, bruno):
    ana.post("/books", json=EMMA)

    assert bruno.get("/books").json() == []
    assert bruno.get("/books/1").status_code == 404
    assert bruno.patch("/books/1", json={"year": 2000}).status_code == 404
    assert bruno.delete("/books/1").status_code == 404
    assert ana.get("/books/1").json()["year"] == 1815


def test_two_owners_may_have_the_same_title(ana, bruno):
    assert ana.post("/books", json=EMMA).status_code == 201
    assert bruno.post("/books", json=EMMA).status_code == 201
