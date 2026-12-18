"""Dependencias de autenticación y autorización multi-tenant."""

from __future__ import annotations

from dataclasses import dataclass

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.security import decode_access_token
from app.db.session import get_db
from app.models.tenant import Company, CompanyMembership, Store, StoreMembership
from app.models.user import RefreshSession, User
from app.services.auth_service import ensure_utc, get_active_company_context

_bearer_scheme = HTTPBearer(auto_error=False)


@dataclass(slots=True)
class AuthContext:
    """Contexto autenticado y verificado en servidor para cada petición."""

    user: User
    company: Company
    company_membership: CompanyMembership
    session_id: str


def get_auth_context(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
    db: Session = Depends(get_db),
) -> AuthContext:
    """Valida JWT, vigencia de sesión, usuario activo y pertenencia a la empresa."""
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Autenticación requerida.",
        )

    try:
        payload = decode_access_token(credentials.credentials)
    except jwt.InvalidTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado.",
        )

    user_id = str(payload["sub"])
    session_id = str(payload["sid"])
    token_version = payload["tv"]
    company_id = str(payload["cid"])

    user = db.scalar(select(User).where(User.id == user_id))
    if user is None or not user.is_active or user.token_version != token_version:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Sesión inválida o revocada.",
        )

    from app.db.base import utc_now

    session = db.scalar(
        select(RefreshSession).where(
            RefreshSession.id == session_id,
            RefreshSession.user_id == user.id,
            RefreshSession.company_id == company_id,
        )
    )
    if (
        session is None
        or session.revoked_at is not None
        or ensure_utc(session.expires_at) <= utc_now()
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Sesión expirada o cerrada.",
        )

    context = get_active_company_context(db, user_id=user.id, company_id=company_id)
    if context is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="El usuario no pertenece a una empresa activa.",
        )
    company, company_membership = context
    return AuthContext(
        user=user,
        company=company,
        company_membership=company_membership,
        session_id=session_id,
    )


def require_company_admin(
    ctx: AuthContext = Depends(get_auth_context),
) -> AuthContext:
    """Exige rol owner o admin dentro de la empresa actual."""
    if ctx.company_membership.role not in {"owner", "admin"}:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Se requieren permisos de administrador de empresa.",
        )
    return ctx


def require_store_access(
    store_id: str,
    ctx: AuthContext,
    db: Session,
) -> Store:
    """Verifica que la tienda exista en la empresa y el usuario tenga acceso."""
    store = db.scalar(
        select(Store).where(
            Store.id == store_id,
            Store.company_id == ctx.company.id,
            Store.is_active.is_(True),
        )
    )
    if store is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Tienda no encontrada en tu empresa.",
        )

    membership = db.scalar(
        select(StoreMembership).where(
            StoreMembership.store_id == store.id,
            StoreMembership.company_id == ctx.company.id,
            StoreMembership.user_id == ctx.user.id,
            StoreMembership.is_active.is_(True),
        )
    )
    if membership is None and ctx.company_membership.role not in {"owner", "admin"}:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes acceso asignado a esta tienda.",
        )
    return store
