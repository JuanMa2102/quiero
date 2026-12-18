"""Rutas multi-tenant para empresa, tiendas y asignación de usuarios."""

from __future__ import annotations

from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.api.deps import (
    AuthContext,
    get_auth_context,
    require_company_admin,
)
from app.core.security import (
    generate_recovery_code,
    hash_opaque_token,
    normalize_recovery_code,
)
from app.db.base import utc_now
from app.db.session import get_db
from app.models.tenant import CompanyMembership, Store, StoreMembership
from app.models.user import PasswordResetToken, User
from app.schemas.auth import CompanySummary
from app.schemas.tenant import (
    AssignStoreMemberRequest,
    CompanyMemberResponse,
    PasswordResetCodeResponse,
    StoreCreateRequest,
    StoreMemberResponse,
    StoreResponse,
)
from app.services.auth_service import revoke_all_user_sessions

router = APIRouter(prefix="/api/v1/company", tags=["company"])


@router.get("", response_model=CompanySummary)
def get_company(ctx: AuthContext = Depends(get_auth_context)) -> CompanySummary:
    """Devuelve el detalle de la empresa del usuario autenticado."""
    return CompanySummary(
        id=ctx.company.id,
        name=ctx.company.name,
        slug=ctx.company.slug,
        role=ctx.company_membership.role,
    )


@router.get("/stores", response_model=list[StoreResponse])
def list_company_stores(
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> list[StoreResponse]:
    """Lista las tiendas accesibles de la empresa (todas para owner/admin)."""
    if ctx.company_membership.role in {"owner", "admin"}:
        stores = list(
            db.scalars(
                select(Store)
                .where(
                    Store.company_id == ctx.company.id,
                    Store.is_active.is_(True),
                )
                .order_by(Store.name.asc())
            )
        )
    else:
        stores = list(
            db.scalars(
                select(Store)
                .join(StoreMembership, StoreMembership.store_id == Store.id)
                .where(
                    Store.company_id == ctx.company.id,
                    Store.is_active.is_(True),
                    StoreMembership.user_id == ctx.user.id,
                    StoreMembership.is_active.is_(True),
                )
                .order_by(Store.name.asc())
            )
        )
    return [StoreResponse.model_validate(store) for store in stores]


@router.post(
    "/stores",
    response_model=StoreResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_store(
    payload: StoreCreateRequest,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> StoreResponse:
    """Crea una nueva tienda dentro de la empresa y asigna acceso al creador."""
    existing = db.scalar(
        select(Store.id).where(
            Store.company_id == ctx.company.id,
            Store.code == payload.code,
        )
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Ya existe una tienda con ese código en la empresa.",
        )

    store = Store(
        company_id=ctx.company.id,
        name=payload.name,
        code=payload.code,
        address=payload.address,
        is_active=True,
    )
    db.add(store)
    db.flush()

    db.add(
        StoreMembership(
            company_id=ctx.company.id,
            store_id=store.id,
            user_id=ctx.user.id,
            role="manager",
            is_active=True,
        )
    )
    db.commit()
    db.refresh(store)
    return StoreResponse.model_validate(store)


@router.post("/stores/{store_id}/members", response_model=StoreMemberResponse)
def assign_user_to_store(
    store_id: str,
    payload: AssignStoreMemberRequest,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> StoreMemberResponse:
    """Asigna o actualiza a un usuario de la empresa en una tienda."""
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
            detail="Tienda no encontrada en la empresa.",
        )

    target_membership = db.scalar(
        select(CompanyMembership).where(
            CompanyMembership.company_id == ctx.company.id,
            CompanyMembership.user_id == payload.user_id,
            CompanyMembership.is_active.is_(True),
        )
    )
    if target_membership is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="El usuario no es miembro activo de esta empresa.",
        )

    target_user = db.scalar(
        select(User).where(User.id == payload.user_id, User.is_active.is_(True))
    )
    if target_user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado o desactivado.",
        )

    store_membership = db.scalar(
        select(StoreMembership).where(
            StoreMembership.store_id == store.id,
            StoreMembership.user_id == target_user.id,
        )
    )
    if store_membership is None:
        store_membership = StoreMembership(
            company_id=ctx.company.id,
            store_id=store.id,
            user_id=target_user.id,
            role=payload.role,
            is_active=True,
        )
        db.add(store_membership)
    else:
        store_membership.role = payload.role
        store_membership.is_active = True

    db.commit()
    return StoreMemberResponse(
        user_id=target_user.id,
        username=target_user.username,
        full_name=target_user.full_name,
        store_id=store.id,
        role=store_membership.role,
        is_active=store_membership.is_active,
    )


@router.get("/members", response_model=list[CompanyMemberResponse])
def list_company_members(
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> list[CompanyMemberResponse]:
    """Lista los miembros activos de la empresa y sus tiendas asignadas."""
    members_rows = db.execute(
        select(User, CompanyMembership.role, CompanyMembership.is_active)
        .join(CompanyMembership, CompanyMembership.user_id == User.id)
        .where(
            CompanyMembership.company_id == ctx.company.id,
            CompanyMembership.is_active.is_(True),
        )
        .order_by(User.full_name.asc())
    ).all()

    store_rows = db.execute(
        select(StoreMembership.user_id, StoreMembership.store_id).where(
            StoreMembership.company_id == ctx.company.id,
            StoreMembership.is_active.is_(True),
        )
    ).all()
    stores_by_user: dict[str, list[str]] = {}
    for uid, sid in store_rows:
        stores_by_user.setdefault(uid, []).append(sid)

    return [
        CompanyMemberResponse(
            user_id=user.id,
            username=user.username,
            full_name=user.full_name,
            company_role=role,
            is_active=is_active and user.is_active,
            store_ids=stores_by_user.get(user.id, []),
        )
        for user, role, is_active in members_rows
    ]


@router.delete(
    "/members/{user_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def remove_company_member(
    user_id: str,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> Response:
    """Remueve un usuario de la empresa e invalida todas sus sesiones activas."""
    target_membership = db.scalar(
        select(CompanyMembership).where(
            CompanyMembership.company_id == ctx.company.id,
            CompanyMembership.user_id == user_id,
            CompanyMembership.is_active.is_(True),
        )
    )
    if target_membership is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Miembro no encontrado en la empresa.",
        )

    if target_membership.role == "owner":
        if ctx.company_membership.role != "owner":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Solo un propietario puede remover a otro propietario.",
            )
        active_owners = list(
            db.scalars(
                select(CompanyMembership.id).where(
                    CompanyMembership.company_id == ctx.company.id,
                    CompanyMembership.role == "owner",
                    CompanyMembership.is_active.is_(True),
                )
            )
        )
        if len(active_owners) <= 1:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="No puedes remover al único propietario activo de la empresa.",
            )

    target_user = db.scalar(select(User).where(User.id == user_id))
    if target_user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado.",
        )

    target_membership.is_active = False
    db.execute(
        update(StoreMembership)
        .where(
            StoreMembership.company_id == ctx.company.id,
            StoreMembership.user_id == user_id,
            StoreMembership.is_active.is_(True),
        )
        .values(is_active=False)
    )
    revoke_all_user_sessions(db, user=target_user)
    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.company_id == ctx.company.id,
            PasswordResetToken.user_id == user_id,
            PasswordResetToken.used_at.is_(None),
            PasswordResetToken.revoked_at.is_(None),
        )
        .values(revoked_at=utc_now())
    )
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


