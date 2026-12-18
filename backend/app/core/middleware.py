"""Middlewares de cabeceras de seguridad y rate limiting HTTP."""

from __future__ import annotations

from fastapi import Request, Response
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint

from app.core.config import get_settings
from app.core.rate_limit import rate_limiter


def _client_key(request: Request) -> str:
    if request.client and request.client.host:
        return request.client.host
    return "unknown"


class SecurityHeadersAndRateLimitMiddleware(BaseHTTPMiddleware):
    """Aplica cabeceras defensivas y límites de peticiones por endpoint."""

    async def dispatch(
        self, request: Request, call_next: RequestResponseEndpoint
    ) -> Response:
        settings = get_settings()
        path = request.url.path
        client_ip = _client_key(request)

        is_health_route = path in {"/health", "/ready"}
        is_auth_route = path.startswith("/api/v1/auth") or "/invitations/" in path
        if not is_health_route:
            limit = (
                settings.rate_limit_auth_per_minute
                if is_auth_route
                else settings.rate_limit_api_per_minute
            )
            bucket_name = "auth" if is_auth_route else "api"
            if not rate_limiter.allow(f"{bucket_name}:{client_ip}", limit=limit):
                return JSONResponse(
                    status_code=429,
                    content={
                        "detail": "Demasiadas solicitudes. Intenta de nuevo en un minuto."
                    },
                )

        response = await call_next(request)
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["X-Frame-Options"] = "DENY"
        response.headers["Content-Security-Policy"] = (
            "default-src 'none'; frame-ancestors 'none'"
        )
        response.headers["Permissions-Policy"] = (
            "camera=(), microphone=(), geolocation=()"
        )
        if is_auth_route:
            response.headers["Cache-Control"] = "no-store"
        return response

