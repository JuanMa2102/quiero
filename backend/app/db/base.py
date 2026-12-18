"""Base declarativa y helpers de tipos/tiempos para SQLAlchemy 2."""

from __future__ import annotations

import uuid
from datetime import datetime, timezone

from sqlalchemy.orm import DeclarativeBase


def utc_now() -> datetime:
    """Devuelve la fecha/hora actual en UTC."""
    return datetime.now(timezone.utc)


def new_uuid() -> str:
    """Genera un UUID v4 como texto."""
    return str(uuid.uuid4())


class Base(DeclarativeBase):
    """Clase base para todos los modelos ORM."""

