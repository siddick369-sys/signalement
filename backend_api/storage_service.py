"""
Gestion des médias (B6) : Bucket privé Supabase Storage en production / disque local en dev.
Aucune clé service_role n'est exposée au client mobile Flutter.
"""
import os
from typing import Optional, Tuple
import requests

from config import (
    SUPABASE_URL,
    SUPABASE_SERVICE_ROLE_KEY,
    SUPABASE_STORAGE_BUCKET,
    UPLOAD_DIR,
)


def is_supabase_storage_configured() -> bool:
    return bool(SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY and SUPABASE_STORAGE_BUCKET)


def _auth_headers(content_type: Optional[str] = None) -> dict:
    headers = {
        "Authorization": f"Bearer {SUPABASE_SERVICE_ROLE_KEY}",
        "apikey": SUPABASE_SERVICE_ROLE_KEY,
    }
    if content_type:
        headers["Content-Type"] = content_type
    return headers


def upload_media_bytes(raw_bytes: bytes, filename: str, content_type: str = "image/jpeg") -> str:
    """Enregistre l'image dans le bucket privé Supabase Storage ou dans UPLOAD_DIR en local."""
    safe_name = os.path.basename(filename)
    if is_supabase_storage_configured():
        endpoint = f"{SUPABASE_URL}/storage/v1/object/{SUPABASE_STORAGE_BUCKET}/{safe_name}"
        headers = _auth_headers(content_type)
        headers["x-upsert"] = "false"
        resp = requests.post(endpoint, headers=headers, data=raw_bytes, timeout=20)
        if resp.status_code not in (200, 201):
            raise RuntimeError(f"Erreur Supabase Storage upload ({resp.status_code}): {resp.text[:200]}")
        return safe_name

    os.makedirs(UPLOAD_DIR, exist_ok=True)
    filepath = os.path.join(UPLOAD_DIR, safe_name)
    with open(filepath, "wb") as fh:
        fh.write(raw_bytes)
    return safe_name


def create_signed_media_url(filename: str, expires_in: int = 3600) -> Optional[str]:
    """Génère une URL signée temporaire depuis le bucket privé Supabase Storage."""
    if not is_supabase_storage_configured():
        return None
    safe_name = os.path.basename(filename)
    endpoint = f"{SUPABASE_URL}/storage/v1/object/sign/{SUPABASE_STORAGE_BUCKET}/{safe_name}"
    resp = requests.post(
        endpoint,
        headers=_auth_headers("application/json"),
        json={"expiresIn": expires_in},
        timeout=10,
    )
    if resp.status_code != 200:
        return None
    data = resp.json()
    signed_path = data.get("signedURL") or data.get("signedUrl")
    if not signed_path:
        return None
    if signed_path.startswith("http"):
        return signed_path
    if not signed_path.startswith("/storage/v1"):
        signed_path = f"/storage/v1{signed_path if signed_path.startswith('/') else '/' + signed_path}"
    return f"{SUPABASE_URL}{signed_path}"


def fetch_private_media_bytes(filename: str) -> Optional[Tuple[bytes, str]]:
    """Télécharge les octets depuis le bucket privé Supabase Storage ou le disque local."""
    safe_name = os.path.basename(filename)
    if is_supabase_storage_configured():
        endpoint = f"{SUPABASE_URL}/storage/v1/object/authenticated/{SUPABASE_STORAGE_BUCKET}/{safe_name}"
        resp = requests.get(endpoint, headers=_auth_headers(), timeout=15)
        if resp.status_code != 200:
            return None
        ctype = resp.headers.get("Content-Type", "image/jpeg")
        return resp.content, ctype

    filepath = os.path.join(UPLOAD_DIR, safe_name)
    if not os.path.isfile(filepath):
        return None
    ext = os.path.splitext(safe_name)[1].lower()
    mime_map = {
        ".png": "image/png",
        ".webp": "image/webp",
        ".gif": "image/gif",
        ".jpg": "image/jpeg",
        ".jpeg": "image/jpeg",
    }
    with open(filepath, "rb") as fh:
        return fh.read(), mime_map.get(ext, "application/octet-stream")


def delete_media_object(filename: str) -> bool:
    """Supprime un média dans Supabase Storage privé (ou local en dev)."""
    safe_name = os.path.basename(filename)
    if not safe_name:
        return False
    if is_supabase_storage_configured():
        endpoint = f"{SUPABASE_URL}/storage/v1/object/{SUPABASE_STORAGE_BUCKET}/{safe_name}"
        resp = requests.delete(endpoint, headers=_auth_headers(), timeout=10)
        return resp.status_code in (200, 204, 404)

    filepath = os.path.join(UPLOAD_DIR, safe_name)
    if os.path.isfile(filepath):
        try:
            os.remove(filepath)
        except OSError:
            return False
    return True
