"""Rutas de sincronización bidireccional offline/online por tienda."""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime
from typing import Any

from fastapi import APIRouter, Depends, Query
from pydantic import ValidationError
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.deps import AuthContext, get_auth_context, require_store_access
from app.db.base import utc_now
from app.db.session import get_db
from app.models.pos import (
    Category,
    Product,
    QuickSaleProductConfig,
    QuickSaleSection,
    QuickSaleUserFavorite,
    Sale,
    SaleItem,
)
from app.schemas.catalog import (
    CategoryCreateRequest,
    CategoryResponse,
    CategoryUpdateRequest,
    ProductCreateRequest,
    ProductResponse,
    ProductUpdateRequest,
)
from app.schemas.sales import SaleCreateRequest, SaleHistoryRequest, SaleResponse
from app.schemas.sync import (
    ProductRestockRequest,
    QuickSaleProductResponse,
    QuickSaleSectionResponse,
    QuickSaleUserFavoriteResponse,
    SyncMutationItem,
    SyncMutationResult,
    SyncPullResponse,
    SyncPushRequest,
    SyncPushResponse,
)
from app.services import catalog_service, sales_service
from app.services.auth_service import ensure_utc
from app.services.catalog_service import CatalogConflictError, CatalogError

router = APIRouter(prefix="/api/v1/stores/{store_id}/sync", tags=["sync"])


@dataclass
class _MutationEntities:
    category: CategoryResponse | None = None
    product: ProductResponse | None = None
    sale: SaleResponse | None = None
    products: list[ProductResponse] = field(default_factory=list)
    quick_sale_section: QuickSaleSectionResponse | None = None
    quick_sale_product: QuickSaleProductResponse | None = None
    quick_sale_favorite: QuickSaleUserFavoriteResponse | None = None


def _current_entity_for_duplicate(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    item: SyncMutationItem,
) -> _MutationEntities:
    if item.entity_type.startswith("category_"):
        cat = db.scalar(
            select(Category).where(
                Category.id == item.entity_id,
                Category.company_id == company_id,
                Category.store_id == store_id,
            )
        )
        return _MutationEntities(
            category=CategoryResponse.model_validate(cat) if cat else None
        )
    if item.entity_type in {"quick_sale_section_create", "quick_sale_section_delete"}:
        sec = db.scalar(
            select(QuickSaleSection).where(
                QuickSaleSection.id == item.entity_id,
                QuickSaleSection.company_id == company_id,
                QuickSaleSection.store_id == store_id,
            )
        )
        return _MutationEntities(
            quick_sale_section=(
                QuickSaleSectionResponse.model_validate(sec) if sec else None
            )
        )
    if item.entity_type == "quick_sale_product_set":
        cfg = db.scalar(
            select(QuickSaleProductConfig).where(
                QuickSaleProductConfig.product_id == item.entity_id,
                QuickSaleProductConfig.company_id == company_id,
                QuickSaleProductConfig.store_id == store_id,
            )
        )
        return _MutationEntities(
            quick_sale_product=(
                QuickSaleProductResponse.model_validate(cfg) if cfg else None
            )
        )
    if item.entity_type == "quick_sale_favorite_set":
        fav = db.scalar(
            select(QuickSaleUserFavorite).where(
                QuickSaleUserFavorite.product_id == item.entity_id,
                QuickSaleUserFavorite.company_id == company_id,
                QuickSaleUserFavorite.store_id == store_id,
                QuickSaleUserFavorite.user_id == user_id,
            )
        )
        return _MutationEntities(
            quick_sale_favorite=(
                QuickSaleUserFavoriteResponse.model_validate(fav) if fav else None
            )
        )
    if item.entity_type in {"sale_create", "sale_cancel", "sale_note"}:
        sale = db.scalar(
            select(Sale).where(
                Sale.id == item.entity_id,
                Sale.company_id == company_id,
                Sale.store_id == store_id,
            )
        )
        if sale is None:
            return _MutationEntities()
        sale_resp = sales_service.serialize_sale(db, sale)
        product_ids = list(
            db.scalars(select(SaleItem.product_id).where(SaleItem.sale_id == sale.id))
        )
        touched = (
            list(
                db.scalars(
                    select(Product).where(
                        Product.company_id == company_id,
                        Product.store_id == store_id,
                        Product.id.in_(product_ids),
                    )
                )
            )
            if product_ids
            else []
        )
        return _MutationEntities(
            sale=sale_resp,
            products=[ProductResponse.model_validate(p) for p in touched],
        )
    prod = db.scalar(
        select(Product).where(
            Product.id == item.entity_id,
            Product.company_id == company_id,
            Product.store_id == store_id,
        )
    )
    return _MutationEntities(
        product=ProductResponse.model_validate(prod) if prod else None
    )


