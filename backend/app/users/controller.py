from fastapi import APIRouter, Depends
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session

from ..database import get_db
from ..security import create_token, get_current_user
from .models import User
from .repository import UserRepository
from .schemas import Token, UserCreate, UserOut
from .service import UserService

router = APIRouter(prefix="/users", tags=["Users"])


def get_service(db: Session = Depends(get_db)) -> UserService:
    return UserService(UserRepository(db))


@router.post("", response_model=UserOut, status_code=201)
def register(data: UserCreate, service: UserService = Depends(get_service)):
    return service.register(data.name, data.email, data.password)


@router.post("/login", response_model=Token)
def login(
    form: OAuth2PasswordRequestForm = Depends(),
    service: UserService = Depends(get_service),
):
    user = service.authenticate(form.username, form.password)  # OAuth2 calls it "username"
    return Token(access_token=create_token(user.id))


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    return user
