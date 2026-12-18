"""Punto de entrada FastAPI de Vendo."""

from __future__ import annotations

import logging

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy.exc import SQLAlchemyError

from app.api.routes import auth, catalog, companies, health, invitations, sales, sync
from app.core.config import get_settings
from app.core.middleware import SecurityHeadersAndRateLimitMiddleware

logger = logging.getLogger(__name__)


def create_app() -> FastAPI:
    """Construye y configura la instancia FastAPI."""
    settings = get_settings()
    app = FastAPI(
        title=settings.app_name,
        version="0.1.0",
        docs_url="/docs" if settings.app_env != "production" else None,
        redoc_url="/redoc" if settings.app_env != "production" else None,
    )

    app.add_middleware(SecurityHeadersAndRateLimitMiddleware)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=False,
        allow_methods=["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type"],
    )

    @app.exception_handler(SQLAlchemyError)
    async def _sqlalchemy_exception_handler(
        _request: Request, _exc: SQLAlchemyError
    ) -> JSONResponse:
        logger.exception("Error de base de datos no expuesto al cliente.")
        return JSONResponse(
            status_code=500,
            content={"detail": "Error interno al procesar la operación."},
        )

    app.include_router(health.router)
    app.include_router(auth.router)
    app.include_router(companies.router)
    app.include_router(invitations.router)
    app.include_router(catalog.router)
    app.include_router(sales.router)
    app.include_router(sync.router)
    return app


app = create_app()

