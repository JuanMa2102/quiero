"""Reglas de negocio de catálogo por tienda e idempotencia de sincronización."""

from __future__ import annotations

from datetime import datetime
from typing import Any

from sqlalchemy import func, or_, select, update
from sqlalchemy.orm import Session

from app.db.base import new_uuid, utc_now
from app.services.auth_service import ensure_utc
from app.models.pos import (
    Category,
    Product,
    QuickSaleProductConfig,
    QuickSaleSection,
    QuickSaleUserFavorite,
    SaleItem,
    StockMovement,
    SyncOperation,
)
from app.schemas.catalog import (
    CategoryCreateRequest,
    CategoryUpdateRequest,
    ProductCreateRequest,
    ProductUpdateRequest,
)


class CatalogError(Exception):
    """Error de regla de negocio en catálogo."""


class CatalogNotFoundError(CatalogError):
    """Entidad no encontrada en la tienda."""


class CatalogConflictError(CatalogError):
    """Conflicto de versión o unicidad."""

    def __init__(self, message: str, *, category: Category | None = None, product: Product | None = None) -> None:
        super().__init__(message)
        self.category = category
        self.product = product


def _ensure_category_name_unique(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    name: str,
    exclude_id: str | None = None,
) -> None:
    stmt = select(Category).where(
        Category.company_id == company_id,
        Category.store_id == store_id,
        Category.deleted_at.is_(None),
        func.lower(Category.name) == name.lower(),
    )
    if exclude_id is not None:
        stmt = stmt.where(Category.id != exclude_id)
    if db.scalar(stmt) is not None:
        raise CatalogConflictError("Ya existe una categoría con ese nombre en esta tienda.")


def _validate_category_belongs_to_store(
    db: Session, *, company_id: str, store_id: str, category_id: str | None
) -> None:
    if category_id is None:
        return
    cat = db.scalar(
        select(Category).where(
            Category.id == category_id,
            Category.company_id == company_id,
            Category.store_id == store_id,
            Category.deleted_at.is_(None),
        )
    )
    if cat is None:
        raise CatalogError("La categoría seleccionada no existe en esta tienda.")


def _validate_sku_and_barcode_unique(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    sku: str,
    barcode: str | None,
    exclude_product_id: str | None = None,
) -> None:
    conditions = [
        func.upper(Product.sku) == sku.upper(),
        func.upper(Product.barcode) == sku.upper(),
    ]
    if barcode is not None:
        conditions.append(Product.barcode == barcode)
        conditions.append(func.upper(Product.sku) == barcode.upper())

    stmt = select(Product).where(
        Product.company_id == company_id,
        Product.store_id == store_id,
        or_(*conditions),
    )
    if exclude_product_id is not None:
        stmt = stmt.where(Product.id != exclude_product_id)

    conflict = db.scalar(stmt)
    if conflict is not None:
        if conflict.sku.upper() == sku.upper():
            raise CatalogConflictError(
                "Ya existe otro producto con ese SKU en esta tienda.",
                product=conflict,
            )
        if barcode is not None and conflict.barcode == barcode:
            raise CatalogConflictError(
                "Ya existe otro producto con ese código de barras en esta tienda.",
                product=conflict,
            )
        raise CatalogConflictError(
            "El SKU o código de barras entra en conflicto con otro producto de esta tienda.",
            product=conflict,
        )


def _product_has_history(db: Session, *, store_id: str, product_id: str) -> bool:
    has_movement = db.scalar(
        select(StockMovement.id)
        .where(
            StockMovement.store_id == store_id,
            StockMovement.product_id == product_id,
        )
        .limit(1)
    )
    if has_movement is not None:
        return True
    has_sale = db.scalar(
        select(SaleItem.id)
        .where(
            SaleItem.store_id == store_id,
            SaleItem.product_id == product_id,
        )
        .limit(1)
    )
    return has_sale is not None


def list_categories(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    include_deleted: bool = False,
) -> list[Category]:
    stmt = select(Category).where(
        Category.company_id == company_id,
        Category.store_id == store_id,
    )
    if not include_deleted:
        stmt = stmt.where(Category.deleted_at.is_(None))
    stmt = stmt.order_by(Category.name.asc())
    return list(db.scalars(stmt))


