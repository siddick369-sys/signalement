"""
=============================================================
  Application de Signalement Urbain — Backend Principal
  Fonctionnalités B1-B8 + A2, A4, A5 + 12 Microservices RSI 2
  Production : Supabase PostgreSQL + Supabase Storage Privé + Render Docker
  Développement local : SQLite + stockage local
=============================================================
"""
from flask import Flask, Response, request, jsonify
from flask_cors import CORS
from urllib.parse import quote, urlparse
import base64
import csv
import datetime
import importlib
import io
import json
import os
import secrets
import uuid
import jwt

from config import (
    ALLOWED_HOSTS,
    ALLOWED_IMAGE_EXTENSIONS,
    ALLOWED_IMAGE_MIMES,
    CORS_ALLOWED_ORIGINS,
    DISABLE_TLS,
    FLASK_SECRET_KEY,
    IS_POSTGRES,
    IS_PRODUCTION,
    JWT_TTL_SECONDS,
    MAX_UPLOAD_BYTES,
    PUBLIC_BASE_URL,
    SECRET_KEY,
    SEED_DEMO_DATA,
    SSL_CERT_FILE,
    SSL_KEY_FILE,
    get_db_connection,
)
from db import hash_password, verify_password
from lifecycle import (
    PRIVILEGED_ROLES,
    STATUS_RECEIVED,
    normalize_status,
    raw_db_values_for_status,
    status_label,
    validate_transition,
)
from storage_service import (
    create_signed_media_url,
    delete_media_object,
    fetch_private_media_bytes,
    upload_media_bytes,
)
from security_utils import detect_image_mime, rate_limiter, verify_antibot_token
from p7_features import check_user_active_status, create_p7_blueprint, init_p7_sqlite

if IS_PRODUCTION and not SECRET_KEY:
    # Garde-fou : ne pas démarrer en production sans secret JWT explicite
    SECRET_KEY = os.environ.get("JWT_SECRET_KEY") or secrets.token_hex(32)
    print("WARNING: JWT_SECRET_KEY absent en environnement production — secret temporaire généré.")

app = Flask(__name__)
app.config["SECRET_KEY"] = FLASK_SECRET_KEY or SECRET_KEY
app.config["MAX_CONTENT_LENGTH"] = MAX_UPLOAD_BYTES + (2 * 1024 * 1024)

def configure_security(flask_app, is_production: bool, allowed_hosts: list, cors_origins: list):
    """Applique la politique CORS/Host stricte en production (sans wildcard '*')."""
    if is_production and not allowed_hosts:
        raise RuntimeError(
            "ALLOWED_HOSTS est obligatoire en production (ex: signalement-urbain-api.onrender.com)."
        )
    if cors_origins:
        CORS(
            flask_app,
            resources={r"/*": {"origins": cors_origins}},
            methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
            allow_headers=["Authorization", "Content-Type", "Accept"],
            expose_headers=["X-Export-Truncated", "X-Export-Limit"],
        )
    elif not is_production:
        CORS(
            flask_app,
            resources={r"/*": {"origins": "*"}},
            supports_credentials=False,
            methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
            allow_headers=["Authorization", "Content-Type", "Accept"],
            expose_headers=["X-Export-Truncated", "X-Export-Limit"],
        )
    # En production avec CORS_ALLOWED_ORIGINS vide : aucun en-tête CORS permissif '*' n'est émis
    # (les clients mobiles natifs Flutter n'utilisent pas CORS ; les navigateurs tiers sont bloqués).


configure_security(app, IS_PRODUCTION, ALLOWED_HOSTS, CORS_ALLOWED_ORIGINS)


@app.before_request
def validate_host_header():
    if not ALLOWED_HOSTS or request.path == "/health":
        return None
    req_host = (request.host or "").split(":")[0].strip().lower()
    if req_host not in ALLOWED_HOSTS:
        return jsonify({"error": "Hôte non autorisé"}), 400
    return None


# --------------- Enregistrement des 12 Microservices RSI 2 ---------------
microservices = [
    ("01_Maryam.access_control", "bp"),
    ("02_Siddick.login_form_receiver", "bp"),
    ("03_Edena.client_validator", "bp"),
    ("04_Ayouba.auth_verifier", "bp"),
    ("05_Faiza.token_issuer", "bp"),
    ("06_Julien.token_ttl", "bp"),
    ("07_Nguetche.token_session", "bp"),
    ("08_Kratos.auth_header_injector", "bp"),
    ("09_Moubeke.protected_request_sender", "bp"),
    ("10_Sakinatou.auth_middleware", "bp"),
    ("11_Ita.logout_service", "bp"),
    ("12_Tres_Simple.post_logout_blocker", "bp"),
]

for mod_name, bp_attr in microservices:
    try:
        mod = importlib.import_module(f"microservices_rsi2.{mod_name}")
        bp = getattr(mod, bp_attr)
        app.register_blueprint(bp)
    except Exception as e:
        print(f"Warning: Impossible d'enregistrer {mod_name}: {e}")


