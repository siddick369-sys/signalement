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
import datetime
import importlib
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
from storage_service import (
    create_signed_media_url,
    delete_media_object,
    fetch_private_media_bytes,
    upload_media_bytes,
)

if IS_PRODUCTION and not SECRET_KEY:
    # Garde-fou : ne pas démarrer en production sans secret JWT explicite
    SECRET_KEY = os.environ.get("JWT_SECRET_KEY") or secrets.token_hex(32)
    print("WARNING: JWT_SECRET_KEY absent en environnement production — secret temporaire généré.")

app = Flask(__name__)
app.config["SECRET_KEY"] = FLASK_SECRET_KEY or SECRET_KEY
app.config["MAX_CONTENT_LENGTH"] = MAX_UPLOAD_BYTES + (2 * 1024 * 1024)

if CORS_ALLOWED_ORIGINS:
    CORS(
        app,
        resources={r"/*": {"origins": CORS_ALLOWED_ORIGINS}},
        methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "Accept"],
    )
else:
    CORS(
        app,
        resources={r"/*": {"origins": "*"}},
        supports_credentials=False,
        methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "Accept"],
    )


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
                created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
        """)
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
                statut TEXT NOT NULL DEFAULT 'ouvert',
                date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW(),
                user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
                urgence TEXT NOT NULL DEFAULT 'faible',
                service_competent TEXT NOT NULL DEFAULT 'Mairie',
                reactions_jaime INTEGER NOT NULL DEFAULT 0,
                reactions_naime_pas INTEGER NOT NULL DEFAULT 0,
                reactions_insister INTEGER NOT NULL DEFAULT 0,
                is_synced INTEGER NOT NULL DEFAULT 1
            )
        """)
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_type ON public.signalements(type)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_date_desc ON public.signalements(date_creation DESC)")
        c.execute("CREATE INDEX IF NOT EXISTS idx_signalements_user_id ON public.signalements(user_id)")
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
    else:
        c.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id TEXT PRIMARY KEY,
                username TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                created_at TEXT
            )
        """)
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
                statut TEXT DEFAULT 'ouvert',
                date_creation TEXT,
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
        try:
            c.execute("ALTER TABLE signalements ADD COLUMN photos TEXT DEFAULT '[]'")
        except Exception:
            pass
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
    return item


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
    data = request.get_json(force=True)
    username = data.get("username", "").strip()
    password = data.get("password", "")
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
    data = request.get_json(force=True)
    username = data.get("username", "").strip()
    password = data.get("password", "")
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
    return jsonify({"user_id": request.user_id, "username": request.username}), 200


# ==================== ROUTES SIGNALEMENTS ====================
SERVICE_MAP = {
    "voirie": "Mairie",
    "securite": "Police",
    "incendie": "Sapeurs-pompiers",
    "dechets": "Collecte des déchets",
    "telecom": "Opérateur téléphonique",
    "autre": "Mairie",
}


@app.route("/api/signalements", methods=["GET"])
def list_signalements():
    page = max(1, int(request.args.get("page", 1)))
    per_page = min(100, max(1, int(request.args.get("per_page", 10))))
    offset = (page - 1) * per_page
    current_uid = get_optional_user_id()

    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute("SELECT COUNT(*) AS cnt FROM signalements")
    cnt_row = c.fetchone()
    total = cnt_row["cnt"] if isinstance(cnt_row, dict) else cnt_row[0]

    c.execute(
        "SELECT * FROM signalements ORDER BY date_creation DESC LIMIT ? OFFSET ?",
        (per_page, offset),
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
    uploaded_urls = []

    files = request.files.getlist("photos") or request.files.getlist("file") or request.files.getlist("images")
    if not files and "file" in request.files:
        files = [request.files["file"]]

    for f in files:
        if f and f.filename:
            raw_name = os.path.basename(f.filename)
            ext = os.path.splitext(raw_name)[1].lower() or ".jpg"
            if ext not in ALLOWED_IMAGE_EXTENSIONS:
                return jsonify({"error": f"Extension non autorisée : {ext}"}), 400
            mime = (f.mimetype or "").lower()
            if mime and mime not in ALLOWED_IMAGE_MIMES:
                return jsonify({"error": f"Type MIME non autorisé : {mime}"}), 400
            content = f.read()
            if len(content) > MAX_UPLOAD_BYTES:
                return jsonify({"error": "Fichier trop volumineux (max 10 Mo)"}), 400
            unique_filename = f"{uuid.uuid4().hex}{ext}"
            try:
                upload_media_bytes(content, unique_filename, content_type=(mime or "image/jpeg"))
            except Exception as exc:
                return jsonify({"error": f"Échec stockage image : {exc}"}), 502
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
                    ext = ".png" if "png" in header.lower() else ".jpg"
                    ctype = "image/png" if ext == ".png" else "image/jpeg"
                    unique_filename = f"{uuid.uuid4().hex}{ext}"
                    upload_media_bytes(raw_bytes, unique_filename, content_type=ctype)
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

    c.execute(
        """INSERT INTO signalements
           (id,type,titre,description,photo_url,photos,latitude,longitude,
            date_creation,user_id,urgence,service_competent)
           VALUES(?,?,?,?,?,?,?,?,?,?,?,?)""",
        (
            sid,
            type_sig,
            titre,
            description,
            photo_url,
            photos_json,
            lat,
            lng,
            now_iso,
            request.user_id,
            urgence,
            service,
        ),
    )
    conn.commit()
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
        "user_id": request.user_id,
        "urgence": urgence,
        "service_competent": service,
        "reactions_jaime": 0,
        "reactions_naime_pas": 0,
        "reactions_insister": 0,
        "user_reaction": None,
        "statut": "ouvert",
    }

    return jsonify({"id": sid, "message": "Signalement créé", "service_competent": service, "signalement": created_item}), 201


@app.route("/api/signalements/<sid>", methods=["GET"])
def get_signalement(sid):
    conn = get_db_connection(row_factory=True)
    c = conn.cursor()
    c.execute("SELECT * FROM signalements WHERE id=?", (sid,))
    row = c.fetchone()
    conn.close()
    if not row:
        return jsonify({"error": "Non trouvé"}), 404
    return jsonify(_serialize_signalement_row(dict(row))), 200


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
    c.execute("DELETE FROM signalement_reactions WHERE signalement_id=?", (sid,))
    c.execute("DELETE FROM signalements WHERE id=?", (sid,))
    conn.commit()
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
