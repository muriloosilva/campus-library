from typing import Annotated

from pydantic import AfterValidator, BaseModel, ConfigDict, Field


def _readable_title(title: str) -> str:
    title = title.strip()
    if len(title) < 2:
        raise ValueError("the title needs at least 2 characters")
    return title


def _plausible_year(year: int) -> int:
    if not 1450 <= year <= 2100:
        raise ValueError("the year must be between 1450 and 2100")
    return year


Title = Annotated[str, Field(max_length=120), AfterValidator(_readable_title)]
Year = Annotated[int, AfterValidator(_plausible_year)]


class BookCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: Title
    year: Year


class BookUpdate(BaseModel):
    """No `available` here: only a loan or a return changes it."""

    model_config = ConfigDict(extra="forbid")

    title: Title = None
    year: Year = None


class BookOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    year: int
    available: bool