def _apply_mutation(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    item: SyncMutationItem,
) -> _MutationEntities:
    if item.entity_type == "category_create":
        req = CategoryCreateRequest(**{**item.payload, "id": item.entity_id})
        cat = catalog_service.create_category(
            db, company_id=company_id, store_id=store_id, payload=req
        )
        return _MutationEntities(category=CategoryResponse.model_validate(cat))

    if item.entity_type == "category_update":
        req = CategoryUpdateRequest(**item.payload)
        cat = catalog_service.update_category(
            db,
            company_id=company_id,
            store_id=store_id,
            category_id=item.entity_id,
            payload=req,
        )
        return _MutationEntities(category=CategoryResponse.model_validate(cat))

    if item.entity_type == "category_delete":
        expected_version = item.payload.get("expected_version")
        cat = catalog_service.soft_delete_category(
            db,
            company_id=company_id,
            store_id=store_id,
            category_id=item.entity_id,
            expected_version=expected_version,
        )
        return _MutationEntities(category=CategoryResponse.model_validate(cat))

    if item.entity_type == "product_create":
        req = ProductCreateRequest(
            **{**item.payload, "id": item.entity_id, "operation_id": item.operation_id}
        )
        prod = catalog_service.create_product(
            db,
            company_id=company_id,
            store_id=store_id,
            user_id=user_id,
            payload=req,
        )
        return _MutationEntities(product=ProductResponse.model_validate(prod))

    if item.entity_type == "product_update":
        req = ProductUpdateRequest(
            **{**item.payload, "operation_id": item.operation_id}
        )
        prod = catalog_service.update_product(
            db,
            company_id=company_id,
            store_id=store_id,
            product_id=item.entity_id,
            payload=req,
        )
        return _MutationEntities(product=ProductResponse.model_validate(prod))

    if item.entity_type == "product_restock":
        req = ProductRestockRequest.model_validate(item.payload)
        prod = catalog_service.restock_product(
            db,
            company_id=company_id,
            store_id=store_id,
            product_id=item.entity_id,
            user_id=user_id,
            operation_id=item.operation_id,
            quantity=req.quantity,
            quantity_scale=req.quantity_scale,
        )
        return _MutationEntities(product=ProductResponse.model_validate(prod))

    if item.entity_type == "sale_create":
        req = SaleCreateRequest(
            **{
                **item.payload,
                "id": item.entity_id,
                "operation_id": item.operation_id,
            }
        )
        sale, touched_products = sales_service.create_sale_from_sync(
            db,
            company_id=company_id,
            store_id=store_id,
            user_id=user_id,
            payload=req,
        )
        return _MutationEntities(
            sale=sales_service.serialize_sale(db, sale),
            products=[ProductResponse.model_validate(p) for p in touched_products],
        )

    if item.entity_type in {"sale_cancel", "sale_note"}:
        sale, products = sales_service.update_sale_history(
            db, company_id=company_id, store_id=store_id, user_id=user_id,
            sale_id=item.entity_id, operation_id=item.operation_id,
            payload=SaleHistoryRequest.model_validate(item.payload),
            cancel=item.entity_type == "sale_cancel",
        )
        return _MutationEntities(
            sale=sales_service.serialize_sale(db, sale),
            products=[ProductResponse.model_validate(product) for product in products],
        )

    if item.entity_type == "quick_sale_section_create":
        sec = catalog_service.upsert_quick_sale_section_from_sync(
            db,
            company_id=company_id,
            store_id=store_id,
            section_id=item.entity_id,
            name=str(item.payload.get("name", "")),
            icon_emoji=item.payload.get("icon_emoji"),
            sort_order=item.payload.get("sort_order", 0),
        )
        return _MutationEntities(
            quick_sale_section=QuickSaleSectionResponse.model_validate(sec)
        )

    if item.entity_type == "quick_sale_section_delete":
        sec = catalog_service.soft_delete_quick_sale_section_from_sync(
            db,
            company_id=company_id,
            store_id=store_id,
            section_id=item.entity_id,
        )
        return _MutationEntities(
            quick_sale_section=(
                QuickSaleSectionResponse.model_validate(sec) if sec else None
            )
        )

    if item.entity_type == "quick_sale_product_set":
        cfg = catalog_service.set_quick_sale_product_from_sync(
            db,
            company_id=company_id,
            store_id=store_id,
            product_id=item.entity_id,
            is_quick_sale=bool(item.payload.get("is_quick_sale", False)),
            section_id=item.payload.get("section_id"),
        )
        return _MutationEntities(
            quick_sale_product=QuickSaleProductResponse.model_validate(cfg)
        )

    if item.entity_type == "quick_sale_favorite_set":
        fav = catalog_service.set_quick_sale_favorite_from_sync(
            db,
            company_id=company_id,
            store_id=store_id,
            user_id=user_id,
            product_id=item.entity_id,
            payload_user_id=item.payload.get("user_id"),
            is_favorite=bool(item.payload.get("is_favorite", False)),
            applied_count=item.payload.get("applied_count", 0),
            last_applied_at=item.payload.get("last_applied_at"),
            favorited_at=item.payload.get("favorited_at"),
        )
        return _MutationEntities(
            quick_sale_favorite=QuickSaleUserFavoriteResponse.model_validate(fav)
        )

    expected_version = item.payload.get("expected_version")
    prod = catalog_service.deactivate_product(
        db,
        company_id=company_id,
        store_id=store_id,
        product_id=item.entity_id,
        expected_version=expected_version,
    )
    return _MutationEntities(product=ProductResponse.model_validate(prod))


