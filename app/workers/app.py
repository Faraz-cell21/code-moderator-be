from celery import Celery

from app.core.config import Settings

celery_app = Celery("moderator", broker=Settings().redis_url)
celery_app.conf.update(
    accept_content=["json"],
    task_serializer="json",
    task_ignore_result=True,
    worker_prefetch_multiplier=1,
    enable_utc=True,
)