# --------------- Initialisation base (PostgreSQL Supabase / SQLite local) ---------------
def init_db():
    conn = get_db_connection()
    c = conn.cursor()

    if IS_POSTGRES:
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.users (
                id TEXT PRIMARY KEY,
                username TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                role TEXT NOT NULL DEFAULT 'citizen',
                created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
        """)
        c.execute("ALTER TABLE public.users ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'citizen'")
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.signalements (
                id TEXT PRIMARY KEY,
                type TEXT NOT NULL,
                titre TEXT NOT NULL,
                description TEXT NOT NULL,
                photo_url TEXT DEFAULT '',
                photos JSONB NOT NULL DEFAULT '[]'::jsonb,
                latitude DOUBLE PRECISION NOT NULL,
                longitude DOUBLE PRECISION NOT NULL,
                statut TEXT NOT NULL DEFAULT 'RECEIVED',
                date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW(),
                updated_at TIMESTAMPTZ,
                rejection_reason TEXT,
                resolution_photo_url TEXT,
                user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
                urgence TEXT NOT NULL DEFAULT 'faible',
                service_competent TEXT NOT NULL DEFAULT 'Mairie',
                reactions_jaime INTEGER NOT NULL DEFAULT 0,
                reactions_naime_pas INTEGER NOT NULL DEFAULT 0,
                reactions_insister INTEGER NOT NULL DEFAULT 0,
                is_synced INTEGER NOT NULL DEFAULT 1
            )
        """)
        c.execute("ALTER TABLE public.signalements ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ")
        c.execute("ALTER TABLE public.signalements ADD COLUMN IF NOT EXISTS rejection_reason TEXT")
        c.execute("ALTER TABLE public.signalements ADD COLUMN IF NOT EXISTS resolution_photo_url TEXT")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_type ON public.signalements(type)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_date_desc ON public.signalements(date_creation DESC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_user_id ON public.signalements(user_id)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_statut ON public.signalements(statut)")
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.signalement_status_history (
                id TEXT PRIMARY KEY,
                signalement_id TEXT NOT NULL REFERENCES public.signalements(id) ON DELETE CASCADE,
                previous_status TEXT,
                new_status TEXT NOT NULL,
                comment TEXT,
                reason TEXT,
                changed_by TEXT REFERENCES public.users(id) ON DELETE SET NULL,
                changed_by_role TEXT NOT NULL DEFAULT 'service',
                created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_status_history_sig_date ON public.signalement_status_history(signalement_id, created_at ASC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_status_history_created_desc ON public.signalement_status_history(created_at DESC)")
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.signalement_reactions (
                user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
                signalement_id TEXT NOT NULL REFERENCES public.signalements(id) ON DELETE CASCADE,
                reaction TEXT NOT NULL,
                PRIMARY KEY (user_id, signalement_id)
            )
        """)
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.revoked_tokens (
                jti TEXT PRIMARY KEY,
                revoked_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
        """)
        c.execute("""
            CREATE TABLE IF NOT EXISTS public.audit_logs (
                id TEXT PRIMARY KEY,
                actor_id TEXT REFERENCES public.users(id) ON DELETE SET NULL,
                actor_role TEXT NOT NULL,
                action TEXT NOT NULL,
                resource_type TEXT NOT NULL,
                resource_id TEXT NOT NULL,
                details JSONB NOT NULL DEFAULT '{}'::jsonb,
                outcome TEXT NOT NULL DEFAULT 'SUCCESS',
                created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_audit_logs_created_desc ON public.audit_logs(created_at DESC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_audit_logs_resource ON public.audit_logs(resource_type, resource_id)")
    else:
        c.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id TEXT PRIMARY KEY,
                username TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                role TEXT DEFAULT 'citizen',
                created_at TEXT
            )
        """)
        try:
            c.execute("ALTER TABLE users ADD COLUMN role TEXT DEFAULT 'citizen'")
        except Exception:
            pass
        c.execute("""
            CREATE TABLE IF NOT EXISTS signalements (
                id TEXT PRIMARY KEY,
                type TEXT,
                titre TEXT,
                description TEXT,
                photo_url TEXT,
                photos TEXT DEFAULT '[]',
                latitude REAL,
                longitude REAL,
                statut TEXT DEFAULT 'RECEIVED',
                date_creation TEXT,
                updated_at TEXT,
                rejection_reason TEXT,
                resolution_photo_url TEXT,
                user_id TEXT,
                urgence TEXT DEFAULT 'faible',
                service_competent TEXT,
                reactions_jaime INTEGER DEFAULT 0,
                reactions_naime_pas INTEGER DEFAULT 0,
                reactions_insister INTEGER DEFAULT 0,
                is_synced INTEGER DEFAULT 1
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_type ON signalements(type)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_statut ON signalements(statut)")
        for alter_stmt in (
            "ALTER TABLE signalements ADD COLUMN photos TEXT DEFAULT '[]'",
            "ALTER TABLE signalements ADD COLUMN updated_at TEXT",
            "ALTER TABLE signalements ADD COLUMN rejection_reason TEXT",
            "ALTER TABLE signalements ADD COLUMN resolution_photo_url TEXT",
        ):
            try:
                c.execute(alter_stmt)
            except Exception:
                pass
        c.execute("""
            CREATE TABLE IF NOT EXISTS signalement_status_history (
                id TEXT PRIMARY KEY,
                signalement_id TEXT NOT NULL,
                previous_status TEXT,
                new_status TEXT NOT NULL,
                comment TEXT,
                reason TEXT,
                changed_by TEXT,
                changed_by_role TEXT NOT NULL DEFAULT 'service',
                created_at TEXT NOT NULL
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_status_history_sig_date ON signalement_status_history(signalement_id, created_at ASC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_status_history_created_desc ON signalement_status_history(created_at DESC)")
        c.execute("""
            CREATE TABLE IF NOT EXISTS signalement_reactions (
                user_id TEXT,
                signalement_id TEXT,
                reaction TEXT,
                PRIMARY KEY (user_id, signalement_id)
            )
        """)
        c.execute("""
            CREATE TABLE IF NOT EXISTS revoked_tokens (
                jti TEXT PRIMARY KEY,
                revoked_at TEXT
            )
        """)
        c.execute("""
            CREATE TABLE IF NOT EXISTS audit_logs (
                id TEXT PRIMARY KEY,
                actor_id TEXT,
                actor_role TEXT NOT NULL,
                action TEXT NOT NULL,
                resource_type TEXT NOT NULL,
                resource_id TEXT NOT NULL,
                details TEXT NOT NULL DEFAULT '{}',
                outcome TEXT NOT NULL DEFAULT 'SUCCESS',
                created_at TEXT NOT NULL
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_audit_logs_created_desc ON audit_logs(created_at DESC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_audit_logs_resource ON audit_logs(resource_type, resource_id)")
        init_p7_sqlite(conn)

    # Données de démonstration STRICTEMENT réservées au mode développement local (jamais en production)
    if SEED_DEMO_DATA and not IS_PRODUCTION:
        demo_user_id = "demo-user-id-001"
        c.execute("SELECT id FROM users WHERE username=?", ("demo",))
        if not c.fetchone():
            c.execute(
                "INSERT INTO users(id, username, password_hash, created_at) VALUES(?,?,?,?)",
                (
                    demo_user_id,
                    "demo",
                    hash_password("password123"),
                    datetime.datetime.now(datetime.timezone.utc).isoformat(),
                ),
            )

        c.execute("SELECT COUNT(*) FROM signalements")
        if c.fetchone()[0] == 0:
            photos_01 = json.dumps([
                "https://picsum.photos/seed/pothole1/400/300",
                "https://picsum.photos/seed/pothole2/400/300",
            ])
            photos_02 = json.dumps([
                "https://picsum.photos/seed/dechets1/400/300",
                "https://picsum.photos/seed/dechets2/400/300",
            ])
            c.executemany(
                """
                INSERT INTO signalements
                (id, type, titre, description, photo_url, latitude, longitude, statut, date_creation,
                 user_id, urgence, service_competent, reactions_jaime, reactions_naime_pas, reactions_insister, is_synced, photos)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                [
                    (
                        "ngaoundere-01",
                        "voirie",
                        "Nid-de-poule dangereux a Baladji",
                        "Chaussee degradee pres du grand carrefour Baladji a Ngaoundere",
                        "https://picsum.photos/seed/pothole1/400/300",
                        7.32765,
                        13.58472,
                        "ouvert",
                        datetime.datetime.now(datetime.timezone.utc).isoformat(),
                        demo_user_id,
                        "critique",
                        "Mairie",
                        12,
                        1,
                        5,
                        1,
                        photos_01,
                    ),
                    (
                        "ngaoundere-02",
                        "dechets",
                        "Depot sauvage au Petit Marche",
                        "Amas d'ordures encombrant l'acces aux commerces du Petit Marche a Ngaoundere",
                        "https://picsum.photos/seed/dechets1/400/300",
                        7.32100,
                        13.57800,
                        "ouvert",
                        datetime.datetime.now(datetime.timezone.utc).isoformat(),
                        demo_user_id,
                        "moyen",
                        "Collecte des dechets",
                        8,
                        0,
                        14,
                        1,
                        photos_02,
                    ),
                ],
            )

    conn.commit()
    conn.close()


# --------------- Helpers Auth & Sérialisation ---------------
def generate_token(user_id, username):
    jti = str(uuid.uuid4())
    now = datetime.datetime.now(datetime.timezone.utc)
    payload = {
        "sub": user_id,
        "username": username,
        "jti": jti,
        "iat": now,
        "exp": now + datetime.timedelta(seconds=JWT_TTL_SECONDS),
    }
    return jwt.encode(payload, SECRET_KEY, algorithm="HS256"), jti


def is_token_revoked(jti):
    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT 1 FROM revoked_tokens WHERE jti=?", (jti,))
    r = c.fetchone()
    conn.close()
    return r is not None


def require_auth(f):
    from functools import wraps

    @wraps(f)
    def decorated(*args, **kwargs):
        auth = request.headers.get("Authorization", "")
        if not auth.startswith("Bearer "):
            return jsonify({"error": "Token manquant"}), 401
        token = auth[7:].strip()
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
            if is_token_revoked(payload["jti"]):
                return jsonify({"error": "Token révoqué"}), 401
            is_active, status_msg = check_user_active_status(payload["sub"])
            if not is_active:
                return jsonify({"error": status_msg}), 403
            request.user_id = payload["sub"]
            request.username = payload["username"]
        except jwt.ExpiredSignatureError:
            return jsonify({"error": "Token expiré"}), 401
        except jwt.InvalidTokenError:
            return jsonify({"error": "Token invalide"}), 401
        return f(*args, **kwargs)

    return decorated


def get_optional_user_id():
    auth = request.headers.get("Authorization", "")
    if auth.startswith("Bearer "):
        token = auth[7:].strip()
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
            if not is_token_revoked(payload.get("jti", "")):
                return payload.get("sub")
        except Exception:
            pass
    return None


def _base_request_url() -> str:
    if PUBLIC_BASE_URL:
        return PUBLIC_BASE_URL
    forwarded_proto = request.headers.get("X-Forwarded-Proto", "").split(",")[0].strip()
    base = request.host_url.rstrip("/")
    if forwarded_proto == "https" and base.startswith("http://"):
        base = "https://" + base[len("http://"):]
    return base


def build_media_url(filename: str) -> str:
    return f"{_base_request_url()}/api/media/{quote(os.path.basename(filename))}"


def _rewrite_media_url(url: str) -> str:
    if not isinstance(url, str):
        return ""
    for prefix in ("http://localhost:5000/uploads/", "http://127.0.0.1:5000/uploads/", "/uploads/", "/api/media/"):
        if url.startswith(prefix):
            return build_media_url(url[len(prefix):])
    parsed = urlparse(url)
    if parsed.path.startswith(("/uploads/", "/api/media/")) and parsed.hostname in ("localhost", "127.0.0.1"):
        fname = os.path.basename(parsed.path)
        return build_media_url(fname)
    return url


def _serialize_signalement_row(row: dict) -> dict:
    item = dict(row)
    if isinstance(item.get("date_creation"), datetime.datetime):
        item["date_creation"] = item["date_creation"].isoformat()
    if isinstance(item.get("updated_at"), datetime.datetime):
        item["updated_at"] = item["updated_at"].isoformat()
    if not item.get("updated_at"):
        item["updated_at"] = item.get("date_creation")
    canonical_status = normalize_status(item.get("statut"))
    item["statut"] = canonical_status
    item["status_label"] = status_label(canonical_status)
    if item.get("rejection_reason") is None:
        item["rejection_reason"] = None
    photos_raw = item.get("photos")
    if isinstance(photos_raw, list):
        parsed_list = [str(p) for p in photos_raw]
    elif isinstance(photos_raw, str) and photos_raw:
        try:
            decoded = json.loads(photos_raw)
            parsed_list = [str(p) for p in decoded] if isinstance(decoded, list) else [photos_raw]
        except Exception:
            parsed_list = [item["photo_url"]] if item.get("photo_url") else []
    else:
        parsed_list = [item["photo_url"]] if item.get("photo_url") else []

    item["photos"] = [_rewrite_media_url(p) for p in parsed_list]
    if item.get("photo_url"):
        item["photo_url"] = _rewrite_media_url(item["photo_url"])
    if item.get("resolution_photo_url"):
        item["resolution_photo_url"] = _rewrite_media_url(item["resolution_photo_url"])
    return item


def _serialize_history_row(row: dict) -> dict:
    """Sérialisation publique sûre d'un événement d'historique (sans ID utilisateur privé)."""
    created_at = row.get("created_at")
    if isinstance(created_at, datetime.datetime):
        created_at = created_at.isoformat()
    prev_raw = row.get("previous_status")
    prev_norm = normalize_status(prev_raw) if prev_raw else None
    new_norm = normalize_status(row.get("new_status"))
    return {
        "id": row.get("id"),
        "signalement_id": row.get("signalement_id"),
        "previous_status": prev_norm,
        "previous_status_label": status_label(prev_norm) if prev_norm else None,
        "new_status": new_norm,
        "new_status_label": status_label(new_norm),
        "comment": row.get("comment"),
        "reason": row.get("reason"),
        "changed_by_role": row.get("changed_by_role") or "service",
        "created_at": created_at,
    }


def _extract_media_filenames(row_dict: dict) -> list:
    candidates = []
    if row_dict.get("photo_url"):
        candidates.append(str(row_dict["photo_url"]))
    photos_raw = row_dict.get("photos")
    if isinstance(photos_raw, list):
        candidates.extend([str(p) for p in photos_raw])
    elif isinstance(photos_raw, str) and photos_raw:
        try:
            dec = json.loads(photos_raw)
            if isinstance(dec, list):
                candidates.extend([str(p) for p in dec])
        except Exception:
            pass
    names = []
    for u in candidates:
        path = urlparse(u).path if u.startswith("http") else u
        if "/api/media/" in path or "/uploads/" in path:
            fn = os.path.basename(path)
            if fn and fn not in names:
                names.append(fn)
    return names


# ==================== ROUTES SANTÉ & RACINE ====================
@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "ok",
        "mode": "production" if IS_PRODUCTION else "development",
    }), 200


@app.route("/ready", methods=["GET"])
def ready():
    try:
        conn = get_db_connection()
        c = conn.cursor()
        c.execute("SELECT 1")
        c.fetchone()
        conn.close()
        return jsonify({"status": "ready"}), 200
    except Exception:
        return jsonify({"status": "unavailable"}), 503


@app.route("/", methods=["GET"])
def index():
    return jsonify({
        "status": "online",
        "service": "API Signalement Urbain",
        "version": "1.0.0",
        "endpoints": {
            "health": "/health",
            "ready": "/ready",
            "signalements": "/api/signalements",
            "login": "/auth/login",
            "register": "/auth/register",
        },
    }), 200


# ==================== ROUTES AUTH ====================
@app.route("/auth/login", methods=["POST"])
def login():
    client_ip = request.headers.get("X-Forwarded-For", request.remote_addr or "unknown").split(",")[0].strip()
    ok, retry = rate_limiter.allow(f"login:{client_ip}", 20, 60)
    if not ok:
        return jsonify({"error": "Trop de tentatives de connexion. Réessayez plus tard."}), 429, {"Retry-After": str(retry)}

    data = request.get_json(silent=True) or {}
    ok_bot, bot_msg = verify_antibot_token(data.get("turnstile_token") or data.get("captcha_token"), client_ip)
    if not ok_bot:
        return jsonify({"error": bot_msg}), 403

    username = str(data.get("username", "")).strip()
    password = str(data.get("password", ""))
    if not username or not password:
        return jsonify({"error": "Identifiant et mot de passe requis"}), 400
    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT id, password_hash FROM users WHERE username=?", (username,))
    row = c.fetchone()
    conn.close()
    if not row or not verify_password(password, row[1]):
        return jsonify({"error": "Identifiant ou mot de passe incorrect"}), 401
    user_id = row[0]
    is_active, status_msg = check_user_active_status(user_id)
    if not is_active:
        return jsonify({"error": status_msg}), 403
    token, jti = generate_token(user_id, username)
    exp_ts = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=JWT_TTL_SECONDS)).isoformat() + "Z"
    return jsonify({
        "access_token": token,
        "token_type": "Bearer",
        "expires_in": JWT_TTL_SECONDS,
        "expires_at": exp_ts,
        "jti": jti,
        "username": username,
        "user_id": user_id,
    }), 200


@app.route("/auth/register", methods=["POST"])
def register():
    client_ip = request.headers.get("X-Forwarded-For", request.remote_addr or "unknown").split(",")[0].strip()
    ok, retry = rate_limiter.allow(f"register:{client_ip}", 10, 60)
    if not ok:
        return jsonify({"error": "Trop de tentatives d'inscription. Réessayez plus tard."}), 429, {"Retry-After": str(retry)}

    data = request.get_json(silent=True) or {}
    ok_bot, bot_msg = verify_antibot_token(data.get("turnstile_token") or data.get("captcha_token"), client_ip)
    if not ok_bot:
        return jsonify({"error": bot_msg}), 403

    username = str(data.get("username", "")).strip()
    password = str(data.get("password", ""))
    if not username or not password:
        return jsonify({"error": "Identifiant et mot de passe requis"}), 400
    if len(username) < 3:
        return jsonify({"error": "L'identifiant doit contenir au moins 3 caractères"}), 400
    if len(password) < 6:
        return jsonify({"error": "Le mot de passe doit contenir au moins 6 caractères"}), 400

    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT id FROM users WHERE username=?", (username,))
    if c.fetchone():
        conn.close()
        return jsonify({"error": "Cet identifiant est déjà utilisé. Veuillez en choisir un autre."}), 409

    new_user_id = f"user-{uuid.uuid4().hex[:12]}"
    pw_hash = hash_password(password)
    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()

    c.execute(
        "INSERT INTO users(id, username, password_hash, created_at) VALUES(?,?,?,?)",
        (new_user_id, username, pw_hash, now_iso),
    )
    conn.commit()
    conn.close()

    token, jti = generate_token(new_user_id, username)
    exp_ts = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(seconds=JWT_TTL_SECONDS)).isoformat() + "Z"
    return jsonify({
        "message": f"Compte {username} créé avec succès !",
        "access_token": token,
        "token_type": "Bearer",
        "expires_in": JWT_TTL_SECONDS,
        "expires_at": exp_ts,
        "jti": jti,
        "username": username,
        "user_id": new_user_id,
    }), 201


