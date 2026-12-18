"""Rutas de consulta de ventas sincronizadas por tienda."""

from __future__ import annotations

from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import AuthContext, get_auth_context, require_store_access
from app.db.session import get_db
from app.models.pos import Sale
from app.schemas.sales import SaleResponse
from app.services import sales_service
from app.services.auth_service import ensure_utc

router = APIRouter(prefix="/api/v1/stores/{store_id}/sales", tags=["sales"])


@router.get("", response_model=list[SaleResponse])
def list_store_sales(
    store_id: str,
    limit: int = Query(default=200, ge=1, le=500),
    since: datetime | None = Query(default=None),
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> list[SaleResponse]:
    """Lista las ventas sincronizadas de la tienda, opcionalmente filtradas por `since`."""
    store = require_store_access(store_id, ctx, db)
    stmt = select(Sale).where(
        Sale.company_id == ctx.company.id, Sale.store_id == store.id
    )
    if since is not None:
        stmt = stmt.where(Sale.synced_at >= ensure_utc(since))
    rows = list(
        db.scalars(
            stmt.order_by(Sale.created_at.desc()).limit(limit)
        )
    )
    return sales_service.serialize_sales(db, rows)


@router.get("/{sale_id}", response_model=SaleResponse)
def get_store_sale(
    store_id: str,
    sale_id: str,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> SaleResponse:
    """Devuelve el detalle de una venta de la tienda."""
    store = require_store_access(store_id, ctx, db)
    sale = db.scalar(
        select(Sale).where(
            Sale.id == sale_id,
            Sale.company_id == ctx.company.id,
            Sale.store_id == store.id,
        )
    )
    if sale is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Venta no encontrada en la tienda.",
        )
    return sales_service.serialize_sale(db, sale)

