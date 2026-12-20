"""
Utilitaires de sécurité backend P7 :
- Détection réelle des images par magic bytes (empêche les binaires déguisés en .jpg/.png).
- Rate limiting en mémoire (fenêtre glissante, thread-safe, sans Redis, compatible Render Free).
- Vérification anti-bot côté serveur (Cloudflare Turnstile optionnel par variable d'environnement).
"""
import collections
import logging
import os
import threading
import time
from typing import Optional, Tuple

import requests

logger = logging.getLogger("signalement.security")


def detect_image_mime(raw_bytes: bytes) -> Optional[Tuple[str, str]]:
    """
    Détecte le type réel d'une image via ses octets magiques.
    Retourne (mime_type, extension) ou None si le contenu n'est pas une image supportée.
    """
    if not raw_bytes or len(raw_bytes) < 12:
        return None
    if raw_bytes.startswith(b"\xff\xd8\xff"):
        return ("image/jpeg", ".jpg")
    if raw_bytes.startswith(b"\x89PNG\r\n\x1a\n"):
        return ("image/png", ".png")
    if raw_bytes[:4] == b"RIFF" and raw_bytes[8:12] == b"WEBP":
        return ("image/webp", ".webp")
    if raw_bytes[:6] in (b"GIF87a", b"GIF89a"):
        return ("image/gif", ".gif")
    return None


class SlidingWindowRateLimiter:
    """
    Limiteur de débit en mémoire à fenêtre glissante (compatible Render Free, sans Redis).
    Limite documentée : l'état est local au processus et réinitialisé à chaque redémarrage/worker.
    """

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._buckets: dict[str, collections.deque] = {}

    def allow(self, key: str, max_requests: int, window_seconds: int) -> Tuple[bool, int]:
        """
        Retourne (autorisé, retry_after_secondes).
        """
        now = time.monotonic()
        cutoff = now - window_seconds
        with self._lock:
            dq = self._buckets.get(key)
            if dq is None:
                dq = collections.deque()
                self._buckets[key] = dq
            while dq and dq[0] <= cutoff:
                dq.popleft()
            if len(dq) >= max_requests:
                retry_after = max(1, int(window_seconds - (now - dq[0])) + 1)
                return False, retry_after
            dq.append(now)
            # Nettoyage opportuniste pour borner la mémoire sur Render Free
            if len(self._buckets) > 4096:
                stale = [k for k, v in self._buckets.items() if not v or v[-1] <= cutoff]
                for k in stale[:1024]:
                    self._buckets.pop(k, None)
            return True, 0

    def reset(self) -> None:
        with self._lock:
            self._buckets.clear()


rate_limiter = SlidingWindowRateLimiter()


def is_antibot_enabled() -> bool:
    return bool(os.environ.get("TURNSTILE_SECRET_KEY", "").strip())


def verify_antibot_token(token: Optional[str], remote_ip: Optional[str] = None) -> Tuple[bool, str]:
    """
    Vérifie un jeton Cloudflare Turnstile côté serveur uniquement si TURNSTILE_SECRET_KEY est défini.
    Ne fait JAMAIS confiance à un drapeau booléen envoyé par le client (ex: captcha=true).
    """
    secret = os.environ.get("TURNSTILE_SECRET_KEY", "").strip()
    if not secret:
        # Mode non configuré : laisse passer mais documenté dans P7_SECURITY_AUDIT.md
        return True, "antibot_not_configured"
    if not token or not isinstance(token, str) or len(token.strip()) < 10:
        return False, "Jeton de vérification anti-bot manquant ou invalide."
    payload = {"secret": secret, "response": token.strip()}
    if remote_ip:
        payload["remoteip"] = remote_ip
    try:
        resp = requests.post(
            "https://challenges.cloudflare.com/turnstile/v0/siteverify",
            data=payload,
            timeout=5,
        )
        if resp.status_code != 200:
            logger.warning("Turnstile siteverify HTTP %s", resp.status_code)
            return False, "Vérification anti-bot temporairement indisponible."
        data = resp.json()
        if data.get("success") is True:
            return True, "ok"
        error_codes = data.get("error-codes") or []
        logger.warning("Turnstile échec vérification : codes=%s", error_codes)
        if "timeout-or-duplicate" in error_codes:
            return False, "Jeton anti-bot expiré ou déjà utilisé. Veuillez réessayer."
        return False, "Échec de la vérification anti-bot."
    except Exception as exc:
        logger.warning("Turnstile erreur réseau : %s", type(exc).__name__)
        return False, "Vérification anti-bot temporairement indisponible."
