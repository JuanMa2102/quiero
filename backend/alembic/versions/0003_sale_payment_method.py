"""sale_payment_method

Revision ID: 0003_payment_method
Revises: 0002_barcode
Create Date: 2026-12-05 16:30:00.000000
"""

from __future__ import annotations

from alembic import op
import sqlalchemy as sa


revision = "0003_payment_method"
down_revision = "0002_barcode"
branch_labels = None
depends_on = None


def upgrade() -> None:
    with op.batch_alter_table("sales", schema=None) as batch_op:
        batch_op.add_column(
            sa.Column(
                "payment_method",
                sa.String(length=24),
                server_default="cash",
                nullable=False,
            )
        )


def downgrade() -> None:
    with op.batch_alter_table("sales", schema=None) as batch_op:
        batch_op.drop_column("payment_method")