def create_category(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    payload: CategoryCreateRequest,
) -> Category:
    _ensure_category_name_unique(
        db,
        company_id=company_id,
        store_id=store_id,
        name=payload.name,
        exclude_id=payload.id,
    )
    now = utc_now()
    category = Category(
        id=payload.id or new_uuid(),
        company_id=company_id,
        store_id=store_id,
        name=payload.name,
        version=1,
        created_at=now,
        updated_at=now,
    )
    db.add(category)
    db.flush()
    return category


def update_category(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    category_id: str,
    payload: CategoryUpdateRequest,
) -> Category:
    category = db.scalar(
        select(Category).where(
            Category.id == category_id,
            Category.company_id == company_id,
            Category.store_id == store_id,
            Category.deleted_at.is_(None),
        )
    )
    if category is None:
        raise CatalogNotFoundError("Categoría no encontrada en la tienda.")

    if (
        payload.expected_version is not None
        and category.version != payload.expected_version
    ):
        raise CatalogConflictError(
            "La categoría fue modificada previamente en el servidor.",
            category=category,
        )

    _ensure_category_name_unique(
        db,
        company_id=company_id,
        store_id=store_id,
        name=payload.name,
        exclude_id=category.id,
    )
    category.name = payload.name
    category.version += 1
    category.updated_at = utc_now()
    db.flush()
    return category


def soft_delete_category(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    category_id: str,
    expected_version: int | None = None,
) -> Category:
    category = db.scalar(
        select(Category).where(
            Category.id == category_id,
            Category.company_id == company_id,
            Category.store_id == store_id,
        )
    )
    if category is None:
        raise CatalogNotFoundError("Categoría no encontrada en la tienda.")

    if expected_version is not None and category.version != expected_version:
        raise CatalogConflictError(
            "La categoría fue modificada previamente en el servidor.",
            category=category,
        )

    if category.deleted_at is None:
        now = utc_now()
        category.deleted_at = now
        category.version += 1
        category.updated_at = now
        db.execute(
            update(Product)
            .where(
                Product.company_id == company_id,
                Product.store_id == store_id,
                Product.category_id == category.id,
            )
            .values(category_id=None, updated_at=now)
        )
        db.flush()
    return category


def list_products(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    query: str | None = None,
    category_id: str | None = None,
    include_inactive: bool = False,
) -> list[Product]:
    stmt = select(Product).where(
        Product.company_id == company_id,
        Product.store_id == store_id,
    )
    if not include_inactive:
        stmt = stmt.where(Product.is_active.is_(True))
    if category_id is not None:
        stmt = stmt.where(Product.category_id == category_id)
    if query and query.strip():
        needle = f"%{query.strip().lower()}%"
        stmt = stmt.where(
            or_(
                func.lower(Product.name).like(needle),
                func.lower(Product.sku).like(needle),
                func.lower(func.coalesce(Product.barcode, "")).like(needle),
            )
        )
    stmt = stmt.order_by(Product.name.asc())
    return list(db.scalars(stmt))


def get_product(
    db: Session, *, company_id: str, store_id: str, product_id: str
) -> Product:
    product = db.scalar(
        select(Product).where(
            Product.id == product_id,
            Product.company_id == company_id,
            Product.store_id == store_id,
        )
    )
    if product is None:
        raise CatalogNotFoundError("Producto no encontrado en la tienda.")
    return product


def create_product(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    payload: ProductCreateRequest,
) -> Product:
    _validate_category_belongs_to_store(
        db, company_id=company_id, store_id=store_id, category_id=payload.category_id
    )
    _validate_sku_and_barcode_unique(
        db,
        company_id=company_id,
        store_id=store_id,
        sku=payload.sku,
        barcode=payload.barcode,
        exclude_product_id=payload.id,
    )

    now = utc_now()
    product_id = payload.id or new_uuid()
    product = Product(
        id=product_id,
        company_id=company_id,
        store_id=store_id,
        category_id=payload.category_id,
        name=payload.name,
        sku=payload.sku,
        barcode=payload.barcode,
        unit=payload.unit,
        quantity_scale=payload.quantity_scale,
        sale_price_cents=payload.sale_price_cents,
        cost_price_cents=payload.cost_price_cents,
        stock_qty=payload.initial_stock_qty,
        min_stock_qty=payload.min_stock_qty,
        needs_stock_review=False,
        is_active=True,
        version=1,
        created_at=now,
        updated_at=now,
    )
    db.add(product)
    db.flush()

    if payload.initial_stock_qty > 0:
        movement = StockMovement(
            company_id=company_id,
            store_id=store_id,
            created_by_user_id=user_id,
            product_id=product.id,
            type="initial_stock",
            quantity_delta=payload.initial_stock_qty,
            reason="Stock inicial",
            operation_id=payload.operation_id or f"init-{product.id}",
            created_at=now,
        )
        db.add(movement)
        db.flush()

    return product


