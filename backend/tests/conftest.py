"""Fixtures compartidas para pruebas del backend Vendo."""

from __future__ import annotations

from collections.abc import Generator
from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.core.rate_limit import rate_limiter
from app.db.session import reset_engine
from app.main import create_app


@pytest.fixture()
def client(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> Generator[TestClient, None, None]:
    """Levanta una base SQLite migrada con Alembic y un TestClient aislado."""
    db_file = tmp_path / "test_vendo.db"
    db_url = f"sqlite:///{db_file}"

    monkeypatch.setenv("APP_ENV", "test")
    monkeypatch.setenv("DATABASE_URL", db_url)
    monkeypatch.setenv("JWT_SECRET_KEY", "test-secret-key-with-more-than-32-chars!!")
    monkeypatch.setenv("RATE_LIMIT_AUTH_PER_MINUTE", "100")
    monkeypatch.setenv("RATE_LIMIT_API_PER_MINUTE", "300")

    get_settings.cache_clear()
    reset_engine()
    rate_limiter.reset()

    alembic_cfg = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
    alembic_cfg.set_main_option(
        "script_location", str(Path(__file__).resolve().parents[1] / "alembic")
    )
    alembic_cfg.set_main_option("sqlalchemy.url", db_url)
    command.upgrade(alembic_cfg, "head")

    app = create_app()
    with TestClient(app) as test_client:
        yield test_client

    reset_engine()
    get_settings.cache_clear()