@app.route("/auth/verify", methods=["POST"])
def verify():
    data = request.get_json(force=True)
    username = data.get("username", "").strip()
    password = data.get("password", "")
    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT id, password_hash FROM users WHERE username=?", (username,))
    row = c.fetchone()
    conn.close()
    if not row or not verify_password(password, row[1]):
        return jsonify({"error": "Identifiants invalides"}), 401
    return jsonify({"valid": True, "user_id": row[0]}), 200


@app.route("/auth/logout", methods=["POST"])
@require_auth
def logout():
    auth = request.headers.get("Authorization", "")[7:].strip()
    payload = jwt.decode(auth, SECRET_KEY, algorithms=["HS256"])
    jti = payload["jti"]
    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()
    conn = get_db_connection()
    c = conn.cursor()
    if IS_POSTGRES:
        c.execute(
            "INSERT INTO revoked_tokens(jti, revoked_at) VALUES(?, ?) ON CONFLICT (jti) DO NOTHING",
            (jti, now_iso),
        )
    else:
        c.execute("INSERT OR IGNORE INTO revoked_tokens(jti, revoked_at) VALUES(?, ?)", (jti, now_iso))
    conn.commit()
    conn.close()
    return jsonify({"message": "Déconnexion réussie, token révoqué"}), 200