def restock_product(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    product_id: str,
    user_id: str,
    operation_id: str,
    quantity: int,
    quantity_scale: int,
) -> Product:
    now = utc_now()
    product = db.scalar(
        update(Product)
        .where(
            Product.id == product_id,
            Product.company_id == company_id,
            Product.store_id == store_id,
            Product.is_active.is_(True),
            Product.quantity_scale == quantity_scale,
            Product.stock_qty <= 2_147_483_647 - quantity,
        )
        .values(stock_qty=Product.stock_qty + quantity, updated_at=now)
        .returning(Product)
        .execution_options(populate_existing=True)
    )
    if product is None:
        current = get_product(
            db, company_id=company_id, store_id=store_id, product_id=product_id
        )
        raise CatalogConflictError(
            "El producto está desactivado, cambió de unidad o excede el límite de existencias.",
            product=current,
        )

    db.add(
        StockMovement(
            company_id=company_id,
            store_id=store_id,
            created_by_user_id=user_id,
            product_id=product_id,
            type="restock",
            quantity_delta=quantity,
            operation_id=operation_id,
            created_at=now,
        )
    )
    db.flush()
    return product


def update_product(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    product_id: str,
    payload: ProductUpdateRequest,
) -> Product:
    product = get_product(
        db, company_id=company_id, store_id=store_id, product_id=product_id
    )

    if (
        payload.expected_version is not None
        and product.version != payload.expected_version
    ):
        raise CatalogConflictError(
            "El producto fue modificado previamente en el servidor.",
            product=product,
        )

    new_unit = payload.unit if payload.unit is not None else product.unit
    new_scale = (
        payload.quantity_scale
        if payload.quantity_scale is not None
        else product.quantity_scale
    )
    if (new_unit != product.unit or new_scale != product.quantity_scale) and (
        _product_has_history(db, store_id=store_id, product_id=product.id)
    ):
        raise CatalogError(
            "No se puede cambiar la unidad o escala de un producto con movimientos históricos."
        )

    if payload.clear_category:
        new_category_id = None
    elif payload.category_id is not None:
        new_category_id = payload.category_id
    else:
        new_category_id = product.category_id

    _validate_category_belongs_to_store(
        db, company_id=company_id, store_id=store_id, category_id=new_category_id
    )

    new_sku = payload.sku if payload.sku is not None else product.sku
    if payload.clear_barcode:
        new_barcode = None
    elif payload.barcode is not None:
        new_barcode = payload.barcode
    else:
        new_barcode = product.barcode

    _validate_sku_and_barcode_unique(
        db,
        company_id=company_id,
        store_id=store_id,
        sku=new_sku,
        barcode=new_barcode,
        exclude_product_id=product.id,
    )

    product.category_id = new_category_id
    product.name = payload.name if payload.name is not None else product.name
    product.sku = new_sku
    product.barcode = new_barcode
    product.unit = new_unit
    product.quantity_scale = new_scale
    if payload.sale_price_cents is not None:
        product.sale_price_cents = payload.sale_price_cents
    if payload.clear_cost_price:
        product.cost_price_cents = None
    elif payload.cost_price_cents is not None:
        product.cost_price_cents = payload.cost_price_cents
    if payload.clear_min_stock_qty:
        product.min_stock_qty = None
    elif payload.min_stock_qty is not None:
        product.min_stock_qty = payload.min_stock_qty
    if payload.is_active is not None:
        product.is_active = payload.is_active

    product.version += 1
    product.updated_at = utc_now()
    db.flush()
    return product


def deactivate_product(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    product_id: str,
    expected_version: int | None = None,
) -> Product:
    product = get_product(
        db, company_id=company_id, store_id=store_id, product_id=product_id
    )
    if expected_version is not None and product.version != expected_version:
        raise CatalogConflictError(
            "El producto fue modificado previamente en el servidor.",
            product=product,
        )
    if product.is_active:
        product.is_active = False
        product.version += 1
        product.updated_at = utc_now()
        db.flush()
    return product


