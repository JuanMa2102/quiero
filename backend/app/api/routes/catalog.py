"""Rutas CRUD lógicas de categorías y productos aisladas por tienda."""

from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import AuthContext, get_auth_context, require_store_access
from app.db.session import get_db
from app.schemas.catalog import (
    CategoryCreateRequest,
    CategoryResponse,
    CategoryUpdateRequest,
    ProductCreateRequest,
    ProductResponse,
    ProductUpdateRequest,
)
from app.services import catalog_service
from app.services.catalog_service import (
    CatalogConflictError,
    CatalogError,
    CatalogNotFoundError,
)

router = APIRouter(prefix="/api/v1/stores/{store_id}", tags=["catalog"])


def _handle_catalog_error(exc: CatalogError) -> HTTPException:
    if isinstance(exc, CatalogNotFoundError):
        return HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    if isinstance(exc, CatalogConflictError):
        return HTTPException(status_code=status.HTTP_409_CONFLICT, detail=str(exc))
    return HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/categories", response_model=list[CategoryResponse])
def list_store_categories(
    store_id: str,
    include_deleted: bool = Query(default=False),
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> list[CategoryResponse]:
    store = require_store_access(store_id, ctx, db)
    rows = catalog_service.list_categories(
        db,
        company_id=ctx.company.id,
        store_id=store.id,
        include_deleted=include_deleted,
    )
    return [CategoryResponse.model_validate(row) for row in rows]


@router.post(
    "/categories",
    response_model=CategoryResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_store_category(
    store_id: str,
    payload: CategoryCreateRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> CategoryResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        category = catalog_service.create_category(
            db, company_id=ctx.company.id, store_id=store.id, payload=payload
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(category)
    return CategoryResponse.model_validate(category)


@router.patch("/categories/{category_id}", response_model=CategoryResponse)
def update_store_category(
    store_id: str,
    category_id: str,
    payload: CategoryUpdateRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> CategoryResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        category = catalog_service.update_category(
            db,
            company_id=ctx.company.id,
            store_id=store.id,
            category_id=category_id,
            payload=payload,
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(category)
    return CategoryResponse.model_validate(category)


@router.delete("/categories/{category_id}", response_model=CategoryResponse)
def delete_store_category(
    store_id: str,
    category_id: str,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> CategoryResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        category = catalog_service.soft_delete_category(
            db,
            company_id=ctx.company.id,
            store_id=store.id,
            category_id=category_id,
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(category)
    return CategoryResponse.model_validate(category)


@router.get("/products", response_model=list[ProductResponse])
def list_store_products(
    store_id: str,
    q: str | None = Query(default=None, max_length=120),
    category_id: str | None = Query(default=None),
    include_inactive: bool = Query(default=False),
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> list[ProductResponse]:
    store = require_store_access(store_id, ctx, db)
    rows = catalog_service.list_products(
        db,
        company_id=ctx.company.id,
        store_id=store.id,
        query=q,
        category_id=category_id,
        include_inactive=include_inactive,
    )
    return [ProductResponse.model_validate(row) for row in rows]


@router.post(
    "/products",
    response_model=ProductResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_store_product(
    store_id: str,
    payload: ProductCreateRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> ProductResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        product = catalog_service.create_product(
            db,
            company_id=ctx.company.id,
            store_id=store.id,
            user_id=ctx.user.id,
            payload=payload,
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(product)
    return ProductResponse.model_validate(product)


@router.get("/products/{product_id}", response_model=ProductResponse)
def get_store_product(
    store_id: str,
    product_id: str,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> ProductResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        product = catalog_service.get_product(
            db, company_id=ctx.company.id, store_id=store.id, product_id=product_id
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    return ProductResponse.model_validate(product)


@router.patch("/products/{product_id}", response_model=ProductResponse)
def update_store_product(
    store_id: str,
    product_id: str,
    payload: ProductUpdateRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> ProductResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        product = catalog_service.update_product(
            db,
            company_id=ctx.company.id,
            store_id=store.id,
            product_id=product_id,
            payload=payload,
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(product)
    return ProductResponse.model_validate(product)


@router.post("/products/{product_id}/deactivate", response_model=ProductResponse)
def deactivate_store_product(
    store_id: str,
    product_id: str,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> ProductResponse:
    store = require_store_access(store_id, ctx, db)
    try:
        product = catalog_service.deactivate_product(
            db, company_id=ctx.company.id, store_id=store.id, product_id=product_id
        )
    except CatalogError as exc:
        raise _handle_catalog_error(exc) from exc
    db.commit()
    db.refresh(product)
    return ProductResponse.model_validate(product)

