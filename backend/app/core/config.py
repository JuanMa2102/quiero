"""Configuración central de la aplicación."""

from __future__ import annotations

import logging
import os
import secrets
from functools import lru_cache
from pathlib import Path

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

logger = logging.getLogger(__name__)


def _resolve_jwt_secret(app_env: str) -> str:
    """Resuelve la clave JWT evitando secretos fijos en el código fuente."""
    env_secret = os.getenv("JWT_SECRET_KEY", "").strip()
    if env_secret:
        if len(env_secret) < 32:
            raise RuntimeError("JWT_SECRET_KEY debe tener al menos 32 caracteres.")
        return env_secret

    if app_env == "production":
        raise RuntimeError(
            "JWT_SECRET_KEY es obligatorio en producción (al menos 32 caracteres)."
        )

    secret_file = Path("jwt_secret.txt")
    if secret_file.exists():
        file_secret = secret_file.read_text(encoding="utf-8").strip()
        if len(file_secret) >= 32:
            return file_secret

    logger.warning(
        "Generando secreto JWT efímero para entorno '%s'. "
        "No apto para múltiples instancias ni producción.",
        app_env,
    )
    return secrets.token_hex(32)


class Settings(BaseSettings):
    """Parámetros de ejecución cargados desde variables de entorno."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "development"
    app_name: str = "Vendo API"
    host: str = "127.0.0.1"
    port: int = 8000
    database_url: str = "sqlite:///./vendo_dev.db"
    access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = 30
    cors_origins: str = "http://localhost:3000,http://127.0.0.1:3000"
    invite_base_url: str = "https://vendo.app/invite"
    rate_limit_auth_per_minute: int = 20
    rate_limit_api_per_minute: int = 120
    jwt_secret_key: str = ""

    @field_validator("database_url")
    @classmethod
    def _use_psycopg_driver(cls, value: str) -> str:
        url = value.strip()
        scheme, separator, address = url.partition("://")
        if scheme in {"postgres", "postgresql"} and separator:
            return f"postgresql+psycopg://{address}"
        return url

    @field_validator("cors_origins", mode="before")
    @classmethod
    def _validate_cors_origins(cls, value: object) -> str:
        if isinstance(value, list):
            origins = [str(item).strip() for item in value if str(item).strip()]
        elif isinstance(value, str):
            origins = [item.strip() for item in value.split(",") if item.strip()]
        else:
            raise ValueError("CORS_ORIGINS inválido.")
        if "*" in origins:
            raise ValueError("No se permite '*' en CORS_ORIGINS.")
        return ",".join(origins)

    @property
    def cors_origin_list(self) -> list[str]:
        return [item.strip() for item in self.cors_origins.split(",") if item.strip()]

    def model_post_init(self, __context: object) -> None:
        if self.app_env == "production" and not self.database_url.startswith(
            "postgresql+psycopg://"
        ):
            raise ValueError("Configura DATABASE_URL con PostgreSQL en producción.")
        if not self.jwt_secret_key:
            self.jwt_secret_key = _resolve_jwt_secret(self.app_env)
        elif len(self.jwt_secret_key) < 32:
            raise ValueError("JWT_SECRET_KEY debe tener al menos 32 caracteres.")


@lru_cache
def get_settings() -> Settings:
    """Devuelve la instancia cacheada de configuración."""
    return Settings()