def get_sync_delta(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    since: datetime | None,
) -> tuple[list[Category], list[Product]]:
    cat_stmt = select(Category).where(
        Category.company_id == company_id,
        Category.store_id == store_id,
    )
    prod_stmt = select(Product).where(
        Product.company_id == company_id,
        Product.store_id == store_id,
    )
    if since is not None:
        cat_stmt = cat_stmt.where(Category.updated_at >= since)
        prod_stmt = prod_stmt.where(Product.updated_at >= since)
    cat_stmt = cat_stmt.order_by(Category.updated_at.asc())
    prod_stmt = prod_stmt.order_by(Product.updated_at.asc())
    return list(db.scalars(cat_stmt)), list(db.scalars(prod_stmt))


def has_sync_operation(
    db: Session, *, store_id: str, operation_id: str
) -> SyncOperation | None:
    return db.scalar(
        select(SyncOperation).where(
            SyncOperation.store_id == store_id,
            SyncOperation.operation_id == operation_id,
        )
    )


def record_sync_operation(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    operation_id: str,
    entity_type: str,
) -> None:
    db.add(
        SyncOperation(
            company_id=company_id,
            store_id=store_id,
            user_id=user_id,
            operation_id=operation_id,
            entity_type=entity_type,
            status="applied",
        )
    )
    db.flush()


def _parse_optional_iso(value: Any) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return ensure_utc(value)
    if isinstance(value, str) and value.strip():
        return ensure_utc(datetime.fromisoformat(value.strip().replace("Z", "+00:00")))
    return None


def upsert_quick_sale_section_from_sync(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    section_id: str,
    name: str,
    icon_emoji: str | None = None,
    sort_order: int = 0,
) -> QuickSaleSection:
    cleaned_name = name.strip()
    if not cleaned_name or len(cleaned_name) > 60:
        raise CatalogError("El nombre de la sección debe tener entre 1 y 60 caracteres.")
    cleaned_emoji = icon_emoji.strip() if isinstance(icon_emoji, str) and icon_emoji.strip() else None
    if cleaned_emoji and len(cleaned_emoji) > 32:
        cleaned_emoji = cleaned_emoji[:32]

    conflict = db.scalar(
        select(QuickSaleSection).where(
            QuickSaleSection.company_id == company_id,
            QuickSaleSection.store_id == store_id,
            QuickSaleSection.id != section_id,
            QuickSaleSection.deleted_at.is_(None),
            func.lower(QuickSaleSection.name) == cleaned_name.lower(),
        )
    )
    if conflict is not None:
        raise CatalogConflictError(
            "Ya existe una sección de venta rápida con ese nombre en esta tienda."
        )

    now = utc_now()
    existing = db.scalar(
        select(QuickSaleSection).where(
            QuickSaleSection.id == section_id,
            QuickSaleSection.company_id == company_id,
            QuickSaleSection.store_id == store_id,
        )
    )
    if existing is not None:
        existing.name = cleaned_name
        existing.icon_emoji = cleaned_emoji
        existing.sort_order = max(0, int(sort_order or 0))
        existing.deleted_at = None
        existing.updated_at = now
        db.flush()
        return existing

    section = QuickSaleSection(
        id=section_id,
        company_id=company_id,
        store_id=store_id,
        name=cleaned_name,
        icon_emoji=cleaned_emoji,
        sort_order=max(0, int(sort_order or 0)),
        created_at=now,
        updated_at=now,
    )
    db.add(section)
    db.flush()
    return section


def soft_delete_quick_sale_section_from_sync(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    section_id: str,
) -> QuickSaleSection | None:
    section = db.scalar(
        select(QuickSaleSection).where(
            QuickSaleSection.id == section_id,
            QuickSaleSection.company_id == company_id,
            QuickSaleSection.store_id == store_id,
        )
    )
    if section is None:
        return None
    now = utc_now()
    if section.deleted_at is None:
        section.deleted_at = now
        section.updated_at = now
    db.execute(
        update(QuickSaleProductConfig)
        .where(
            QuickSaleProductConfig.company_id == company_id,
            QuickSaleProductConfig.store_id == store_id,
            QuickSaleProductConfig.section_id == section_id,
        )
        .values(section_id=None, updated_at=now)
    )
    db.flush()
    return section


