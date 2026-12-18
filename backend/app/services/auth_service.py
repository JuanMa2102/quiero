"""Lógica compartida de autenticación, contexto multi-tenant y revocación."""

from __future__ import annotations

import re
import secrets
from datetime import datetime, timedelta, timezone

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.security import (
    create_access_token,
    generate_opaque_token,
    hash_opaque_token,
)
from app.db.base import utc_now
from app.models.tenant import Company, CompanyMembership, Store, StoreMembership
from app.models.user import RefreshSession, User
from app.schemas.auth import (
    AuthResponse,
    CompanySummary,
    StoreAccessSummary,
    UserSummary,
)

_SLUG_CLEAN_RE = re.compile(r"[^a-z0-9]+")


def ensure_utc(dt: datetime) -> datetime:
    """Normaliza datetimes naive (p. ej. SQLite) a UTC con zona horaria."""
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def build_unique_company_slug(db: Session, company_name: str) -> str:
    """Genera un slug único y legible para una empresa nueva."""
    base = _SLUG_CLEAN_RE.sub("-", company_name.strip().lower()).strip("-")
    if not base:
        base = "empresa"
    base = base[:120]
    candidate = base
    while db.scalar(select(Company.id).where(Company.slug == candidate)) is not None:
        candidate = f"{base[:110]}-{secrets.token_hex(3)}"
    return candidate


def get_accessible_stores(
    db: Session, *, user_id: str, company_id: str
) -> list[StoreAccessSummary]:
    """Devuelve las tiendas activas asignadas al usuario dentro de la empresa."""
    stmt = (
        select(Store, StoreMembership.role)
        .join(StoreMembership, StoreMembership.store_id == Store.id)
        .where(
            StoreMembership.user_id == user_id,
            StoreMembership.company_id == company_id,
            StoreMembership.is_active.is_(True),
            Store.company_id == company_id,
            Store.is_active.is_(True),
        )
        .order_by(Store.name.asc())
    )
    rows = db.execute(stmt).all()
    return [
        StoreAccessSummary(
            id=store.id,
            name=store.name,
            code=store.code,
            address=store.address,
            role=role,
            is_active=store.is_active,
        )
        for store, role in rows
    ]


def issue_auth_session(
    db: Session,
    *,
    user: User,
    company: Company,
    company_role: str,
    device_id: str | None = None,
) -> AuthResponse:
    """Crea una sesión persistida y emite access + refresh tokens."""
    settings = get_settings()
    raw_refresh = generate_opaque_token(32)
    refresh_expires = utc_now() + timedelta(days=settings.refresh_token_expire_days)
    session = RefreshSession(
        user_id=user.id,
        company_id=company.id,
        token_hash=hash_opaque_token(raw_refresh),
        device_id=device_id,
        expires_at=refresh_expires,
    )
    db.add(session)
    db.flush()

    access_token, access_expires = create_access_token(
        user_id=user.id,
        session_id=session.id,
        token_version=user.token_version,
        company_id=company.id,
    )
    stores = get_accessible_stores(db, user_id=user.id, company_id=company.id)
    return AuthResponse(
        access_token=access_token,
        refresh_token=raw_refresh,
        expires_at=access_expires,
        user=UserSummary.model_validate(user),
        company=CompanySummary(
            id=company.id,
            name=company.name,
            slug=company.slug,
            role=company_role,
        ),
        stores=stores,
    )


def revoke_all_user_sessions(db: Session, *, user: User) -> None:
    """Invalida inmediatamente todos los access y refresh tokens del usuario."""
    now = utc_now()
    user.token_version += 1
    db.execute(
        update(RefreshSession)
        .where(
            RefreshSession.user_id == user.id,
            RefreshSession.revoked_at.is_(None),
        )
        .values(revoked_at=now)
    )


def get_active_company_context(
    db: Session, *, user_id: str, company_id: str | None = None
) -> tuple[Company, CompanyMembership] | None:
    """Obtiene la empresa y membresía activa verificando aislamiento del tenant."""
    stmt = (
        select(Company, CompanyMembership)
        .join(CompanyMembership, CompanyMembership.company_id == Company.id)
        .where(
            CompanyMembership.user_id == user_id,
            CompanyMembership.is_active.is_(True),
            Company.is_active.is_(True),
        )
    )
    if company_id is not None:
        stmt = stmt.where(Company.id == company_id)
    row = db.execute(stmt).first()
    if row is None:
        return None
    return row[0], row[1]