@app.route("/auth/me", methods=["GET"])
@require_auth
def me():
    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT role FROM users WHERE id=?", (request.user_id,))
    row = c.fetchone()
    conn.close()
    role = (row[0] if row and row[0] else "citizen")
    return jsonify({
        "user_id": request.user_id,
        "username": request.username,
        "role": role,
    }), 200


def _get_user_role(cursor, user_id: str) -> str:
    cursor.execute("SELECT role FROM users WHERE id=?", (user_id,))
    row = cursor.fetchone()
    if not row:
        return "citizen"
    val = row["role"] if isinstance(row, dict) else row[0]
    return val or "citizen"


def _record_audit_log(
    cursor,
    actor_id: str,
    actor_role: str,
    action: str,
    resource_type: str,
    resource_id: str,
    details: dict,
    now_iso: str,
    outcome: str = "SUCCESS",
) -> None:
    cursor.execute(
        """INSERT INTO audit_logs
           (id, actor_id, actor_role, action, resource_type, resource_id, details, outcome, created_at)
           VALUES(?,?,?,?,?,?,?,?,?)""",
        (
            str(uuid.uuid4()),
            actor_id,
            actor_role,
            action,
            resource_type,
            resource_id,
            json.dumps(details or {}, ensure_ascii=False),
            outcome,
            now_iso,
        ),
    )


# ==================== ROUTES SIGNALEMENTS ====================
SERVICE_MAP = {
    "voirie": "Mairie",
    "securite": "Police",
    "incendie": "Sapeurs-pompiers",
    "dechets": "Collecte des déchets",
    "telecom": "Opérateur téléphonique",
    "autre": "Mairie",
}


SORT_SQL_MAP = {
    "recent": "date_creation DESC",
    "oldest": "date_creation ASC",
    "urgence": "CASE LOWER(urgence) WHEN 'critique' THEN 3 WHEN 'moyen' THEN 2 ELSE 1 END DESC, date_creation DESC",
    "reactions": "(reactions_jaime + reactions_insister) DESC, date_creation DESC",
}


