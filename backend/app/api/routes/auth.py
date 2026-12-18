"""Rutas de autenticación, registro (empresa o invitación) y gestión de sesiones."""

from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.api.deps import AuthContext, get_auth_context
from app.core.security import (
    hash_opaque_token,
    hash_password,
    verify_opaque_token_hash,
    verify_password,
)
from app.db.base import utc_now
from app.db.session import get_db
from app.models.tenant import (
    Company,
    CompanyMembership,
    Invitation,
    Store,
    StoreMembership,
)
from app.models.user import PasswordResetToken, RefreshSession, User
from app.schemas.auth import (
    AuthResponse,
    ChangePasswordRequest,
    CompanySummary,
    LoginRequest,
    MeResponse,
    RefreshRequest,
    RegisterCompanyRequest,
    RegisterInviteRequest,
    ResetPasswordWithCodeRequest,
    UserSummary,
)
from app.services.auth_service import (
    build_unique_company_slug,
    ensure_utc,
    get_accessible_stores,
    get_active_company_context,
    issue_auth_session,
    revoke_all_user_sessions,
)

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


def _assert_username_and_email_available(
    db: Session, *, username: str, email: str | None
) -> None:
    if db.scalar(select(User.id).where(User.username == username)) is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="El nombre de usuario ya está registrado.",
        )
    if email is not None:
        if db.scalar(select(User.id).where(User.email == email)) is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="El correo electrónico ya está registrado.",
            )


@router.post(
    "/register-company",
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_with_company(
    payload: RegisterCompanyRequest,
    db: Session = Depends(get_db),
) -> AuthResponse:
    """Crea una cuenta nueva junto con su empresa y tienda inicial."""
    _assert_username_and_email_available(
        db, username=payload.username, email=payload.email
    )

    user = User(
        username=payload.username,
        email=payload.email,
        full_name=payload.full_name,
        password_hash=hash_password(payload.password),
        is_active=True,
    )
    company = Company(
        name=payload.company_name,
        slug=build_unique_company_slug(db, payload.company_name),
        is_active=True,
    )
    db.add_all([user, company])
    db.flush()

    company_membership = CompanyMembership(
        company_id=company.id,
        user_id=user.id,
        role="owner",
        is_active=True,
    )
    initial_store = Store(
        company_id=company.id,
        name=payload.initial_store_name,
        code=payload.initial_store_code,
        is_active=True,
    )
    db.add_all([company_membership, initial_store])
    db.flush()

    store_membership = StoreMembership(
        company_id=company.id,
        store_id=initial_store.id,
        user_id=user.id,
        role="manager",
        is_active=True,
    )
    db.add(store_membership)
    db.flush()

    auth_response = issue_auth_session(
        db,
        user=user,
        company=company,
        company_role="owner",
        device_id=payload.device_id,
    )
    db.commit()
    return auth_response


@router.post(
    "/register-invite",
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
)
def register_with_invitation(
    payload: RegisterInviteRequest,
    db: Session = Depends(get_db),
) -> AuthResponse:
    """Crea una cuenta nueva y la vincula a la empresa/tiendas de la invitación."""
    _assert_username_and_email_available(
        db, username=payload.username, email=payload.email
    )

    token_hash = hash_opaque_token(payload.invite_token.strip())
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
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La liga de invitación es inválida, expiró o ya fue utilizada.",
        )

    company = db.scalar(
        select(Company).where(
            Company.id == invitation.company_id,
            Company.is_active.is_(True),
        )
    )
    if company is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La empresa de la invitación no está activa.",
        )

    stores = list(
        db.scalars(
            select(Store).where(
                Store.company_id == company.id,
                Store.id.in_(invitation.store_ids),
                Store.is_active.is_(True),
            )
        )
    )
    if not stores:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La invitación no tiene tiendas activas disponibles.",
        )

    claim_result = db.execute(
        update(Invitation)
        .where(
            Invitation.id == invitation.id,
            Invitation.revoked_at.is_(None),
            Invitation.uses_count < Invitation.max_uses,
        )
        .values(uses_count=Invitation.uses_count + 1)
    )
    if claim_result.rowcount != 1:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="La invitación alcanzó el límite de usos.",
        )

    user = User(
        username=payload.username,
        email=payload.email,
        full_name=payload.full_name,
        password_hash=hash_password(payload.password),
        is_active=True,
    )
    db.add(user)
    db.flush()

    company_membership = CompanyMembership(
        company_id=company.id,
        user_id=user.id,
        role=invitation.company_role,
        is_active=True,
    )
    db.add(company_membership)

    for store in stores:
        db.add(
            StoreMembership(
                company_id=company.id,
                store_id=store.id,
                user_id=user.id,
                role=invitation.store_role,
                is_active=True,
            )
        )
    db.flush()

    auth_response = issue_auth_session(
        db,
        user=user,
        company=company,
        company_role=invitation.company_role,
        device_id=payload.device_id,
    )
    db.commit()
    return auth_response


@router.post("/login", response_model=AuthResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> AuthResponse:
    """Autentica por usuario y contraseña devolviendo tokens y tiendas asignadas."""
    user = db.scalar(select(User).where(User.username == payload.username))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario o contraseña incorrectos.",
        )
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="La cuenta está desactivada.",
        )

    context = get_active_company_context(db, user_id=user.id)
    if context is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="La cuenta no pertenece a ninguna empresa activa.",
        )
    company, membership = context

    auth_response = issue_auth_session(
        db,
        user=user,
        company=company,
        company_role=membership.role,
        device_id=payload.device_id,
    )
    db.commit()
    return auth_response


