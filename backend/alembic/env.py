from logging.config import fileConfig

# Importing the models registers the tables that autogenerate compares with the database.
import app.books.models  # noqa: F401
import app.loans.models  # noqa: F401
import app.users.models  # noqa: F401
from alembic import context
from app.database import URL, Base, engine

if context.config.config_file_name is not None:
    fileConfig(context.config.config_file_name, disable_existing_loggers=False)

# SQLite can hardly alter a table; batch mode recreates it, so the same migration runs on both.
OPTIONS = {"target_metadata": Base.metadata, "render_as_batch": True}

if context.is_offline_mode():
    context.configure(url=URL, literal_binds=True, **OPTIONS)
    with context.begin_transaction():
        context.run_migrations()
else:
    with engine.connect() as connection:
        context.configure(connection=connection, **OPTIONS)
        with context.begin_transaction():
            context.run_migrations()
