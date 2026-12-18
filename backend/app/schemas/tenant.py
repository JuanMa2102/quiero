"""Esquemas para empresa, tiendas, miembros e invitaciones."""

from __future__ import annotations

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator


class StoreCreateRequest(BaseModel):
    """Solicitud para crear una nueva tienda en la empresa actual."""

    name: str = Field(..., min_length=2, max_length=140)
    code: str = Field(..., min_length=2, max_length=40)
    address: str | None = Field(default=None, max_length=255)

    @field_validator("name")
    @classmethod
    def _strip_name(cls, v: str) -> str:
        cleaned = v.strip()
        if len(cleaned) < 2:
            raise ValueError("El nombre de la tienda es muy corto.")
        return cleaned

    @field_validator("code")
    @classmethod
    def _normalize_code(cls, v: str) -> str:
        cleaned = v.strip().upper()
        if len(cleaned) < 2:
            raise ValueError("El código de tienda es muy corto.")
        return cleaned


class StoreResponse(BaseModel):
    """Información de tienda."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    company_id: str
    name: str
    code: str
    address: str | None = None
    is_active: bool
    created_at: datetime


class AssignStoreMemberRequest(BaseModel):
    """Asigna un usuario de la empresa a una tienda específica."""

    user_id: str = Field(..., min_length=32, max_length=36)
    role: Literal["manager", "cashier"] = "cashier"


class StoreMemberResponse(BaseModel):
    """Miembro asignado a una tienda."""

    user_id: str
    username: str
    full_name: str
    store_id: str
    role: str
    is_active: bool


class CompanyMemberResponse(BaseModel):
    """Miembro de la empresa con la lista de tiendas asignadas."""

    user_id: str
    username: str
    full_name: str
    company_role: str
    is_active: bool
    store_ids: list[str]


class InvitationCreateRequest(BaseModel):
    """Genera una liga de invitación para una empresa y una o varias tiendas."""

    company_role: Literal["admin", "staff"] = "staff"
    store_role: Literal["manager", "cashier"] = "cashier"
    store_ids: list[str] = Field(..., min_length=1)
    max_uses: int = Field(default=1, ge=1, le=50)
    expires_in_hours: int = Field(default=72, ge=1, le=720)


class InvitationCreatedResponse(BaseModel):
    """Invitación recién creada; expone token/liga una única vez."""

    id: str
    company_id: str
    company_role: str
    store_role: str
    store_ids: list[str]
    max_uses: int
    uses_count: int
    expires_at: datetime
    invite_token: str
    invite_url: str


class InvitationListItem(BaseModel):
    """Resumen de invitación sin exponer el token secreto."""

    id: str
    company_role: str
    store_role: str
    store_ids: list[str]
    max_uses: int
    uses_count: int
    expires_at: datetime
    revoked_at: datetime | None = None
    created_at: datetime


class InvitationPreviewStore(BaseModel):
    """Tienda incluida en la previsualización de una invitación."""

    id: str
    name: str
    code: str


class InvitationPreviewResponse(BaseModel):
    """Información pública mínima al abrir una liga de invitación."""

    company_name: str
    company_role: str
    store_role: str
    stores: list[InvitationPreviewStore]
    expires_at: datetime


class PasswordResetCodeResponse(BaseModel):
    """Código temporal de un solo uso generado por un administrador para un miembro."""

    user_id: str
    username: str
    full_name: str
    reset_code: str
    expires_at: datetime
    expires_in_minutes: int

