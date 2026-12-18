"""quick_sale_sync

Revision ID: 0004_quick_sale_sync
Revises: 0003_payment_method
Create Date: 2026-12-05 20:10:00.000000
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa


revision = "0004_quick_sale_sync"
down_revision = "0003_payment_method"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "quick_sale_sections",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("company_id", sa.String(length=36), nullable=False),
        sa.Column("store_id", sa.String(length=36), nullable=False),
        sa.Column("name", sa.String(length=60), nullable=False),
        sa.Column("icon_emoji", sa.String(length=32), nullable=True),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["company_id"], ["companies.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["store_id"], ["stores.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_quick_sale_sections_company_store",
        "quick_sale_sections",
        ["company_id", "store_id"],
        unique=False,
    )
    op.create_index(
        "uq_quick_sale_sections_store_name_active",
        "quick_sale_sections",
        ["store_id", "name"],
        unique=True,
        sqlite_where=sa.text("deleted_at IS NULL"),
        postgresql_where=sa.text("deleted_at IS NULL"),
    )

    op.create_table(
        "quick_sale_products",
        sa.Column("product_id", sa.String(length=36), nullable=False),
        sa.Column("company_id", sa.String(length=36), nullable=False),
        sa.Column("store_id", sa.String(length=36), nullable=False),
        sa.Column("section_id", sa.String(length=36), nullable=True),
        sa.Column("is_quick_sale", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["company_id"], ["companies.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["product_id"], ["products.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["section_id"], ["quick_sale_sections.id"], ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["store_id"], ["stores.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("product_id"),
    )
    op.create_index(
        "ix_quick_sale_products_company_store",
        "quick_sale_products",
        ["company_id", "store_id"],
        unique=False,
    )

    op.create_table(
        "quick_sale_user_favorites",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("company_id", sa.String(length=36), nullable=False),
        sa.Column("store_id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("product_id", sa.String(length=36), nullable=False),
        sa.Column("is_favorite", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("applied_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("last_applied_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("favorited_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["company_id"], ["companies.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["product_id"], ["products.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["store_id"], ["stores.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint(
            "store_id",
            "user_id",
            "product_id",
            name="uq_quick_sale_fav_store_user_product",
        ),
    )
    op.create_index(
        "ix_quick_sale_fav_user_store",
        "quick_sale_user_favorites",
        ["company_id", "store_id", "user_id"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index("ix_quick_sale_fav_user_store", table_name="quick_sale_user_favorites")
    op.drop_table("quick_sale_user_favorites")
    op.drop_index("ix_quick_sale_products_company_store", table_name="quick_sale_products")
    op.drop_table("quick_sale_products")
    op.drop_index(
        "uq_quick_sale_sections_store_name_active", table_name="quick_sale_sections"
    )
    op.drop_index("ix_quick_sale_sections_company_store", table_name="quick_sale_sections")
    op.drop_table("quick_sale_sections")
