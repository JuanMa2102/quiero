"""Limitador de tasa (rate limiting) en memoria por IP y ruta."""

from __future__ import annotations

import threading
import time
from collections import defaultdict, deque


class SlidingWindowRateLimiter:
    """Controla la cantidad de peticiones por ventana deslizante de 60 segundos."""

    def __init__(self) -> None:
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def allow(self, key: str, limit: int, window_seconds: int = 60) -> bool:
        """Devuelve True si la petición está dentro del límite permitido."""
        now = time.monotonic()
        cutoff = now - window_seconds
        with self._lock:
            bucket = self._hits[key]
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()
            if len(bucket) >= limit:
                return False
            bucket.append(now)
            return True

    def reset(self) -> None:
        """Limpia los contadores (útil en pruebas automatizadas)."""
        with self._lock:
            self._hits.clear()


rate_limiter = SlidingWindowRateLimiter()

