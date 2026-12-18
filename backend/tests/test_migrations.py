"""Pruebas de migraciones versionadas con Alembic."""

from __future__ import annotations

from pathlib import Path

from alembic import command
from alembic.config import Config
from sqlalchemy import create_engine, inspect


def test_alembic_upgrade_and_downgrade(tmp_path: Path) -> None:
    """Verifica que upgrade head crea todas las tablas y downgrade base limpia."""
    db_file = tmp_path / "mig_check.db"
    db_url = f"sqlite:///{db_file}"

    alembic_cfg = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
    alembic_cfg.set_main_option(
        "script_location", str(Path(__file__).resolve().parents[1] / "alembic")
    )
    alembic_cfg.set_main_option("sqlalchemy.url", db_url)

    command.upgrade(alembic_cfg, "head")
    engine = create_engine(db_url)
    tables_after_up = set(inspect(engine).get_table_names())
    expected_tables = {
        "companies",
        "stores",
        "users",
        "company_memberships",
        "store_memberships",
        "invitations",
        "refresh_sessions",
        "password_reset_tokens",
        "categories",
        "products",
        "sales",
        "sale_items",
        "stock_movements",
        "sale_notes",
        "sync_operations",
        "quick_sale_sections",
        "quick_sale_products",
        "quick_sale_user_favorites",
    }
    assert expected_tables.issubset(tables_after_up)
    sale_columns = {col["name"] for col in inspect(engine).get_columns("sales")}
    assert "payment_method" in sale_columns

    command.downgrade(alembic_cfg, "base")
    tables_after_down = set(inspect(engine).get_table_names())
    assert expected_tables.isdisjoint(tables_after_down)
    engine.dispose()

