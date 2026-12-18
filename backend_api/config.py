"""
Configuration centralisée du backend — Double support SQLite (dev) / PostgreSQL Supabase (prod),
Supabase Storage privé, sécurité JWT et paramètres réseau Render.
"""
import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "signalements.db")
UPLOAD_DIR = os.path.join(BASE_DIR, "uploads")

# Base de données : si DATABASE_URL est défini -> PostgreSQL (Supabase), sinon SQLite local
DATABASE_URL = os.environ.get("DATABASE_URL", "").strip()
IS_POSTGRES = DATABASE_URL.startswith(("postgres://", "postgresql://"))

# Environnement d'exécution (production Render vs dev local)
APP_ENV = os.environ.get("APP_ENV", os.environ.get("FLASK_ENV", "")).strip().lower()
IS_PRODUCTION = APP_ENV == "production" or IS_POSTGRES or bool(os.environ.get("RENDER", "").strip())

# Séparation stricte des données de démonstration :
# - Jamais injectées automatiquement en production
# - Activées par défaut uniquement en SQLite local (sauf SEED_DEMO_DATA=0)
_seed_env = os.environ.get("SEED_DEMO_DATA", "").strip()
if _seed_env in ("0", "1"):
    SEED_DEMO_DATA = _seed_env == "1"
else:
    SEED_DEMO_DATA = not IS_PRODUCTION

# Clés JWT & Flask (en production, toujours définir JWT_SECRET_KEY / SECRET_KEY par variables d'environnement)
SECRET_KEY = (
    os.environ.get("JWT_SECRET_KEY", "").strip()
    or os.environ.get("SECRET_KEY", "").strip()
    or ("signalement_rsi2_secret_key_2026_super_secure_32bytes" if not IS_PRODUCTION else "")
)
FLASK_SECRET_KEY = os.environ.get("SECRET_KEY", "").strip() or SECRET_KEY

PUBLIC_BASE_URL = os.environ.get("PUBLIC_BASE_URL", "").strip().rstrip("/")
JWT_TTL_SECONDS = 3600

# Supabase Storage (bucket privé côté serveur uniquement)
SUPABASE_URL = os.environ.get("SUPABASE_URL", "").strip().rstrip("/")
SUPABASE_SERVICE_ROLE_KEY = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
SUPABASE_STORAGE_BUCKET = os.environ.get("SUPABASE_STORAGE_BUCKET", "signalements-photos").strip()

# Sécurité hôtes et CORS configurables (séparés par des virgules)
ALLOWED_HOSTS = [h.strip().lower() for h in os.environ.get("ALLOWED_HOSTS", "").split(",") if h.strip()]
CORS_ALLOWED_ORIGINS = [
    o.strip() for o in os.environ.get("CORS_ALLOWED_ORIGINS", "").split(",") if o.strip()
]

# Mode réseau centralisé pour exécution locale directe (`local_http` ou `secure_https`)
APP_NETWORK_MODE = os.environ.get("APP_NETWORK_MODE", "").strip().lower()
if not APP_NETWORK_MODE:
    APP_NETWORK_MODE = "local_http" if os.environ.get("DISABLE_TLS", "0").strip() == "1" else "secure_https"
if APP_NETWORK_MODE not in {"local_http", "secure_https"}:
    raise ValueError(f"APP_NETWORK_MODE invalide : {APP_NETWORK_MODE} (attendu: local_http ou secure_https)")

# Configuration TLS / HTTPS locale (certificats conservés hors dépôt)
DEFAULT_TLS_DIR = os.path.join(os.path.expanduser("~"), ".signalement_tls")
SSL_CERT_FILE = os.environ.get("SSL_CERT_FILE", os.path.join(DEFAULT_TLS_DIR, "server.pem")).strip()
SSL_KEY_FILE = os.environ.get("SSL_KEY_FILE", os.path.join(DEFAULT_TLS_DIR, "server.key")).strip()
DISABLE_TLS = APP_NETWORK_MODE == "local_http" or os.environ.get("DISABLE_TLS", "0").strip() == "1"

MAX_UPLOAD_BYTES = 10 * 1024 * 1024  # 10 Mo par fichier
ALLOWED_IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".gif"}
ALLOWED_IMAGE_MIMES = {
    "image/jpeg",
    "image/jpg",
    "image/png",
    "image/webp",
    "image/gif",
    "application/octet-stream",
}

if not IS_POSTGRES:
    os.makedirs(UPLOAD_DIR, exist_ok=True)


def get_db_connection(row_factory=None):
    """Ouvre une connexion unifiée PostgreSQL (si DATABASE_URL) ou SQLite locale."""
    from db import open_connection

    return open_connection(DATABASE_URL, DB_PATH, row_factory=row_factory)
