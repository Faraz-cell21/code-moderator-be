from pydantic import SecretStr
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_db_password: SecretStr
    redis_url: str = "redis://redis:6379/0"
