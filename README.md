# Campus Library

A small library system: people sign up, register books, lend them and take them
back, with loan rules that depend on who is borrowing.

It is the English version of the reference project I use in my Web Programming
and Object-Oriented Programming classes. It is small on purpose: the goal is to
show where each responsibility belongs, not to have many features.

![List of books in the web app](docs/books.jpg)

| Part | Built with |
| --- | --- |
| API | Python 3.12, FastAPI, SQLAlchemy 2, Alembic, JWT |
| Web app | Flutter |
| Database | PostgreSQL (SQLite for development and tests) |
| Delivery | Docker Compose, Caddy, GitHub Actions |

## Run it

With Docker:

```bash
cp .env.example .env
docker compose up --build
```

The app is at http://localhost and the API docs at http://localhost/api/docs.

Without Docker, using SQLite:

```bash
cd backend
cp .env.example .env
poetry install
poetry run alembic upgrade head
poetry run uvicorn app.main:app --reload
```

```bash
cd frontend
flutter run -d chrome --dart-define=API_URL=http://localhost:8000
```

## How the API is organized

Each feature (`users`, `books`, `loans`) has its own folder with the same layers:

```
controller   HTTP: routes, input and output formats
service      business rules; knows nothing about HTTP
repository   database queries
models       tables
```

Services raise domain errors such as "this book is already on loan". One handler
in [`main.py`](backend/app/main.py) turns them into HTTP responses.

The web app follows the same idea: `screens`, `services` and `repositories`.

## Design patterns, and why they are there

- **Strategy** in [`policies.py`](backend/app/loans/policies.py). Students,
  teachers, staff and visitors have different deadlines and limits. The service
  asks a policy and never checks the borrower type.
- **Factory Method** in the same file. Each policy builds itself from
  [`rules.json`](backend/app/loans/rules.json). A new borrower type with a plain
  deadline and limit needs a new JSON entry and no Python change.
- **Facade** in [`returns.py`](backend/app/loans/returns.py). Returning a book
  closes the loan, calculates the fine and notifies the borrower. The route makes
  a single call.
- **Repository** and **dependency injection**. Services receive their
  repositories, so the rules can be tested without a server.

## Details worth a look

- Two requests can try to lend the same book at the same moment. A partial unique
  index allows only one open loan per book, and the second request gets a `409`.
- Fines use `Decimal`, not floating point.
- A book that belongs to someone else answers `404`, so the API does not reveal
  that it exists.
- The teachers' summer break starts in December and ends in February. The rule
  handles the change of year.

## Tests

```bash
cd backend && poetry run pytest
cd frontend && flutter test
```

They cover the rules, the HTTP routes, the migrations and the screens. On GitHub
Actions, the full system also starts with Docker Compose and goes through a loan
on PostgreSQL.

## What it does not do

- Loans exist only in the API; the web app covers accounts and books.
- A borrower is just a number sent in the request, not a registered person.
- Return notices are written to the log. No e-mail is sent.