_PASSWORD_RESET_MINUTES = 30


@router.post(
    "/members/{user_id}/password-reset",
    response_model=PasswordResetCodeResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_member_password_reset_code(
    user_id: str,
    ctx: AuthContext = Depends(require_company_admin),
    db: Session = Depends(get_db),
) -> PasswordResetCodeResponse:
    """Genera un código temporal de un solo uso para recuperar el acceso de un miembro."""
    target_membership = db.scalar(
        select(CompanyMembership).where(
            CompanyMembership.company_id == ctx.company.id,
            CompanyMembership.user_id == user_id,
            CompanyMembership.is_active.is_(True),
        )
    )
    if target_membership is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Miembro no encontrado en la empresa.",
        )

    if target_membership.role == "owner" and ctx.company_membership.role != "owner":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Solo un propietario puede restablecer la contraseña de otro propietario.",
        )

    target_user = db.scalar(
        select(User).where(User.id == user_id, User.is_active.is_(True))
    )
    if target_user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado o desactivado.",
        )

    now = utc_now()
    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.company_id == ctx.company.id,
            PasswordResetToken.user_id == target_user.id,
            PasswordResetToken.used_at.is_(None),
            PasswordResetToken.revoked_at.is_(None),
        )
        .values(revoked_at=now)
    )

    reset_code = generate_recovery_code(8)
    expires_at = now + timedelta(minutes=_PASSWORD_RESET_MINUTES)
    db.add(
        PasswordResetToken(
            company_id=ctx.company.id,
            user_id=target_user.id,
            created_by_user_id=ctx.user.id,
            token_hash=hash_opaque_token(normalize_recovery_code(reset_code)),
            expires_at=expires_at,
        )
    )
    db.commit()
    return PasswordResetCodeResponse(
        user_id=target_user.id,
        username=target_user.username,
        full_name=target_user.full_name,
        reset_code=reset_code,
        expires_at=expires_at,
        expires_in_minutes=_PASSWORD_RESET_MINUTES,
    )
