"""Primitivas criptográficas, validación de contraseñas y JWT."""

from __future__ import annotations

import hashlib
import hmac
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError

from app.core.config import get_settings

JWT_ALGORITHM = "HS256"
MIN_PASSWORD_LENGTH = 8
MAX_PASSWORD_LENGTH = 128

# TODO(security): Evaluar integración con proveedores OAuth / OIDC cuando se habilite SSO.
# TODO(security): Evaluar MFA opcional para cuentas owner/admin en futuras etapas.
# TODO(security): Integrar verificación contra listas de contraseñas filtradas (HIBP k-anonymity).

_password_hasher = PasswordHasher()


def validate_password_strength(password: str) -> None:
    """Valida requisitos mínimos de longitud sin restringir tipos de caracteres."""
    if len(password) < MIN_PASSWORD_LENGTH:
        raise ValueError(
            f"La contraseña debe tener al menos {MIN_PASSWORD_LENGTH} caracteres."
        )
    if len(password) > MAX_PASSWORD_LENGTH:
        raise ValueError(
            f"La contraseña no puede exceder {MAX_PASSWORD_LENGTH} caracteres."
        )
    if password.strip() == "":
        raise ValueError("La contraseña no puede consistir únicamente en espacios.")


def hash_password(password: str) -> str:
    """Genera un hash Argon2 con sal única por usuario."""
    validate_password_strength(password)
    return _password_hasher.hash(password)


def verify_password(plain_password: str, password_hash: str) -> bool:
    """Verifica una contraseña en texto plano contra su hash Argon2."""
    if not plain_password or not password_hash:
        return False
    try:
        return _password_hasher.verify(password_hash, plain_password)
    except VerifyMismatchError:
        return False


_RECOVERY_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


def generate_opaque_token(num_bytes: int = 32) -> str:
    """Genera un token aleatorio criptográficamente seguro (URL-safe)."""
    return secrets.token_urlsafe(num_bytes)


def generate_recovery_code(length: int = 8) -> str:
    """Genera un código temporal legible (XXXX-XXXX) sin caracteres ambiguos."""
    raw = "".join(secrets.choice(_RECOVERY_CODE_ALPHABET) for _ in range(length))
    if length == 8:
        return f"{raw[:4]}-{raw[4:]}"
    return raw


def normalize_recovery_code(code: str) -> str:
    """Normaliza un código de recuperación quitando guiones y espacios."""
    return "".join(ch for ch in code.strip().upper() if ch.isalnum())


def hash_opaque_token(token: str) -> str:
    """Calcula SHA-256 hex para almacenar tokens de sesión o invitación sin texto plano."""
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def verify_opaque_token_hash(token: str, expected_hash: str) -> bool:
    """Compara en tiempo constante un token opaco con su hash almacenado."""
    computed = hash_opaque_token(token)
    return hmac.compare_digest(computed, expected_hash)


def create_access_token(
    *,
    user_id: str,
    session_id: str,
    token_version: int,
    company_id: str,
) -> tuple[str, datetime]:
    """Crea un JWT de acceso firmado con algoritmo HS256 y expiración explícita."""
    settings = get_settings()
    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(minutes=settings.access_token_expire_minutes)
    payload: dict[str, Any] = {
        "sub": user_id,
        "sid": session_id,
        "tv": token_version,
        "cid": company_id,
        "type": "access",
        "iat": int(now.timestamp()),
        "exp": int(expires_at.timestamp()),
    }
    encoded = jwt.encode(payload, settings.jwt_secret_key, algorithm=JWT_ALGORITHM)
    return encoded, expires_at


def decode_access_token(token: str) -> dict[str, Any]:
    """Verifica un JWT fijando explícitamente el algoritmo permitido."""
    settings = get_settings()
    payload = jwt.decode(
        token,
        settings.jwt_secret_key,
        algorithms=[JWT_ALGORITHM],
        options={"require": ["sub", "sid", "tv", "cid", "exp", "type"]},
    )
    if payload.get("type") != "access":
        raise jwt.InvalidTokenError("Tipo de token inválido.")
    return payload

