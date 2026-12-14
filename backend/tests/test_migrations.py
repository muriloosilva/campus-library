"""The other tests create the tables from the models; this one proves the migrations match them."""

import os
import subprocess
import sys
from pathlib import Path

BACKEND = Path(__file__).parents[1]


def test_migrations_build_the_same_tables_as_the_models(tmp_path):
    database = (tmp_path / "library.db").as_posix()
    environment = os.environ | {"DATABASE_URL": f"sqlite:///{database}"}

    # "check" fails when the models have something the migrations do not.
    for command in (["upgrade", "head"], ["check"], ["downgrade", "base"]):
        result = subprocess.run(
            [sys.executable, "-m", "alembic", *command],
            cwd=BACKEND,
            env=environment,
            capture_output=True,
            text=True,
        )
        assert result.returncode == 0, result.stderr