@router.post("/refresh", response_model=AuthResponse)
def refresh_session(
    payload: RefreshRequest, db: Session = Depends(get_db)
) -> AuthResponse:
    """Rota el refresh token manteniendo aislamiento de empresa y revocación."""
    token_hash = hash_opaque_token(payload.refresh_token.strip())
    session = db.scalar(
        select(RefreshSession).where(RefreshSession.token_hash == token_hash)
    )
    if session is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Sesión inválida.",
        )

    user = db.scalar(select(User).where(User.id == session.user_id))
    if user is None or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario inactivo o inexistente.",
        )

    now = datetime.now(timezone.utc)
    if session.revoked_at is not None:
        revoke_all_user_sessions(db, user=user)
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Sesión revocada; inicia sesión nuevamente.",
        )

    if ensure_utc(session.expires_at) <= now:
        session.revoked_at = now
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="La sesión expiró; inicia sesión nuevamente.",
        )

    context = get_active_company_context(
        db, user_id=user.id, company_id=session.company_id
    )
    if context is None:
        revoke_all_user_sessions(db, user=user)
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="El usuario ya no pertenece a esta empresa.",
        )
    company, membership = context

    session.revoked_at = now
    auth_response = issue_auth_session(
        db,
        user=user,
        company=company,
        company_role=membership.role,
        device_id=session.device_id,
    )
    db.commit()
    return auth_response


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> Response:
    """Cierra la sesión actual invalidando su access y refresh token."""
    db.execute(
        update(RefreshSession)
        .where(
            RefreshSession.id == ctx.session_id,
            RefreshSession.user_id == ctx.user.id,
            RefreshSession.revoked_at.is_(None),
        )
        .values(revoked_at=utc_now())
    )
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/logout-all", status_code=status.HTTP_204_NO_CONTENT)
def logout_all(
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> Response:
    """Cierra todas las sesiones activas del usuario en todos sus dispositivos."""
    revoke_all_user_sessions(db, user=ctx.user)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/me", response_model=MeResponse)
def get_me(
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> MeResponse:
    """Devuelve el usuario autenticado, su empresa y las tiendas asignadas."""
    stores = get_accessible_stores(
        db, user_id=ctx.user.id, company_id=ctx.company.id
    )
    return MeResponse(
        user=UserSummary.model_validate(ctx.user),
        company=CompanySummary(
            id=ctx.company.id,
            name=ctx.company.name,
            slug=ctx.company.slug,
            role=ctx.company_membership.role,
        ),
        stores=stores,
    )


@router.post("/change-password", response_model=AuthResponse)
def change_password(
    payload: ChangePasswordRequest,
    ctx: AuthContext = Depends(get_auth_context),
    db: Session = Depends(get_db),
) -> AuthResponse:
    """Actualiza la contraseña del usuario autenticado y renueva su sesión."""
    if not verify_password(payload.current_password, ctx.user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="La contraseña actual es incorrecta.",
        )
    if payload.new_password == payload.current_password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La nueva contraseña debe ser distinta a la actual.",
        )

    ctx.user.password_hash = hash_password(payload.new_password)
    revoke_all_user_sessions(db, user=ctx.user)
    auth_response = issue_auth_session(
        db,
        user=ctx.user,
        company=ctx.company,
        company_role=ctx.company_membership.role,
    )
    db.commit()
    return auth_response


_INVALID_RECOVERY_DETAIL = "Usuario o código de recuperación inválido o expirado."
_MAX_RECOVERY_ATTEMPTS = 5


@router.post("/reset-password-with-code", response_model=AuthResponse)
def reset_password_with_code(
    payload: ResetPasswordWithCodeRequest,
    db: Session = Depends(get_db),
) -> AuthResponse:
    """Restablece la contraseña mediante código temporal emitido por un administrador."""
    user = db.scalar(select(User).where(User.username == payload.username))
    if user is None or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=_INVALID_RECOVERY_DETAIL,
        )

    now = utc_now()
    reset_token = db.scalar(
        select(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user.id,
            PasswordResetToken.used_at.is_(None),
            PasswordResetToken.revoked_at.is_(None),
        )
        .order_by(PasswordResetToken.created_at.desc())
    )
    if reset_token is None or ensure_utc(reset_token.expires_at) <= now:
        if reset_token is not None and reset_token.revoked_at is None:
            reset_token.revoked_at = now
            db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=_INVALID_RECOVERY_DETAIL,
        )

    if reset_token.attempts >= _MAX_RECOVERY_ATTEMPTS or not verify_opaque_token_hash(
        payload.reset_code, reset_token.token_hash
    ):
        reset_token.attempts += 1
        if reset_token.attempts >= _MAX_RECOVERY_ATTEMPTS:
            reset_token.revoked_at = now
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=_INVALID_RECOVERY_DETAIL,
        )

    context = get_active_company_context(
        db, user_id=user.id, company_id=reset_token.company_id
    )
    if context is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="La cuenta no pertenece a ninguna empresa activa.",
        )
    company, membership = context

    reset_token.used_at = now
    user.password_hash = hash_password(payload.new_password)
    revoke_all_user_sessions(db, user=user)
    auth_response = issue_auth_session(
        db,
        user=user,
        company=company,
        company_role=membership.role,
        device_id=payload.device_id,
    )
    db.commit()
    return auth_response
