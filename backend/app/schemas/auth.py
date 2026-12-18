"""Esquemas para autenticación, registro y sesiones."""

from __future__ import annotations

import re
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.core.security import validate_password_strength

USERNAME_RE = re.compile(r"^[a-z0-9][a-z0-9._-]{2,63}$")
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def _normalize_username(value: str) -> str:
    normalized = value.strip().lower()
    if not USERNAME_RE.match(normalized):
        raise ValueError(
            "El usuario debe tener entre 3 y 64 caracteres (letras, números, '.', '_' o '-')."
        )
    return normalized


class RegisterCompanyRequest(BaseModel):
    """Registro de cuenta nueva creando una empresa y su primera tienda."""

    username: str = Field(..., min_length=3, max_length=64)
    password: str = Field(..., min_length=8, max_length=128)
    full_name: str = Field(..., min_length=2, max_length=120)
    email: str | None = Field(default=None, max_length=255)
    company_name: str = Field(..., min_length=2, max_length=140)
    initial_store_name: str = Field(..., min_length=2, max_length=140)
    initial_store_code: str = Field(default="SUC-01", min_length=2, max_length=40)
    device_id: str | None = Field(default=None, max_length=120)

    @field_validator("username")
    @classmethod
    def _validate_username(cls, v: str) -> str:
        return _normalize_username(v)

    @field_validator("password")
    @classmethod
    def _validate_password(cls, v: str) -> str:
        validate_password_strength(v)
        return v

    @field_validator("email")
    @classmethod
    def _validate_email(cls, v: str | None) -> str | None:
        if v is None or v.strip() == "":
            return None
        cleaned = v.strip().lower()
        if not EMAIL_RE.match(cleaned):
            raise ValueError("Correo electrónico inválido.")
        return cleaned

    @field_validator("full_name", "company_name", "initial_store_name")
    @classmethod
    def _strip_text(cls, v: str) -> str:
        cleaned = v.strip()
        if len(cleaned) < 2:
            raise ValueError("El campo debe tener al menos 2 caracteres.")
        return cleaned

    @field_validator("initial_store_code")
    @classmethod
    def _normalize_store_code(cls, v: str) -> str:
        cleaned = v.strip().upper()
        if len(cleaned) < 2:
            raise ValueError("El código de tienda debe tener al menos 2 caracteres.")
        return cleaned


class RegisterInviteRequest(BaseModel):
    """Registro de cuenta nueva uniéndose a una empresa mediante liga de invitación."""

    invite_token: str = Field(..., min_length=16, max_length=256)
    username: str = Field(..., min_length=3, max_length=64)
    password: str = Field(..., min_length=8, max_length=128)
    full_name: str = Field(..., min_length=2, max_length=120)
    email: str | None = Field(default=None, max_length=255)
    device_id: str | None = Field(default=None, max_length=120)

    @field_validator("username")
    @classmethod
    def _validate_username(cls, v: str) -> str:
        return _normalize_username(v)

    @field_validator("password")
    @classmethod
    def _validate_password(cls, v: str) -> str:
        validate_password_strength(v)
        return v

    @field_validator("email")
    @classmethod
    def _validate_email(cls, v: str | None) -> str:
        if v is None or v.strip() == "":
            return None
        cleaned = v.strip().lower()
        if not EMAIL_RE.match(cleaned):
            raise ValueError("Correo electrónico inválido.")
        return cleaned

    @field_validator("full_name")
    @classmethod
    def _strip_full_name(cls, v: str) -> str:
        cleaned = v.strip()
        if len(cleaned) < 2:
            raise ValueError("El nombre debe tener al menos 2 caracteres.")
        return cleaned


class LoginRequest(BaseModel):
    """Inicio de sesión con usuario y contraseña."""

    username: str = Field(..., min_length=3, max_length=64)
    password: str = Field(..., min_length=1, max_length=128)
    device_id: str | None = Field(default=None, max_length=120)

    @field_validator("username")
    @classmethod
    def _normalize_user(cls, v: str) -> str:
        return v.strip().lower()


class RefreshRequest(BaseModel):
    """Solicitud de rotación de token de refresco."""

    refresh_token: str = Field(..., min_length=16, max_length=256)


class ChangePasswordRequest(BaseModel):
    """Cambio de contraseña para un usuario con sesión activa."""

    current_password: str = Field(..., min_length=1, max_length=128)
    new_password: str = Field(..., min_length=8, max_length=128)

    @field_validator("new_password")
    @classmethod
    def _validate_new_password(cls, v: str) -> str:
        validate_password_strength(v)
        return v


class ResetPasswordWithCodeRequest(BaseModel):
    """Restablece la contraseña usando un código temporal emitido por un administrador."""

    username: str = Field(..., min_length=3, max_length=64)
    reset_code: str = Field(..., min_length=4, max_length=32)
    new_password: str = Field(..., min_length=8, max_length=128)
    device_id: str | None = Field(default=None, max_length=120)

    @field_validator("username")
    @classmethod
    def _normalize_user(cls, v: str) -> str:
        return _normalize_username(v)

    @field_validator("reset_code")
    @classmethod
    def _strip_code(cls, v: str) -> str:
        cleaned = "".join(ch for ch in v.strip().upper() if ch.isalnum())
        if len(cleaned) < 4:
            raise ValueError("Código de recuperación inválido.")
        return cleaned

    @field_validator("new_password")
    @classmethod
    def _validate_new_password(cls, v: str) -> str:
        validate_password_strength(v)
        return v


class UserSummary(BaseModel):
    """Resumen público del usuario autenticado."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    username: str
    full_name: str
    email: str | None = None
    is_active: bool


class CompanySummary(BaseModel):
    """Resumen de la empresa a la que pertenece el usuario."""

    model_config = ConfigDict(from_attributes=True)

    id: str
    name: str
    slug: str
    role: str


class StoreAccessSummary(BaseModel):
    """Tienda accesible para el usuario con su rol asignado."""

    id: str
    name: str
    code: str
    address: str | None = None
    role: str
    is_active: bool


class AuthResponse(BaseModel):
    """Respuesta de autenticación con tokens y contexto multi-tenant/multi-tienda."""

    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_at: datetime
    user: UserSummary
    company: CompanySummary
    stores: list[StoreAccessSummary]


class MeResponse(BaseModel):
    """Perfil de sesión actual con empresa y tiendas disponibles."""

    user: UserSummary
    company: CompanySummary
    stores: list[StoreAccessSummary]

