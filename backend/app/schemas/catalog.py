"""Esquemas Pydantic para categorías y productos por tienda."""

from __future__ import annotations

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator


def _clean_required_text(value: str, label: str) -> str:
    cleaned = value.strip()
    if not cleaned:
        raise ValueError(f"{label} no puede estar vacío.")
    return cleaned


def _clean_uuid_str(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    return str(UUID(cleaned))


class CategoryCreateRequest(BaseModel):
    """Creación de categoría en una tienda."""

    id: str | None = Field(default=None, max_length=36)
    name: str = Field(..., min_length=1, max_length=100)

    @field_validator("id")
    @classmethod
    def _val_id(cls, v: str | None) -> str | None:
        return _clean_uuid_str(v)

    @field_validator("name")
    @classmethod
    def _val_name(cls, v: str) -> str:
        return _clean_required_text(v, "El nombre de categoría")


class CategoryUpdateRequest(BaseModel):
    """Renombrado o restauración lógica de categoría."""

    name: str = Field(..., min_length=1, max_length=100)
    expected_version: int | None = Field(default=None, ge=1)

    @field_validator("name")
    @classmethod
    def _val_name(cls, v: str) -> str:
        return _clean_required_text(v, "El nombre de categoría")


class CategoryResponse(BaseModel):
    """Categoría serializada."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    store_id: str
    name: str
    version: int
    created_at: datetime
    updated_at: datetime
    deleted_at: datetime | None = None


class ProductCreateRequest(BaseModel):
    """Creación de producto con precio en centavos y stock inicial opcional."""

    id: str | None = Field(default=None, max_length=36)
    category_id: str | None = Field(default=None, max_length=36)
    name: str = Field(..., min_length=1, max_length=160)
    sku: str = Field(..., min_length=1, max_length=64)
    barcode: str | None = Field(default=None, max_length=64)
    unit: str = Field(default="pieza", min_length=1, max_length=32)
    quantity_scale: int = Field(default=1, ge=1, le=100000)
    sale_price_cents: int = Field(..., ge=0)
    cost_price_cents: int | None = Field(default=None, ge=0)
    initial_stock_qty: int = Field(default=0, ge=0)
    min_stock_qty: int | None = Field(default=None, ge=0)
    operation_id: str | None = Field(default=None, max_length=64)

    @field_validator("id", "category_id")
    @classmethod
    def _val_uuids(cls, v: str | None) -> str | None:
        return _clean_uuid_str(v)

    @field_validator("name")
    @classmethod
    def _val_name(cls, v: str) -> str:
        return _clean_required_text(v, "El nombre del producto")

    @field_validator("sku")
    @classmethod
    def _val_sku(cls, v: str) -> str:
        return _clean_required_text(v, "El SKU").upper()

    @field_validator("barcode")
    @classmethod
    def _val_barcode(cls, v: str | None) -> str | None:
        if v is None:
            return None
        cleaned = v.strip()
        return cleaned if cleaned else None

    @field_validator("unit")
    @classmethod
    def _val_unit(cls, v: str) -> str:
        return _clean_required_text(v, "La unidad").lower()


class ProductUpdateRequest(BaseModel):
    """Actualización de catálogo sin edición directa de existencias."""

    category_id: str | None = Field(default=None, max_length=36)
    clear_category: bool = False
    name: str | None = Field(default=None, min_length=1, max_length=160)
    sku: str | None = Field(default=None, min_length=1, max_length=64)
    barcode: str | None = Field(default=None, max_length=64)
    clear_barcode: bool = False
    unit: str | None = Field(default=None, min_length=1, max_length=32)
    quantity_scale: int | None = Field(default=None, ge=1, le=100000)
    sale_price_cents: int | None = Field(default=None, ge=0)
    cost_price_cents: int | None = Field(default=None, ge=0)
    clear_cost_price: bool = False
    min_stock_qty: int | None = Field(default=None, ge=0)
    clear_min_stock_qty: bool = False
    is_active: bool | None = None
    expected_version: int | None = Field(default=None, ge=1)
    operation_id: str | None = Field(default=None, max_length=64)

    @field_validator("category_id")
    @classmethod
    def _val_cat(cls, v: str | None) -> str | None:
        return _clean_uuid_str(v)

    @field_validator("name")
    @classmethod
    def _val_name(cls, v: str | None) -> str | None:
        return _clean_required_text(v, "El nombre") if v is not None else None

    @field_validator("sku")
    @classmethod
    def _val_sku(cls, v: str | None) -> str | None:
        return _clean_required_text(v, "El SKU").upper() if v is not None else None

    @field_validator("barcode")
    @classmethod
    def _val_barcode(cls, v: str | None) -> str | None:
        if v is None:
            return None
        cleaned = v.strip()
        return cleaned if cleaned else None

    @field_validator("unit")
    @classmethod
    def _val_unit(cls, v: str | None) -> str | None:
        return _clean_required_text(v, "La unidad").lower() if v is not None else None


class ProductResponse(BaseModel):
    """Producto serializado por tienda."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    store_id: str
    category_id: str | None = None
    name: str
    sku: str
    barcode: str | None = None
    unit: str
    quantity_scale: int
    sale_price_cents: int
    cost_price_cents: int | None = None
    stock_qty: int
    min_stock_qty: int | None = None
    needs_stock_review: bool
    is_active: bool
    version: int
    created_at: datetime
    updated_at: datetime

