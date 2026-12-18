"""Endpoint de salud del servicio."""

from __future__ import annotations

from fastapi import APIRouter, HTTPException
from sqlalchemy import select
from sqlalchemy.exc import SQLAlchemyError

from app.db.session import get_engine

router = APIRouter(tags=["health"])


@router.get("/health")
def health_check() -> dict[str, str]:
    """Verifica que la API está operativa."""
    return {"status": "ok"}


@router.get("/ready")
def readiness_check() -> dict[str, str]:
    """Verifica la conexión a la base configurada para esta instancia."""
    try:
        with get_engine().connect() as connection:
            connection.execute(select(1))
    except SQLAlchemyError as exc:
        raise HTTPException(status_code=503, detail="Base de datos no disponible.") from exc
    return {"status": "ok"}

