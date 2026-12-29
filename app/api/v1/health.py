import psycopg
from fastapi import APIRouter, Response
from redis import Redis
from redis.exceptions import RedisError

from app.core.config import Settings
from app.schemas.health import Health

router = APIRouter(prefix="/health", tags=["health"])


@router.get("/live")
def live() -> Health:
    return Health(status="ok")


@router.get("/ready", responses={503: {"model": Health}})
def ready(response: Response) -> Health:
    settings = Settings()
    try:
        with psycopg.connect(
            host="db",
            dbname="moderator",
            user="moderator",
            password=settings.app_db_password.get_secret_value(),
            connect_timeout=2,
            options="-c statement_timeout=1000",
        ) as db:
            db.execute("SELECT '[1]'::vector")
        with Redis.from_url(
            settings.redis_url, socket_timeout=1, socket_connect_timeout=1
        ) as cache:
            cache.ping()
    except (psycopg.Error, RedisError):
        response.status_code = 503
        return Health(status="unavailable")
    return Health(status="ok")
