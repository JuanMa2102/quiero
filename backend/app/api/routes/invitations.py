"""Rutas para crear, previsualizar y revocar ligas de invitación."""

from __future__ import annotations

from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import AuthContext, require_company_admin
from app.core.config import get_settings
from app.core.security import generate_opaque_token, hash_opaque_token
from app.db.base import utc_now
from app.db.session import get_db
from app.models.tenant import Company, Invitation, Store
from app.schemas.tenant import (
    InvitationCreatedResponse,
    InvitationCreateRequest,
    InvitationListItem,
    InvitationPreviewResponse,
    InvitationPreviewStore,
)
from app.services.auth_service import ensure_utc

router = APIRouter(prefix="/api/v1/invitations", tags=["invitations"])


@router.post(
    "",
    response_model=InvitationCreatedResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_invitation(
    payload: InvitationCreateRequest,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> InvitationCreatedResponse:
    """Genera una liga de invitación para unirse a la empresa y tiendas elegidas."""
    unique_store_ids = list(dict.fromkeys(payload.store_ids))
    valid_stores = list(
        db.scalars(
            select(Store).where(
                Store.company_id == ctx.company.id,
                Store.id.in_(unique_store_ids),
                Store.is_active.is_(True),
            )
        )
    )
    if len(valid_stores) != len(unique_store_ids):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Una o más tiendas seleccionadas no pertenecen a la empresa o están inactivas.",
        )

    raw_token = generate_opaque_token(32)
    expires_at = utc_now() + timedelta(hours=payload.expires_in_hours)
    invitation = Invitation(
        company_id=ctx.company.id,
        created_by_user_id=ctx.user.id,
        token_hash=hash_opaque_token(raw_token),
        company_role=payload.company_role,
        store_role=payload.store_role,
        store_ids=unique_store_ids,
        max_uses=payload.max_uses,
        expires_at=expires_at,
    )
    db.add(invitation)
    db.commit()
    db.refresh(invitation)

    settings = get_settings()
    invite_url = f"{settings.invite_base_url.rstrip('/')}?token={raw_token}"
    return InvitationCreatedResponse(
        id=invitation.id,
        company_id=invitation.company_id,
        company_role=invitation.company_role,
        store_role=invitation.store_role,
        store_ids=invitation.store_ids,
        max_uses=invitation.max_uses,
        uses_count=invitation.uses_count,
        expires_at=ensure_utc(invitation.expires_at),
        invite_token=raw_token,
        invite_url=invite_url,
    )


@router.get("", response_model=list[InvitationListItem])
def list_invitations(
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> list[InvitationListItem]:
    """Lista las invitaciones de la empresa sin exponer tokens en texto plano."""
    rows = list(
        db.scalars(
            select(Invitation)
            .where(Invitation.company_id == ctx.company.id)
            .order_by(Invitation.created_at.desc())
        )
    )
    return [
        InvitationListItem(
            id=inv.id,
            company_role=inv.company_role,
            store_role=inv.store_role,
            store_ids=inv.store_ids,
            max_uses=inv.max_uses,
            uses_count=inv.uses_count,
            expires_at=ensure_utc(inv.expires_at),
            revoked_at=ensure_utc(inv.revoked_at) if inv.revoked_at else None,
            created_at=ensure_utc(inv.created_at),
        )
        for inv in rows
    ]


@router.get("/{token}/preview", response_model=InvitationPreviewResponse)
def preview_invitation(
    token: str,
    db: Session = Depends(get_db),
) -> InvitationPreviewResponse:
    """Devuelve información pública mínima de la empresa y tiendas de una invitación."""
    token_hash = hash_opaque_token(token.strip())
    invitation = db.scalar(
        select(Invitation).where(Invitation.token_hash == token_hash)
    )
    now = utc_now()
    if (
        invitation is None
        or invitation.revoked_at is not None
        or ensure_utc(invitation.expires_at) <= now
        or invitation.uses_count >= invitation.max_uses
    ):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="La invitación no existe, expiró o ya fue agotada.",
        )

    company = db.scalar(
        select(Company).where(
            Company.id == invitation.company_id,
            Company.is_active.is_(True),
        )
    )
    if company is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="La empresa asociada no está disponible.",
        )

    stores = list(
        db.scalars(
            select(Store)
            .where(
                Store.company_id == company.id,
                Store.id.in_(invitation.store_ids),
                Store.is_active.is_(True),
            )
            .order_by(Store.name.asc())
        )
    )
    return InvitationPreviewResponse(
        company_name=company.name,
        company_role=invitation.company_role,
        store_role=invitation.store_role,
        stores=[
            InvitationPreviewStore(id=s.id, name=s.name, code=s.code) for s in stores
        ],
        expires_at=ensure_utc(invitation.expires_at),
    )


@router.post("/{invitation_id}/revoke", status_code=status.HTTP_204_NO_CONTENT)
def revoke_invitation(
    invitation_id: str,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> Response:
    """Revoca una invitación activa perteneciente a la empresa."""
    invitation = db.scalar(
        select(Invitation).where(
            Invitation.id == invitation_id,
            Invitation.company_id == ctx.company.id,
        )
    )
    if invitation is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Invitación no encontrada.",
        )
    if invitation.revoked_at is None:
        invitation.revoked_at = utc_now()
        db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
