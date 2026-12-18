"""Esquemas de sincronización bidireccional (push/pull) por tienda."""

from __future__ import annotations

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.catalog import CategoryResponse, ProductResponse
from app.schemas.sales import SaleResponse

SyncEntityType = Literal[
    "category_create",
    "category_update",
    "category_delete",
    "product_create",
    "product_update",
    "product_deactivate",
    "product_restock",
    "sale_create",
    "sale_cancel",
    "sale_note",
    "quick_sale_section_create",
    "quick_sale_section_delete",
    "quick_sale_product_set",
    "quick_sale_favorite_set",
]


class QuickSaleSectionResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    store_id: str
    name: str
    icon_emoji: str | None = None
    sort_order: int = 0
    created_at: datetime
    updated_at: datetime
    deleted_at: datetime | None = None


class QuickSaleProductResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    product_id: str
    company_id: str
    store_id: str
    section_id: str | None = None
    is_quick_sale: bool
    updated_at: datetime


class QuickSaleUserFavoriteResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    product_id: str
    company_id: str
    store_id: str
    user_id: str
    is_favorite: bool
    applied_count: int = 0
    last_applied_at: datetime | None = None
    favorited_at: datetime | None = None
    updated_at: datetime


class ProductRestockRequest(BaseModel):
    quantity: int = Field(strict=True, gt=0, le=2_147_483_647)
    quantity_scale: int = Field(strict=True, ge=1, le=100_000)


class SyncMutationItem(BaseModel):
    """Operación individual encolada en el outbox del dispositivo."""

    operation_id: str = Field(..., min_length=8, max_length=64)
    entity_type: SyncEntityType
    entity_id: str = Field(..., min_length=32, max_length=36)
    payload: dict[str, Any] = Field(default_factory=dict)


class SyncPushRequest(BaseModel):
    """Lote de mutaciones offline pendientes de aplicar en el servidor."""

    mutations: list[SyncMutationItem] = Field(..., max_length=200)


class SyncMutationResult(BaseModel):
    """Resultado idempotente por cada operación enviada al servidor."""

    operation_id: str
    entity_type: SyncEntityType
    entity_id: str
    status: Literal["applied", "duplicate", "conflict", "rejected"]
    error: str | None = None
    category: CategoryResponse | None = None
    product: ProductResponse | None = None
    sale: SaleResponse | None = None
    products: list[ProductResponse] = Field(default_factory=list)
    quick_sale_section: QuickSaleSectionResponse | None = None
    quick_sale_product: QuickSaleProductResponse | None = None
    quick_sale_favorite: QuickSaleUserFavoriteResponse | None = None


class SyncPushResponse(BaseModel):
    """Respuesta de sincronización de subida."""

    server_time: datetime
    results: list[SyncMutationResult]


class SyncPullResponse(BaseModel):
    """Cambios autoritativos de catálogo y ventas de una tienda desde `since`."""

    server_time: datetime
    since: datetime | None = None
    categories: list[CategoryResponse]
    products: list[ProductResponse]
    sales: list[SaleResponse] = Field(default_factory=list)
    quick_sale_sections: list[QuickSaleSectionResponse] = Field(default_factory=list)
    quick_sale_products: list[QuickSaleProductResponse] = Field(default_factory=list)
    quick_sale_user_favorites: list[QuickSaleUserFavoriteResponse] = Field(
        default_factory=list
    )

