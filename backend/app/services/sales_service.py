"""Reglas de negocio y sincronización idempotente de ventas offline."""

from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.db.base import new_uuid, utc_now
from app.models.pos import Product, Sale, SaleItem, SaleNote, StockMovement
from app.models.user import User
from app.schemas.sales import (
    SaleCreateRequest, SaleHistoryRequest, SaleItemResponse, SaleNoteResponse, SaleResponse,
)
from app.services.auth_service import ensure_utc
from app.services.catalog_service import CatalogError


class SaleError(CatalogError):
    """Error de regla de negocio en ventas."""


def compute_line_subtotal_cents(
    *, unit_price_cents: int, quantity: int, quantity_scale: int
) -> int:
    """Calcula el subtotal en centavos con redondeo aritmético half-up."""
    if quantity <= 0:
        raise SaleError("La cantidad debe ser mayor a cero.")
    if quantity_scale < 1:
        raise SaleError("La escala de cantidad debe ser al menos 1.")
    if unit_price_cents < 0:
        raise SaleError("El precio unitario no puede ser negativo.")
    return (unit_price_cents * quantity + (quantity_scale // 2)) // quantity_scale


def _display_user_name(user: User | None) -> str | None:
    if user is None:
        return None
    full_name = (user.full_name or "").strip()
    if full_name:
        return full_name
    username = (user.username or "").strip()
    return username or None


def serialize_sale(
    db: Session,
    sale: Sale,
    *,
    user_names_by_id: dict[str, str] | None = None,
) -> SaleResponse:
    """Serializa una venta junto con sus partidas históricas."""
    items = list(
        db.scalars(
            select(SaleItem)
            .where(
                SaleItem.company_id == sale.company_id,
                SaleItem.store_id == sale.store_id,
                SaleItem.sale_id == sale.id,
            )
            .order_by(SaleItem.id.asc())
        )
    )
    resp = SaleResponse.model_validate(sale)
    if user_names_by_id is not None:
        resp.created_by_user_name = user_names_by_id.get(sale.created_by_user_id)
    else:
        resp.created_by_user_name = _display_user_name(
            db.get(User, sale.created_by_user_id)
        )
    resp.items = [SaleItemResponse.model_validate(item) for item in items]
    notes = db.scalars(
        select(SaleNote).where(
            SaleNote.sale_id == sale.id,
            SaleNote.company_id == sale.company_id,
            SaleNote.store_id == sale.store_id,
        ).order_by(SaleNote.created_at, SaleNote.id)
    )
    resp.later_notes = [SaleNoteResponse.model_validate(note) for note in notes]
    return resp


def serialize_sales(db: Session, sales: list[Sale]) -> list[SaleResponse]:
    """Serializa una lista de ventas resolviendo los nombres de cajero en bloque."""
    if not sales:
        return []
    user_ids = {sale.created_by_user_id for sale in sales if sale.created_by_user_id}
    user_names_by_id: dict[str, str] = {}
    if user_ids:
        for user in db.scalars(select(User).where(User.id.in_(user_ids))):
            name = _display_user_name(user)
            if name is not None:
                user_names_by_id[user.id] = name
    return [serialize_sale(db, sale, user_names_by_id=user_names_by_id) for sale in sales]


def update_sale_history(
    db: Session, *, company_id: str, store_id: str, user_id: str,
    sale_id: str, operation_id: str, payload: SaleHistoryRequest, cancel: bool,
) -> tuple[Sale, list[Product]]:
    sale = db.scalar(select(Sale).where(
        Sale.id == sale_id, Sale.company_id == company_id, Sale.store_id == store_id,
    ))
    if sale is None:
        raise SaleError("Venta no encontrada en la tienda.")
    content = payload.content.strip()
    if not content:
        raise SaleError("El contenido no puede estar vacío.")
    created_at = ensure_utc(payload.created_at)
    if not cancel:
        db.add(SaleNote(
            id=str(UUID(operation_id)), company_id=company_id, store_id=store_id,
            sale_id=sale_id, created_by_user_id=user_id,
            content=content, created_at=created_at,
        ))
        sale.synced_at = utc_now()
        db.flush()
        return sale, []

    now = utc_now()
    claimed = db.execute(update(Sale).where(
        Sale.id == sale_id, Sale.company_id == company_id,
        Sale.store_id == store_id, Sale.status == "completed",
    ).values(
        status="cancelled",
        cancellation_reason=content,
        cancelled_at=created_at,
        synced_at=now,
    ))
    items = db.scalars(select(SaleItem).where(
        SaleItem.sale_id == sale_id,
        SaleItem.company_id == company_id, SaleItem.store_id == store_id,
    ).order_by(SaleItem.product_id)).all()
    products = []
    for item in items:
        if claimed.rowcount == 1:
            db.execute(update(Product).where(
                Product.id == item.product_id,
                Product.company_id == company_id, Product.store_id == store_id,
            ).values(stock_qty=Product.stock_qty + item.quantity, updated_at=utc_now()))
            db.add(StockMovement(
                company_id=company_id, store_id=store_id, created_by_user_id=user_id,
                product_id=item.product_id, sale_id=sale_id,
                sale_item_id=item.id, type="sale_cancellation", quantity_delta=item.quantity,
                reason=content, operation_id=f"sale-cancel-{item.id}", created_at=created_at,
            ))
        product = db.get(Product, item.product_id)
        if product is not None:
            products.append(product)
    db.flush()
    db.refresh(sale)
    return sale, products


def get_sale_by_operation_or_id(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    sale_id: str,
    operation_id: str,
) -> Sale | None:
    """Busca una venta existente por operation_id o id dentro de la tienda."""
    by_op = db.scalar(
        select(Sale).where(
            Sale.company_id == company_id,
            Sale.store_id == store_id,
            Sale.operation_id == operation_id,
        )
    )
    if by_op is not None:
        return by_op
    return db.scalar(
        select(Sale).where(
            Sale.company_id == company_id,
            Sale.store_id == store_id,
            Sale.id == sale_id,
        )
    )


def _resolve_unique_folio(
    db: Session, *, store_id: str, desired_folio: str, sale_id: str
) -> str:
    existing = db.scalar(
        select(Sale.id).where(Sale.store_id == store_id, Sale.folio == desired_folio)
    )
    if existing is None:
        return desired_folio
    candidate = f"{desired_folio[:58]}-{sale_id[:4].upper()}"
    while (
        db.scalar(
            select(Sale.id).where(Sale.store_id == store_id, Sale.folio == candidate)
        )
        is not None
    ):
        candidate = f"{desired_folio[:54]}-{new_uuid()[:8].upper()}"
    return candidate


def create_sale_from_sync(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    payload: SaleCreateRequest,
) -> tuple[Sale, list[Product]]:
    """Registra una venta histórica offline de forma transaccional e idempotente.

    Acepta ventas completadas offline aunque el stock resultante en el servidor sea
    negativo (concurrencia entre dispositivos) y marca `needs_stock_review = True`.
    """
    sale_id = payload.id or new_uuid()
    existing_by_op = db.scalar(
        select(Sale).where(
            Sale.company_id == company_id,
            Sale.store_id == store_id,
            Sale.operation_id == payload.operation_id,
        )
    )
    if existing_by_op is not None:
        item_product_ids = list(
            db.scalars(
                select(SaleItem.product_id).where(SaleItem.sale_id == existing_by_op.id)
            )
        )
        products = (
            list(
                db.scalars(
                    select(Product).where(
                        Product.company_id == company_id,
                        Product.store_id == store_id,
                        Product.id.in_(item_product_ids),
                    )
                )
            )
            if item_product_ids
            else []
        )
        return existing_by_op, products

    existing_by_id = db.scalar(
        select(Sale).where(
            Sale.company_id == company_id,
            Sale.store_id == store_id,
            Sale.id == sale_id,
        )
    )
    if existing_by_id is not None:
        raise SaleError("Ya existe una venta con ese identificador y distinta operación.")

    seen_item_ids: set[str] = set()
    product_ids: set[str] = set()
    expected_total = 0

    for item in payload.items:
        if item.id in seen_item_ids:
            raise SaleError("Las partidas de la venta tienen identificadores repetidos.")
        seen_item_ids.add(item.id)
        product_ids.add(item.product_id)

        expected_subtotal = compute_line_subtotal_cents(
            unit_price_cents=item.unit_price_cents,
            quantity=item.quantity,
            quantity_scale=item.quantity_scale,
        )
        if item.subtotal_cents != expected_subtotal:
            raise SaleError(
                f"El subtotal de {item.product_name_snapshot} no coincide con la regla de cálculo."
            )
        expected_total += expected_subtotal

    if payload.total_cents != expected_total:
        raise SaleError("El total de la venta no coincide con la suma de sus partidas.")

    products_list = list(
        db.scalars(
            select(Product).where(
                Product.company_id == company_id,
                Product.store_id == store_id,
                Product.id.in_(product_ids),
            ).order_by(Product.id).with_for_update()
        )
    )
    products_by_id = {p.id: p for p in products_list}
    if len(products_by_id) != len(product_ids):
        raise SaleError("Uno o más productos de la venta no existen en esta tienda.")

    now = utc_now()
    created_at = ensure_utc(payload.created_at) if payload.created_at else now
    final_folio = _resolve_unique_folio(
        db, store_id=store_id, desired_folio=payload.folio, sale_id=sale_id
    )

    sale = Sale(
        id=sale_id,
        company_id=company_id,
        store_id=store_id,
        created_by_user_id=user_id,
        folio=final_folio,
        status="completed",
        payment_method=payload.payment_method,
        total_cents=payload.total_cents,
        notes=payload.notes,
        operation_id=payload.operation_id,
        created_at=created_at,
        synced_at=now,
    )
    db.add(sale)
    db.flush()

    touched_products: dict[str, Product] = {}
    for item in payload.items:
        product = products_by_id[item.product_id]
        sale_item = SaleItem(
            id=item.id,
            company_id=company_id,
            store_id=store_id,
            sale_id=sale.id,
            product_id=product.id,
            product_name_snapshot=item.product_name_snapshot,
            sku_snapshot=item.sku_snapshot,
            unit_snapshot=item.unit_snapshot,
            quantity=item.quantity,
            quantity_scale=item.quantity_scale,
            unit_price_cents=item.unit_price_cents,
            unit_cost_cents=item.unit_cost_cents,
            subtotal_cents=item.subtotal_cents,
        )
        db.add(sale_item)
        db.flush()

        movement = StockMovement(
            company_id=company_id,
            store_id=store_id,
            created_by_user_id=user_id,
            product_id=product.id,
            sale_id=sale.id,
            sale_item_id=sale_item.id,
            type="sale",
            quantity_delta=-item.quantity,
            reason=f"Venta {final_folio}",
            operation_id=f"sale-item-{item.id}",
            created_at=created_at,
        )
        db.add(movement)

        product.stock_qty -= item.quantity
        if product.stock_qty < 0:
            product.needs_stock_review = True
        product.updated_at = now
        touched_products[product.id] = product

    db.flush()
    return sale, list(touched_products.values())


def get_sales_sync_delta(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    since: datetime | None,
) -> list[Sale]:
    """Devuelve las ventas creadas o modificadas en la tienda desde `since` (UTC)."""
    stmt = select(Sale).where(
        Sale.company_id == company_id,
        Sale.store_id == store_id,
    )
    if since is not None:
        stmt = stmt.where(Sale.synced_at >= since)
    stmt = stmt.order_by(Sale.synced_at.asc(), Sale.created_at.asc())
    return list(db.scalars(stmt))
