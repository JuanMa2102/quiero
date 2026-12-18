"""Esquemas Pydantic para registro y sincronización de ventas."""

from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

PaymentMethod = Literal["cash", "card"]


def _clean_uuid(value: str, label: str) -> str:
    cleaned = value.strip()
    if not cleaned:
        raise ValueError(f"{label} no puede estar vacío.")
    return str(UUID(cleaned))


def _clean_optional_uuid(value: str | None, label: str) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    return str(UUID(cleaned))


def _clean_required_text(value: str, label: str) -> str:
    cleaned = value.strip()
    if not cleaned:
        raise ValueError(f"{label} no puede estar vacío.")
    return cleaned


class SaleItemInput(BaseModel):
    """Partida individual de una venta con instantánea de catálogo."""

    id: str = Field(..., max_length=36)
    product_id: str = Field(..., max_length=36)
    product_name_snapshot: str = Field(..., min_length=1, max_length=160)
    sku_snapshot: str = Field(..., min_length=1, max_length=64)
    unit_snapshot: str = Field(..., min_length=1, max_length=32)
    quantity: int = Field(..., gt=0)
    quantity_scale: int = Field(..., ge=1, le=100000)
    unit_price_cents: int = Field(..., ge=0)
    unit_cost_cents: int | None = Field(default=None, ge=0)
    subtotal_cents: int = Field(..., ge=0)

    @field_validator("id", "product_id")
    @classmethod
    def _val_uuids(cls, v: str) -> str:
        return _clean_uuid(v, "El identificador")

    @field_validator("product_name_snapshot")
    @classmethod
    def _val_name(cls, v: str) -> str:
        return _clean_required_text(v, "El nombre del producto")

    @field_validator("sku_snapshot")
    @classmethod
    def _val_sku(cls, v: str) -> str:
        return _clean_required_text(v, "El SKU").upper()

    @field_validator("unit_snapshot")
    @classmethod
    def _val_unit(cls, v: str) -> str:
        return _clean_required_text(v, "La unidad").lower()


class SaleCreateRequest(BaseModel):
    """Venta completada offline para sincronización idempotente."""

    id: str | None = Field(default=None, max_length=36)
    folio: str = Field(..., min_length=1, max_length=64)
    payment_method: PaymentMethod = "cash"
    total_cents: int = Field(..., ge=0)
    notes: str | None = Field(default=None, max_length=2000)
    created_at: datetime | None = None
    operation_id: str = Field(..., min_length=8, max_length=64)
    items: list[SaleItemInput] = Field(..., min_length=1, max_length=500)

    @field_validator("id")
    @classmethod
    def _val_id(cls, v: str | None) -> str | None:
        return _clean_optional_uuid(v, "El id de venta")

    @field_validator("folio")
    @classmethod
    def _val_folio(cls, v: str) -> str:
        return _clean_required_text(v, "El folio")

    @field_validator("notes")
    @classmethod
    def _val_notes(cls, v: str | None) -> str | None:
        if v is None:
            return None
        cleaned = v.strip()
        return cleaned if cleaned else None

    @field_validator("operation_id")
    @classmethod
    def _val_op_id(cls, v: str) -> str:
        return _clean_required_text(v, "El operation_id")


class SaleItemResponse(BaseModel):
    """Partida de venta serializada."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    store_id: str
    sale_id: str
    product_id: str
    product_name_snapshot: str
    sku_snapshot: str
    unit_snapshot: str
    quantity: int
    quantity_scale: int
    unit_price_cents: int
    unit_cost_cents: int | None = None
    subtotal_cents: int


class SaleHistoryRequest(BaseModel):
    content: str = Field(min_length=1, max_length=1000)
    created_at: datetime


class SaleNoteResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    content: str
    created_at: datetime


class SaleResponse(BaseModel):
    """Venta histórica serializada con sus partidas."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    store_id: str
    created_by_user_id: str
    created_by_user_name: str | None = None
    folio: str
    status: str
    payment_method: str = "cash"
    total_cents: int
    notes: str | None = None
    cancellation_reason: str | None = None
    operation_id: str
    created_at: datetime
    cancelled_at: datetime | None = None
    synced_at: datetime
    items: list[SaleItemResponse] = Field(default_factory=list)
    later_notes: list[SaleNoteResponse] = Field(default_factory=list)