def set_quick_sale_product_from_sync(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    product_id: str,
    is_quick_sale: bool,
    section_id: str | None = None,
) -> QuickSaleProductConfig:
    get_product(db, company_id=company_id, store_id=store_id, product_id=product_id)

    valid_section_id: str | None = None
    if isinstance(section_id, str) and section_id.strip():
        candidate = section_id.strip()
        sec = db.scalar(
            select(QuickSaleSection).where(
                QuickSaleSection.id == candidate,
                QuickSaleSection.company_id == company_id,
                QuickSaleSection.store_id == store_id,
                QuickSaleSection.deleted_at.is_(None),
            )
        )
        if sec is not None:
            valid_section_id = sec.id

    now = utc_now()
    effective_quick = bool(is_quick_sale) or (valid_section_id is not None)
    cfg = db.scalar(
        select(QuickSaleProductConfig).where(
            QuickSaleProductConfig.product_id == product_id,
            QuickSaleProductConfig.company_id == company_id,
            QuickSaleProductConfig.store_id == store_id,
        )
    )
    if cfg is None:
        cfg = QuickSaleProductConfig(
            product_id=product_id,
            company_id=company_id,
            store_id=store_id,
            section_id=valid_section_id,
            is_quick_sale=effective_quick,
            updated_at=now,
        )
        db.add(cfg)
    else:
        cfg.section_id = valid_section_id if effective_quick else None
        cfg.is_quick_sale = effective_quick
        cfg.updated_at = now
    db.flush()
    return cfg


def set_quick_sale_favorite_from_sync(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    product_id: str,
    payload_user_id: str | None = None,
    is_favorite: bool = False,
    applied_count: int = 0,
    last_applied_at: Any = None,
    favorited_at: Any = None,
) -> QuickSaleUserFavorite:
    if payload_user_id is not None and payload_user_id != user_id:
        raise CatalogError("El favorito pertenece a otro usuario.")
    get_product(db, company_id=company_id, store_id=store_id, product_id=product_id)

    now = utc_now()
    parsed_last_applied = _parse_optional_iso(last_applied_at)
    parsed_favorited = _parse_optional_iso(favorited_at)
    incoming_count = max(0, int(applied_count or 0))

    fav = db.scalar(
        select(QuickSaleUserFavorite).where(
            QuickSaleUserFavorite.store_id == store_id,
            QuickSaleUserFavorite.user_id == user_id,
            QuickSaleUserFavorite.product_id == product_id,
        )
    )
    if fav is None:
        fav = QuickSaleUserFavorite(
            id=new_uuid(),
            company_id=company_id,
            store_id=store_id,
            user_id=user_id,
            product_id=product_id,
            is_favorite=bool(is_favorite),
            applied_count=incoming_count,
            last_applied_at=parsed_last_applied,
            favorited_at=(parsed_favorited or now) if is_favorite else None,
            updated_at=now,
        )
        db.add(fav)
    else:
        fav.is_favorite = bool(is_favorite)
        fav.applied_count = max(fav.applied_count, incoming_count)
        if parsed_last_applied is not None and (
            fav.last_applied_at is None
            or parsed_last_applied > ensure_utc(fav.last_applied_at)
        ):
            fav.last_applied_at = parsed_last_applied
        fav.favorited_at = (
            (parsed_favorited or fav.favorited_at or now) if is_favorite else None
        )
        fav.updated_at = now
    db.flush()
    return fav


def get_quick_sale_sync_delta(
    db: Session,
    *,
    company_id: str,
    store_id: str,
    user_id: str,
    since: datetime | None,
) -> tuple[
    list[QuickSaleSection],
    list[QuickSaleProductConfig],
    list[QuickSaleUserFavorite],
]:
    sec_stmt = select(QuickSaleSection).where(
        QuickSaleSection.company_id == company_id,
        QuickSaleSection.store_id == store_id,
    )
    prod_stmt = select(QuickSaleProductConfig).where(
        QuickSaleProductConfig.company_id == company_id,
        QuickSaleProductConfig.store_id == store_id,
    )
    fav_stmt = select(QuickSaleUserFavorite).where(
        QuickSaleUserFavorite.company_id == company_id,
        QuickSaleUserFavorite.store_id == store_id,
        QuickSaleUserFavorite.user_id == user_id,
    )
    if since is not None:
        sec_stmt = sec_stmt.where(QuickSaleSection.updated_at >= since)
        prod_stmt = prod_stmt.where(QuickSaleProductConfig.updated_at >= since)
        fav_stmt = fav_stmt.where(QuickSaleUserFavorite.updated_at >= since)

    return (
        list(db.scalars(sec_stmt.order_by(QuickSaleSection.sort_order.asc(), QuickSaleSection.created_at.asc()))),
        list(db.scalars(prod_stmt)),
        list(db.scalars(fav_stmt)),
    )