@router.get("/pull", response_model=SyncPullResponse)
def pull_store_catalog(
    store_id: str,
    since: datetime | None = Query(default=None),
    sales_since: datetime | None = Query(default=None),
    include_all_sales: bool = Query(default=False),
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> SyncPullResponse:
    """Devuelve categorías, productos y ventas modificadas desde `since`/`sales_since` (UTC)."""
    store = require_store_access(store_id, ctx, db)
    since_utc = ensure_utc(since) if since is not None else None
    effective_sales_since = (
        None
        if include_all_sales
        else (ensure_utc(sales_since) if sales_since is not None else since_utc)
    )
    categories, products = catalog_service.get_sync_delta(
        db, company_id=ctx.company.id, store_id=store.id, since=since_utc
    )
    sales = sales_service.get_sales_sync_delta(
        db, company_id=ctx.company.id, store_id=store.id, since=effective_sales_since
    )
    quick_sections, quick_products, quick_favorites = (
        catalog_service.get_quick_sale_sync_delta(
            db,
            company_id=ctx.company.id,
            store_id=store.id,
            user_id=ctx.user.id,
            since=since_utc,
        )
    )
    return SyncPullResponse(
        server_time=utc_now(),
        since=since_utc,
        categories=[CategoryResponse.model_validate(c) for c in categories],
        products=[ProductResponse.model_validate(p) for p in products],
        sales=sales_service.serialize_sales(db, sales),
        quick_sale_sections=[
            QuickSaleSectionResponse.model_validate(s) for s in quick_sections
        ],
        quick_sale_products=[
            QuickSaleProductResponse.model_validate(q) for q in quick_products
        ],
        quick_sale_user_favorites=[
            QuickSaleUserFavoriteResponse.model_validate(f) for f in quick_favorites
        ],
    )


@router.post("/push", response_model=SyncPushResponse)
def push_store_mutations(
    store_id: str,
    payload: SyncPushRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> SyncPushResponse:
    """Aplica de forma idempotente mutaciones offline encoladas por el dispositivo."""
    store = require_store_access(store_id, ctx, db)
    results: list[SyncMutationResult] = []

    for item in payload.mutations:
        existing_op = catalog_service.has_sync_operation(
            db, store_id=store.id, operation_id=item.operation_id
        )
        if existing_op is not None:
            applied = _current_entity_for_duplicate(
                db,
                company_id=ctx.company.id,
                store_id=store.id,
                user_id=ctx.user.id,
                item=item,
            )
            results.append(
                SyncMutationResult(
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                    entity_id=item.entity_id,
                    status="duplicate",
                    category=applied.category,
                    product=applied.product,
                    sale=applied.sale,
                    products=applied.products,
                    quick_sale_section=applied.quick_sale_section,
                    quick_sale_product=applied.quick_sale_product,
                    quick_sale_favorite=applied.quick_sale_favorite,
                )
            )
            continue

        try:
            with db.begin_nested():
                applied = _apply_mutation(
                    db,
                    company_id=ctx.company.id,
                    store_id=store.id,
                    user_id=ctx.user.id,
                    item=item,
                )
                catalog_service.record_sync_operation(
                    db,
                    company_id=ctx.company.id,
                    store_id=store.id,
                    user_id=ctx.user.id,
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                )
            results.append(
                SyncMutationResult(
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                    entity_id=item.entity_id,
                    status="applied",
                    category=applied.category,
                    product=applied.product,
                    sale=applied.sale,
                    products=applied.products,
                    quick_sale_section=applied.quick_sale_section,
                    quick_sale_product=applied.quick_sale_product,
                    quick_sale_favorite=applied.quick_sale_favorite,
                )
            )
        except IntegrityError:
            if catalog_service.has_sync_operation(
                db, store_id=store.id, operation_id=item.operation_id
            ) is None:
                raise
            applied = _current_entity_for_duplicate(
                db,
                company_id=ctx.company.id,
                store_id=store.id,
                user_id=ctx.user.id,
                item=item,
            )
            results.append(
                SyncMutationResult(
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                    entity_id=item.entity_id,
                    status="duplicate",
                    category=applied.category,
                    product=applied.product,
                    sale=applied.sale,
                    products=applied.products,
                    quick_sale_section=applied.quick_sale_section,
                    quick_sale_product=applied.quick_sale_product,
                    quick_sale_favorite=applied.quick_sale_favorite,
                )
            )
        except CatalogConflictError as exc:
            results.append(
                SyncMutationResult(
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                    entity_id=item.entity_id,
                    status="conflict",
                    error=str(exc),
                    category=(
                        CategoryResponse.model_validate(exc.category)
                        if exc.category
                        else None
                    ),
                    product=(
                        ProductResponse.model_validate(exc.product)
                        if exc.product
                        else None
                    ),
                )
            )
        except (CatalogError, ValidationError, ValueError) as exc:
            results.append(
                SyncMutationResult(
                    operation_id=item.operation_id,
                    entity_type=item.entity_type,
                    entity_id=item.entity_id,
                    status="rejected",
                    error=str(exc),
                )
            )

    db.commit()
    return SyncPushResponse(server_time=utc_now(), results=results)

