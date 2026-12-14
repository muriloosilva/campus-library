from .. import security
from .errors import EmailAlreadyRegistered, InvalidCredentials
from .models import User
from .repository import UserRepository


class UserService:
    def __init__(self, repository: UserRepository):
        self.repository = repository

    def register(self, name: str, email: str, password: str) -> User:
        if self.repository.get_by_email(email):
            raise EmailAlreadyRegistered(f"There is already an account for {email}")
        password_hash = security.hash_password(password)
        return self.repository.add(User(name=name, email=email, password_hash=password_hash))

    def authenticate(self, email: str, password: str) -> User:
        user = self.repository.get_by_email(email.lower())
        if user is None or not security.verify_password(password, user.password_hash):
            raise InvalidCredentials("Incorrect e-mail or password")
        return user