@app.route("/api/signalements", methods=["GET"])
def list_signalements():
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(100, max(1, int(request.args.get("per_page", 10))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page
    current_uid = get_optional_user_id()

    clauses = []
    params = []

    if request.args.get("mine") == "1":
        if not current_uid:
            return jsonify({"error": "Authentification requise pour filtrer vos signalements"}), 401
        clauses.append("user_id = ?")
        params.append(current_uid)

    status_filter = (request.args.get("status") or "").strip()
    if status_filter:
        norm = normalize_status(status_filter)
        raw_vals = raw_db_values_for_status(norm)
        ph = ",".join(["?"] * len(raw_vals))
        clauses.append(f"statut IN ({ph})")
        params.extend(raw_vals)

    type_filter = (request.args.get("type") or "").strip().lower()
    if type_filter and type_filter != "tous":
        clauses.append("LOWER(type) = ?")
        params.append(type_filter)

    urgence_filter = (request.args.get("urgence") or "").strip().lower()
    if urgence_filter:
        clauses.append("LOWER(urgence) = ?")
        params.append(urgence_filter)

    sort_key = (request.args.get("sort") or "recent").strip().lower()
    order_sql = SORT_SQL_MAP.get(sort_key, SORT_SQL_MAP["recent"])
    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute(f"SELECT COUNT(*) AS cnt FROM signalements {where_sql}", params)
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        f"SELECT * FROM signalements {where_sql} ORDER BY {order_sql} LIMIT ? OFFSET ?",
        params + [per_page, offset],
    )
    rows = [dict(r) for r in c.fetchall()]

    if current_uid and rows:
        sig_ids = [r["id"] for r in rows]
        placeholders = ",".join(["?"] * len(sig_ids))
        c.execute(
            f"SELECT signalement_id, reaction FROM signalement_reactions WHERE user_id=? AND signalement_id IN ({placeholders})",
            [current_uid] + sig_ids,
        )
        react_rows = c.fetchall()
        user_reactions = {
            (rr["signalement_id"] if isinstance(rr, dict) else rr[0]): (rr["reaction"] if isinstance(rr, dict) else rr[1])
            for rr in react_rows
        }
        for r in rows:
            r["user_reaction"] = user_reactions.get(r["id"])
    else:
        for r in rows:
            r["user_reaction"] = None

    serialized = [_serialize_signalement_row(r) for r in rows]
    conn.close()
    return jsonify({"signalements": serialized, "total": total, "page": page, "per_page": per_page}), 200


# ==================== ROUTES MÉDIAS (BUCKET PRIVÉ SUPABASE / LOCAL DEV) ====================
@app.route("/api/media/<path:filename>", methods=["GET"])
@app.route("/uploads/<path:filename>", methods=["GET"])
def serve_media(filename):
    safe_name = os.path.basename(filename)
    ext = os.path.splitext(safe_name)[1].lower()
    if ext not in ALLOWED_IMAGE_EXTENSIONS:
        return jsonify({"error": "Type de fichier non autorisé"}), 400

    # Optionnel : génération d'URL signée pour client authentifié
    if request.args.get("signed") == "1":
        uid = get_optional_user_id()
        if not uid:
            return jsonify({"error": "Authentification requise pour obtenir une URL signée"}), 401
        signed = create_signed_media_url(safe_name, expires_in=3600)
        if not signed:
            return jsonify({"error": "URL signée indisponible hors Supabase Storage"}), 404
        return jsonify({"signed_url": signed, "expires_in": 3600}), 200

    result = fetch_private_media_bytes(safe_name)
    if result is None:
        return jsonify({"error": "Média introuvable"}), 404
    raw_bytes, ctype = result
    return Response(
        raw_bytes,
        status=200,
        mimetype=ctype,
        headers={"Cache-Control": "public, max-age=300"},
    )


@app.route("/api/upload", methods=["POST"])
@require_auth
def upload_files():
    ok, retry = rate_limiter.allow(f"upload:{request.user_id}", 20, 60)
    if not ok:
        return jsonify({"error": "Trop de téléversements, veuillez patienter."}), 429, {"Retry-After": str(retry)}

    uploaded_urls = []
    uploaded_names = []

    files = request.files.getlist("photos") or request.files.getlist("file") or request.files.getlist("images")
    if not files and "file" in request.files:
        files = [request.files["file"]]

    for f in files:
        if f and f.filename:
            raw_name = os.path.basename(f.filename)
            ext = os.path.splitext(raw_name)[1].lower() or ".jpg"
            if ext not in ALLOWED_IMAGE_EXTENSIONS:
                for prev in uploaded_names:
                    delete_media_object(prev)
                return jsonify({"error": f"Extension non autorisée : {ext}"}), 400
            mime = (f.mimetype or "").lower()
            if mime and mime not in ALLOWED_IMAGE_MIMES:
                for prev in uploaded_names:
                    delete_media_object(prev)
                return jsonify({"error": f"Type MIME non autorisé : {mime}"}), 400
            content = f.read()
            if len(content) > MAX_UPLOAD_BYTES:
                for prev in uploaded_names:
                    delete_media_object(prev)
                return jsonify({"error": "Fichier trop volumineux (max 10 Mo)"}), 400
            # Validation réelle par magic bytes (corrige aussi application/octet-stream -> MIME Supabase valide)
            detected = detect_image_mime(content)
            if not detected:
                for prev in uploaded_names:
                    delete_media_object(prev)
                return jsonify({"error": "Fichier image invalide ou corrompu (JPEG, PNG, WebP ou GIF requis)."}), 400
            real_mime, real_ext = detected
            unique_filename = f"{uuid.uuid4().hex}{real_ext}"
            try:
                upload_media_bytes(content, unique_filename, content_type=real_mime)
            except Exception as exc:
                for prev in uploaded_names:
                    delete_media_object(prev)
                return jsonify({"error": f"Échec stockage image : {exc}"}), 502
            uploaded_names.append(unique_filename)
            uploaded_urls.append(build_media_url(unique_filename))

    if request.is_json:
        data = request.get_json(silent=True) or {}
        b64_list = data.get("photos", [])
        if not b64_list and data.get("image"):
            b64_list = [data.get("image")]
        for item in b64_list:
            if isinstance(item, str) and item.startswith("data:image"):
                try:
                    header, encoded = item.split(",", 1)
                    raw_bytes = base64.b64decode(encoded)
                    if len(raw_bytes) > MAX_UPLOAD_BYTES:
                        return jsonify({"error": "Image Base64 trop volumineuse (max 10 Mo)"}), 400
                    detected = detect_image_mime(raw_bytes)
                    if not detected:
                        return jsonify({"error": "Image Base64 invalide ou corrompue."}), 400
                    real_mime, real_ext = detected
                    unique_filename = f"{uuid.uuid4().hex}{real_ext}"
                    upload_media_bytes(raw_bytes, unique_filename, content_type=real_mime)
                    uploaded_names.append(unique_filename)
                    uploaded_urls.append(build_media_url(unique_filename))
                except Exception as e:
                    print(f"Erreur enregistrement image base64: {e}")
            elif isinstance(item, str) and (item.startswith("http://") or item.startswith("https://")):
                uploaded_urls.append(item)

    return jsonify({"urls": uploaded_urls, "message": f"{len(uploaded_urls)} image(s) téléversée(s) avec succès"}), 200


@app.route("/api/signalements", methods=["POST"])
@require_auth
def create_signalement():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error": "Payload JSON invalide"}), 400

    titre = str(data.get("titre", "")).strip()
    description = str(data.get("description", "")).strip()
    if not titre:
        return jsonify({"error": "Le titre du signalement est obligatoire."}), 400
    if not description:
        return jsonify({"error": "La description du signalement est obligatoire."}), 400

    type_sig = str(data.get("type", "autre")).strip().lower()
    if type_sig not in SERVICE_MAP:
        return jsonify({"error": f"Type de signalement invalide : {type_sig}"}), 400
    service = SERVICE_MAP[type_sig]

    urgence = str(data.get("urgence", "faible")).strip().lower()
    if urgence not in {"faible", "moyen", "critique"}:
        return jsonify({"error": f"Niveau d'urgence invalide : {urgence}"}), 400

    try:
        lat = float(data.get("latitude", 7.32765))
        lng = float(data.get("longitude", 13.58472))
    except (TypeError, ValueError):
        return jsonify({"error": "Coordonnées GPS invalides."}), 400
    if not (-90.0 <= lat <= 90.0) or not (-180.0 <= lng <= 180.0):
        return jsonify({"error": "Coordonnées GPS hors limites (-90..90, -180..180)."}), 400

    requested_id = str(data.get("id", "")).strip()
    sid = requested_id if requested_id else str(uuid.uuid4())
    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()

    photos = data.get("photos", [])
    if isinstance(photos, str):
        try:
            decoded_photos = json.loads(photos)
            photos = decoded_photos if isinstance(decoded_photos, list) else [photos]
        except Exception:
            photos = [photos] if photos else []
    elif not isinstance(photos, list):
        photos = []
    if not photos and data.get("photo_url"):
        photos = [str(data.get("photo_url"))]
    photo_url = str(photos[0]) if photos else str(data.get("photo_url", ""))
    photos_json = json.dumps(photos)

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()

    if requested_id:
        c.execute("SELECT * FROM signalements WHERE id=?", (requested_id,))
        existing = c.fetchone()
        if existing:
            existing_dict = _serialize_signalement_row(dict(existing))
            conn.close()
            return jsonify({
                "id": requested_id,
                "message": "Signalement déjà synchronisé",
                "service_competent": existing_dict.get("service_competent", service),
                "signalement": existing_dict,
            }), 200

    try:
        c.execute(
            """INSERT INTO signalements
               (id,type,titre,description,photo_url,photos,latitude,longitude,
                statut,date_creation,updated_at,user_id,urgence,service_competent)
               VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)""",
            (
                sid,
                type_sig,
                titre,
                description,
                photo_url,
                photos_json,
                lat,
                lng,
                STATUS_RECEIVED,
                now_iso,
                now_iso,
                request.user_id,
                urgence,
                service,
            ),
        )
        history_id = str(uuid.uuid4())
        c.execute(
            """INSERT INTO signalement_status_history
               (id, signalement_id, previous_status, new_status, comment, reason, changed_by, changed_by_role, created_at)
               VALUES(?,?,?,?,?,?,?,?,?)""",
            (
                history_id,
                sid,
                None,
                STATUS_RECEIVED,
                "Signalement reçu et enregistré par le serveur.",
                None,
                request.user_id,
                "citizen",
                now_iso,
            ),
        )
        conn.commit()
    except Exception:
        conn.rollback()
        conn.close()
        return jsonify({"error": "Erreur lors de l'enregistrement du signalement"}), 500
    conn.close()

    created_item = {
        "id": sid,
        "type": type_sig,
        "titre": titre,
        "description": description,
        "photo_url": photo_url,
        "photos": photos,
        "latitude": lat,
        "longitude": lng,
        "date_creation": now_iso,
        "updated_at": now_iso,
        "rejection_reason": None,
        "user_id": request.user_id,
        "urgence": urgence,
        "service_competent": service,
        "reactions_jaime": 0,
        "reactions_naime_pas": 0,
        "reactions_insister": 0,
        "user_reaction": None,
        "statut": STATUS_RECEIVED,
        "status_label": status_label(STATUS_RECEIVED),
    }

    return jsonify({"id": sid, "message": "Signalement créé", "service_competent": service, "signalement": created_item}), 201


@app.route("/api/signalements/<sid>", methods=["GET"])
def get_signalement(sid):
    current_uid = get_optional_user_id()
    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute("SELECT * FROM signalements WHERE id=?", (sid,))
    row = c.fetchone()
    if not row:
        conn.close()
        return jsonify({"error": "Non trouvé"}), 404
    item_dict = dict(row)
    if current_uid:
        c.execute(
            "SELECT reaction FROM signalement_reactions WHERE user_id=? AND signalement_id=?",
            (current_uid, sid),
        )
        rr = c.fetchone()
        item_dict["user_reaction"] = (rr["reaction"] if isinstance(rr, dict) else rr[0]) if rr else None
    else:
        item_dict["user_reaction"] = None
    conn.close()
    return jsonify(_serialize_signalement_row(item_dict)), 200


@app.route("/api/signalements/<sid>/history", methods=["GET"])
def get_signalement_history(sid):
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(100, max(1, int(request.args.get("per_page", 50))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute("SELECT id, statut, rejection_reason, date_creation, updated_at FROM signalements WHERE id=?", (sid,))
    sig_row = c.fetchone()
    if not sig_row:
        conn.close()
        return jsonify({"error": "Signalement introuvable"}), 404

    sig_dict = dict(sig_row)
    current_status = normalize_status(sig_dict.get("statut"))

    c.execute("SELECT COUNT(*) AS cnt FROM signalement_status_history WHERE signalement_id=?", (sid,))
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        """SELECT id, signalement_id, previous_status, new_status, comment, reason, changed_by_role, created_at
           FROM signalement_status_history
           WHERE signalement_id=?
           ORDER BY created_at ASC, id ASC
           LIMIT ? OFFSET ?""",
        (sid, per_page, offset),
    )
    rows = [dict(r) for r in c.fetchall()]
    conn.close()

    return jsonify({
        "signalement_id": sid,
        "current_status": current_status,
        "current_status_label": status_label(current_status),
        "rejection_reason": sig_dict.get("rejection_reason"),
        "is_legacy_without_history": total == 0,
        "history": [_serialize_history_row(r) for r in rows],
        "total": total,
        "page": page,
        "per_page": per_page,
    }), 200


def _is_valid_resolution_photo_url(url: str, is_production: bool) -> bool:
    if not url:
        return True
    if ".." in url:
        return False
    if url.startswith("/api/media/"):
        return len(url) > len("/api/media/")
    if url.startswith("https://"):
        return True
    if not is_production and url.startswith("http://"):
        return True
    return False


@app.route("/api/signalements/<sid>/status", methods=["PATCH"])
@require_auth
def update_signalement_status(sid):
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error": "Payload JSON invalide"}), 400

    requested_status = data.get("status") or data.get("statut")
    reason = data.get("reason")
    comment = data.get("comment")
    raw_res_photo = (data.get("resolution_photo_url") or "").strip()
    if raw_res_photo and not _is_valid_resolution_photo_url(raw_res_photo, IS_PRODUCTION):
        return jsonify({"error": "URL de photo de résolution invalide (HTTPS ou /api/media/ requis)"}), 400

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()

    # Vérification stricte du rôle en base (jamais basée uniquement sur le client ou le JWT)
    c.execute("SELECT role FROM users WHERE id=?", (request.user_id,))
    user_row = c.fetchone()
    user_role = ((user_row["role"] if isinstance(user_row, dict) else user_row[0]) if user_row else "citizen") or "citizen"
    if user_role not in PRIVILEGED_ROLES:
        conn.close()
        return jsonify({"error": "Action réservée aux administrateurs ou modérateurs habilités."}), 403

    c.execute("SELECT * FROM signalements WHERE id=?", (sid,))
    sig_row = c.fetchone()
    if not sig_row:
        conn.close()
        return jsonify({"error": "Signalement introuvable"}), 404

    sig_dict = dict(sig_row)
    curr_canonical = normalize_status(sig_dict.get("statut"))
    ok, err_msg, err_code, new_status, clean_reason, clean_comment = validate_transition(
        curr_canonical,
        requested_status,
        reason=reason,
        comment=comment,
    )
    if not ok:
        conn.close()
        return jsonify({"error": err_msg}), err_code

    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()
    raw_allowed_curr = raw_db_values_for_status(curr_canonical)
    placeholders = ",".join(["?"] * len(raw_allowed_curr))
    history_id = str(uuid.uuid4())
    resolution_photo_to_save = raw_res_photo if (new_status == "RESOLVED" and raw_res_photo) else sig_dict.get("resolution_photo_url")

    try:
        # Garde optimiste atomique anti-concurrence : échoue si le statut a changé entre-temps
        c.execute(
            f"""UPDATE signalements
                SET statut=?, updated_at=?, rejection_reason=?, resolution_photo_url=?
                WHERE id=? AND statut IN ({placeholders})""",
            [new_status, now_iso, clean_reason, resolution_photo_to_save, sid] + raw_allowed_curr,
        )
        if c.rowcount == 0:
            conn.rollback()
            conn.close()
            return jsonify({"error": "Conflit de mise à jour : le statut du signalement a déjà changé."}), 409

        c.execute(
            """INSERT INTO signalement_status_history
               (id, signalement_id, previous_status, new_status, comment, reason, changed_by, changed_by_role, created_at)
               VALUES(?,?,?,?,?,?,?,?,?)""",
            (
                history_id,
                sid,
                curr_canonical,
                new_status,
                clean_comment,
                clean_reason,
                request.user_id,
                "service",
                now_iso,
            ),
        )
        _record_audit_log(
            c,
            actor_id=request.user_id,
            actor_role=user_role,
            action="STATUS_REJECT" if new_status == "REJECTED" else "STATUS_CHANGE",
            resource_type="signalement",
            resource_id=sid,
            details={
                "from": curr_canonical,
                "to": new_status,
                **({"reason": clean_reason} if clean_reason else {}),
            },
            now_iso=now_iso,
        )
        conn.commit()
    except Exception:
        conn.rollback()
        conn.close()
        return jsonify({"error": "Erreur lors de la mise à jour du statut"}), 500

    c.execute("SELECT * FROM signalements WHERE id=?", (sid,))
    updated_row = c.fetchone()
    conn.close()

    history_entry = _serialize_history_row({
        "id": history_id,
        "signalement_id": sid,
        "previous_status": curr_canonical,
        "new_status": new_status,
        "comment": clean_comment,
        "reason": clean_reason,
        "changed_by_role": "service",
        "created_at": now_iso,
    })

    return jsonify({
        "message": f"Statut mis à jour vers '{status_label(new_status)}'",
        "signalement": _serialize_signalement_row(dict(updated_row)),
        "history_entry": history_entry,
    }), 200


@app.route("/api/signalements/<sid>", methods=["DELETE"])
@require_auth
def delete_signalement(sid):
    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute("SELECT user_id, photo_url, photos FROM signalements WHERE id=?", (sid,))
    row = c.fetchone()
    if not row:
        conn.close()
        return jsonify({"error": "Signalement introuvable"}), 404

    row_dict = dict(row)
    if row_dict.get("user_id") != request.user_id:
        conn.close()
        return jsonify({"error": "Action non autorisée : seul le créateur de ce signalement peut le supprimer."}), 403

    media_names = _extract_media_filenames(row_dict)
    try:
        c.execute("DELETE FROM signalement_status_history WHERE signalement_id=?", (sid,))
        c.execute("DELETE FROM signalement_reactions WHERE signalement_id=?", (sid,))
        c.execute("DELETE FROM signalements WHERE id=?", (sid,))
        conn.commit()
    except Exception:
        conn.rollback()
        conn.close()
        return jsonify({"error": "Erreur lors de la suppression du signalement"}), 500
    conn.close()

    for fname in media_names:
        delete_media_object(fname)

    return jsonify({"message": "Signalement supprimé avec succès", "id": sid}), 200


@app.route("/api/signalements/<sid>/reactions", methods=["POST"])
@require_auth
def react(sid):
    data = request.get_json(force=True)
    reaction = data.get("reaction")
    cols = {
        "jaime": "reactions_jaime",
        "naime_pas": "reactions_naime_pas",
        "insister": "reactions_insister",
    }
    if reaction not in cols:
        return jsonify({"error": "Réaction invalide"}), 400

    floor_fn = "GREATEST" if IS_POSTGRES else "MAX"
    conn = get_db_connection()
    c = conn.cursor()

    c.execute("SELECT id FROM signalements WHERE id=?", (sid,))
    if not c.fetchone():
        conn.close()
        return jsonify({"error": "Signalement introuvable"}), 404

    c.execute(
        "SELECT reaction FROM signalement_reactions WHERE user_id=? AND signalement_id=?",
        (request.user_id, sid),
    )
    existing = c.fetchone()

    current_reaction = None
    if existing:
        old_reaction = existing[0]
        if old_reaction == reaction:
            c.execute(
                f"UPDATE signalements SET {cols[old_reaction]} = {floor_fn}(0, {cols[old_reaction]} - 1) WHERE id=?",
                (sid,),
            )
            c.execute(
                "DELETE FROM signalement_reactions WHERE user_id=? AND signalement_id=?",
                (request.user_id, sid),
            )
            action_desc = "retirée"
            current_reaction = None
        else:
            c.execute(
                f"UPDATE signalements SET {cols[old_reaction]} = {floor_fn}(0, {cols[old_reaction]} - 1) WHERE id=?",
                (sid,),
            )
            c.execute(
                f"UPDATE signalements SET {cols[reaction]} = {cols[reaction]} + 1 WHERE id=?",
                (sid,),
            )
            c.execute(
                "UPDATE signalement_reactions SET reaction=? WHERE user_id=? AND signalement_id=?",
                (reaction, request.user_id, sid),
            )
            action_desc = "modifiée"
            current_reaction = reaction
    else:
        c.execute(
            f"UPDATE signalements SET {cols[reaction]} = {cols[reaction]} + 1 WHERE id=?",
            (sid,),
        )
        c.execute(
            "INSERT INTO signalement_reactions (user_id, signalement_id, reaction) VALUES (?, ?, ?)",
            (request.user_id, sid, reaction),
        )
        action_desc = "enregistrée"
        current_reaction = reaction

    conn.commit()

    conn.row_factory = True
    c2 = conn.cursor()
    c2.execute(
        "SELECT reactions_jaime, reactions_naime_pas, reactions_insister FROM signalements WHERE id=?",
        (sid,),
    )
    updated_counts = dict(c2.fetchone())
    conn.close()

    return jsonify({
        "message": f"Réaction '{reaction}' {action_desc} avec succès",
        "user_reaction": current_reaction,
        "reactions_jaime": updated_counts["reactions_jaime"],
        "reactions_naime_pas": updated_counts["reactions_naime_pas"],
        "reactions_insister": updated_counts["reactions_insister"],
    }), 200


@app.route("/api/protected-test", methods=["GET"])
@require_auth
def protected_test():
    return jsonify({"message": f"Accès autorisé pour {request.username}"}), 200


# ==================== ROUTES P2 — ADMINISTRATION & MODÉRATION ====================
@app.route("/api/admin/stats", methods=["GET"])
@require_auth
def admin_stats():
    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    role = _get_user_role(c, request.user_id)
    if role not in PRIVILEGED_ROLES:
        conn.close()
        return jsonify({"error": "Accès réservé aux modérateurs et administrateurs."}), 403

    c.execute("SELECT COUNT(*) AS cnt FROM signalements")
    total_row = c.fetchone()
    total = total_row["cnt"] if isinstance(total_row, dict) else total_row[0]

    c.execute("SELECT statut, COUNT(*) AS cnt FROM signalements GROUP BY statut")
    by_status = {
        "RECEIVED": 0,
        "UNDER_REVIEW": 0,
        "IN_PROGRESS": 0,
        "RESOLVED": 0,
        "REJECTED": 0,
    }
    for r in c.fetchall():
        st_raw = r["statut"] if isinstance(r, dict) else r[0]
        cnt = r["cnt"] if isinstance(r, dict) else r[1]
        norm = normalize_status(st_raw)
        by_status[norm] = by_status.get(norm, 0) + int(cnt)

    c.execute("SELECT urgence, COUNT(*) AS cnt FROM signalements GROUP BY urgence")
    by_urgence = {"faible": 0, "moyen": 0, "critique": 0}
    for r in c.fetchall():
        urg = (r["urgence"] if isinstance(r, dict) else r[0]) or "faible"
        cnt = r["cnt"] if isinstance(r, dict) else r[1]
        by_urgence[str(urg).lower()] = int(cnt)

    c.execute(
        "SELECT COUNT(*) AS cnt FROM signalements WHERE urgence=? AND statut NOT IN ('RESOLVED', 'REJECTED')",
        ("critique",),
    )
    urg_row = c.fetchone()
    urgent_open = urg_row["cnt"] if isinstance(urg_row, dict) else urg_row[0]

    conn.close()
    return jsonify({
        "total": int(total),
        "by_status": by_status,
        "by_urgence": by_urgence,
        "urgent_open": int(urgent_open),
    }), 200


@app.route("/api/admin/signalements", methods=["GET"])
@require_auth
def admin_list_signalements():
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(100, max(1, int(request.args.get("per_page", 20))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    role = _get_user_role(c, request.user_id)
    if role not in PRIVILEGED_ROLES:
        conn.close()
        return jsonify({"error": "Accès réservé aux modérateurs et administrateurs."}), 403

    clauses = []
    params = []

    status_filter = (request.args.get("status") or "").strip()
    if status_filter:
        norm = normalize_status(status_filter)
        raw_vals = raw_db_values_for_status(norm)
        ph = ",".join(["?"] * len(raw_vals))
        clauses.append(f"statut IN ({ph})")
        params.extend(raw_vals)

    type_filter = (request.args.get("type") or "").strip().lower()
    if type_filter:
        clauses.append("LOWER(type) = ?")
        params.append(type_filter)

    urgence_filter = (request.args.get("urgence") or "").strip().lower()
    if urgence_filter:
        clauses.append("LOWER(urgence) = ?")
        params.append(urgence_filter)

    q = (request.args.get("q") or "").strip()
    if q:
        like_val = f"%{q.lower()}%"
        clauses.append("(LOWER(titre) LIKE ? OR LOWER(description) LIKE ?)")
        params.extend([like_val, like_val])

    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""
    c.execute(f"SELECT COUNT(*) AS cnt FROM signalements {where_sql}", params)
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        f"SELECT * FROM signalements {where_sql} ORDER BY date_creation DESC LIMIT ? OFFSET ?",
        params + [per_page, offset],
    )
    rows = [_serialize_signalement_row(dict(r)) for r in c.fetchall()]
    conn.close()

    return jsonify({
        "signalements": rows,
        "total": int(total),
        "page": page,
        "per_page": per_page,
    }), 200


@app.route("/api/admin/users", methods=["GET"])
@require_auth
def admin_list_users():
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(100, max(1, int(request.args.get("per_page", 20))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    role = _get_user_role(c, request.user_id)
    if role != "admin":
        conn.close()
        return jsonify({"error": "Accès réservé aux administrateurs."}), 403

    c.execute("SELECT COUNT(*) AS cnt FROM users")
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        "SELECT id, username, role, created_at FROM users ORDER BY created_at DESC LIMIT ? OFFSET ?",
        (per_page, offset),
    )
    users = []
    for r in c.fetchall():
        d = dict(r)
        if isinstance(d.get("created_at"), datetime.datetime):
            d["created_at"] = d["created_at"].isoformat()
        d["role"] = d.get("role") or "citizen"
        users.append(d)
    conn.close()

    return jsonify({
        "users": users,
        "total": int(total),
        "page": page,
        "per_page": per_page,
    }), 200


@app.route("/api/admin/users/<uid>/role", methods=["PATCH"])
@require_auth
def admin_update_user_role(uid):
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error": "Payload JSON invalide"}), 400
    new_role = str(data.get("role", "")).strip().lower()
    if new_role not in {"citizen", "moderator", "admin"}:
        return jsonify({"error": "Rôle invalide (attendu : citizen, moderator ou admin)"}), 400

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    actor_role = _get_user_role(c, request.user_id)
    if actor_role != "admin":
        conn.close()
        return jsonify({"error": "Accès réservé aux administrateurs."}), 403

    if uid == request.user_id:
        conn.close()
        return jsonify({"error": "Vous ne pouvez pas modifier votre propre rôle."}), 409

    c.execute("SELECT id, username, role FROM users WHERE id=?", (uid,))
    target = c.fetchone()
    if not target:
        conn.close()
        return jsonify({"error": "Utilisateur introuvable"}), 404

    old_role = (target["role"] if isinstance(target, dict) else target[2]) or "citizen"
    if old_role == new_role:
        conn.close()
        return jsonify({"error": f"L'utilisateur possède déjà le rôle '{new_role}'."}), 409

    if old_role == "admin" and new_role != "admin":
        c.execute("SELECT COUNT(*) AS cnt FROM users WHERE role='admin'")
        adm_cnt_row = c.fetchone()
        adm_cnt = adm_cnt_row["cnt"] if isinstance(adm_cnt_row, dict) else adm_cnt_row[0]
        if int(adm_cnt) <= 1:
            conn.close()
            return jsonify({"error": "Impossible de rétrograder le dernier administrateur actif."}), 409

    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()
    try:
        c.execute("UPDATE users SET role=? WHERE id=? AND role=?", (new_role, uid, old_role))
        if c.rowcount == 0:
            conn.rollback()
            conn.close()
            return jsonify({"error": "Conflit de mise à jour du rôle."}), 409
        _record_audit_log(
            c,
            actor_id=request.user_id,
            actor_role=actor_role,
            action="ROLE_CHANGE",
            resource_type="user",
            resource_id=uid,
            details={"old_role": old_role, "new_role": new_role},
            now_iso=now_iso,
        )
        conn.commit()
    except Exception:
        conn.rollback()
        conn.close()
        return jsonify({"error": "Erreur lors de la mise à jour du rôle"}), 500
    conn.close()

    return jsonify({
        "message": f"Rôle mis à jour vers '{new_role}'",
        "user": {"id": uid, "username": target["username"] if isinstance(target, dict) else target[1], "role": new_role},
    }), 200


@app.route("/api/admin/audit-logs", methods=["GET"])
@require_auth
def admin_list_audit_logs():
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(100, max(1, int(request.args.get("per_page", 50))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    role = _get_user_role(c, request.user_id)
    if role != "admin":
        conn.close()
        return jsonify({"error": "Accès réservé aux administrateurs."}), 403

    c.execute("SELECT COUNT(*) AS cnt FROM audit_logs")
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        """SELECT id, actor_id, actor_role, action, resource_type, resource_id, details, outcome, created_at
           FROM audit_logs
           ORDER BY created_at DESC, id DESC
           LIMIT ? OFFSET ?""",
        (per_page, offset),
    )
    logs = []
    for r in c.fetchall():
        d = dict(r)
        if isinstance(d.get("created_at"), datetime.datetime):
            d["created_at"] = d["created_at"].isoformat()
        if isinstance(d.get("details"), str):
            try:
                d["details"] = json.loads(d["details"])
            except Exception:
                pass
        logs.append(d)
    conn.close()

    return jsonify({
        "logs": logs,
        "total": int(total),
        "page": page,
        "per_page": per_page,
    }), 200


# ==================== ROUTES P3 — NOTIFICATIONS & EXPORT CSV ====================
@app.route("/api/notifications", methods=["GET"])
@require_auth
def get_user_notifications():
    """Notifie à la demande l'utilisateur connecté des changements de statut sur ses dossiers."""
    try:
        page = max(1, int(request.args.get("page", 1)))
        per_page = min(50, max(1, int(request.args.get("per_page", 20))))
    except (TypeError, ValueError):
        return jsonify({"error": "Paramètres de pagination invalides"}), 400
    offset = (page - 1) * per_page

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute(
        """SELECT h.id, h.signalement_id, s.titre AS signalement_titre,
                  h.previous_status, h.new_status, h.comment, h.reason, h.created_at
           FROM signalement_status_history h
           JOIN signalements s ON s.id = h.signalement_id
           WHERE s.user_id = ? AND h.previous_status IS NOT NULL
           ORDER BY h.created_at DESC, h.id DESC
           LIMIT ? OFFSET ?""",
        (request.user_id, per_page, offset),
    )
    rows = []
    for r in c.fetchall():
        d = dict(r)
        if isinstance(d.get("created_at"), datetime.datetime):
            d["created_at"] = d["created_at"].isoformat()
        d["previous_status_label"] = status_label(d.get("previous_status"))
        d["new_status_label"] = status_label(d.get("new_status"))
        rows.append(d)
    conn.close()

    return jsonify({"notifications": rows, "page": page, "per_page": per_page}), 200


def _csv_safe(val) -> str:
    s = "" if val is None else str(val)
    if s and s[0] in ("=", "+", "-", "@", "\t", "\r"):
        return "'" + s
    return s


@app.route("/api/admin/signalements/export", methods=["GET"])
@require_auth
def admin_export_signalements_csv():
    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    role = _get_user_role(c, request.user_id)
    if role != "admin":
        conn.close()
        return jsonify({"error": "Export CSV réservé aux administrateurs."}), 403

    clauses = []
    params = []

    status_filter = (request.args.get("status") or "").strip()
    if status_filter:
        norm = normalize_status(status_filter)
        raw_vals = raw_db_values_for_status(norm)
        ph = ",".join(["?"] * len(raw_vals))
        clauses.append(f"statut IN ({ph})")
        params.extend(raw_vals)

    type_filter = (request.args.get("type") or "").strip().lower()
    if type_filter:
        clauses.append("LOWER(type) = ?")
        params.append(type_filter)

    urgence_filter = (request.args.get("urgence") or "").strip().lower()
    if urgence_filter:
        clauses.append("LOWER(urgence) = ?")
        params.append(urgence_filter)

    q = (request.args.get("q") or "").strip()
    if q:
        like_val = f"%{q.lower()}%"
        clauses.append("(LOWER(titre) LIKE ? OR LOWER(description) LIKE ?)")
        params.extend([like_val, like_val])

    export_limit = 2000
    where_sql = f"WHERE {' AND '.join(clauses)}" if clauses else ""
    c.execute(
        f"""SELECT id, type, titre, statut, urgence, service_competent, latitude, longitude,
                   date_creation, updated_at, rejection_reason
            FROM signalements {where_sql}
            ORDER BY date_creation DESC
            LIMIT ?""",
        params + [export_limit + 1],
    )
    rows = [dict(r) for r in c.fetchall()]
    is_truncated = len(rows) > export_limit
    if is_truncated:
        rows = rows[:export_limit]

    now_iso = datetime.datetime.now(datetime.timezone.utc).isoformat()
    try:
        _record_audit_log(
            c,
            actor_id=request.user_id,
            actor_role=role,
            action="CSV_EXPORT",
            resource_type="signalement",
            resource_id="bulk",
            details={
                "count": len(rows),
                "status": status_filter or "all",
                "truncated": is_truncated,
            },
            now_iso=now_iso,
        )
        conn.commit()
    except Exception:
        conn.rollback()
        conn.close()
        return jsonify({"error": "Échec de la journalisation d'audit : export annulé."}), 500
    conn.close()

    buf = io.StringIO()
    buf.write("\ufeff")
    writer = csv.writer(buf)
    writer.writerow([
        "id", "type", "titre", "statut", "urgence", "service_competent",
        "latitude", "longitude", "date_creation", "updated_at", "rejection_reason",
    ])
    for r in rows:
        writer.writerow([
            _csv_safe(r.get("id")),
            _csv_safe(r.get("type")),
            _csv_safe(r.get("titre")),
            _csv_safe(normalize_status(r.get("statut"))),
            _csv_safe(r.get("urgence")),
            _csv_safe(r.get("service_competent")),
            _csv_safe(r.get("latitude")),
            _csv_safe(r.get("longitude")),
            _csv_safe(r.get("date_creation").isoformat() if isinstance(r.get("date_creation"), datetime.datetime) else r.get("date_creation")),
            _csv_safe(r.get("updated_at").isoformat() if isinstance(r.get("updated_at"), datetime.datetime) else r.get("updated_at")),
            _csv_safe(r.get("rejection_reason")),
        ])

    return Response(
        buf.getvalue(),
        status=200,
        mimetype="text/csv; charset=utf-8",
        headers={
            "Content-Disposition": 'attachment; filename="signalements_export.csv"',
            "X-Export-Truncated": "true" if is_truncated else "false",
            "X-Export-Limit": str(export_limit),
        },
    )


def _get_authoritative_role_by_id(user_id: str) -> str:
    conn = get_db_connection(row_factory=True)
    try:
        return _get_user_role(conn.cursor(), user_id)
    finally:
        conn.close()


app.register_blueprint(create_p7_blueprint(require_auth, _get_authoritative_role_by_id, build_media_url))

# Initialisation non bloquante au chargement (compatible Gunicorn + démarrage Render)
try:
    init_db()
except Exception as _init_err:
    print(f"Avertissement init_db au chargement : {_init_err}")


if __name__ == "__main__":
    init_db()
    ssl_ctx = (
        (SSL_CERT_FILE, SSL_KEY_FILE)
        if (not IS_PRODUCTION and not DISABLE_TLS and SSL_CERT_FILE and SSL_KEY_FILE and os.path.exists(SSL_CERT_FILE) and os.path.exists(SSL_KEY_FILE))
        else None
    )
    scheme = "https" if ssl_ctx else "http"
    print("=" * 60)
    print("  Serveur Signalement Urbain")
    print(f"  Base de données  : {'PostgreSQL (Supabase)' if IS_POSTGRES else 'SQLite locale'}")
    print(f"  APP_NETWORK_MODE : {'local_http' if DISABLE_TLS else 'secure_https'}")
    print(f"  URL locale       : {scheme}://localhost:5000")
    print("=" * 60)
    app.run(host="0.0.0.0", debug=(not IS_PRODUCTION), port=int(os.environ.get("PORT", 5000)), ssl_context=ssl_ctx)
