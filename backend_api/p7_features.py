"""
Blueprint Flask P7 :
- LOT C : Profil utilisateur et photo de profil (avatar)
- LOT E : Notifications lues, préférences Push et tokens FCM
- LOT F : Chat privé avec consentement obligatoire et blocage d'utilisateurs
- LOT G : Signalement d'utilisateurs et modération administrative (sanctions + audit)
"""
import datetime
import json
import os
import uuid
from typing import Optional, Tuple

import requests
from flask import Blueprint, jsonify, request

from config import MAX_UPLOAD_BYTES, get_db_connection
from security_utils import detect_image_mime, rate_limiter
from storage_service import delete_media_object, upload_media_bytes

VALID_REPORT_REASONS = {
    "harcelement",
    "insultes",
    "spam",
    "usurpation",
    "contenu_inapproprie",
    "escroquerie",
    "autre",
}
VALID_REPORT_STATUSES = {"open", "in_review", "resolved", "dismissed"}
VALID_SANCTIONS = {"none", "warning", "suspend", "ban", "reactivate"}
VALID_PLATFORMS = {"android", "ios", "web"}
MAX_AVATAR_BYTES = 5 * 1024 * 1024  # 5 Mo


def _now_iso() -> str:
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def _parse_iso(value) -> Optional[datetime.datetime]:
    if not value:
        return None
    if isinstance(value, datetime.datetime):
        return value if value.tzinfo else value.replace(tzinfo=datetime.timezone.utc)
    try:
        s = str(value).strip().replace("Z", "+00:00")
        dt = datetime.datetime.fromisoformat(s)
        return dt if dt.tzinfo else dt.replace(tzinfo=datetime.timezone.utc)
    except Exception:
        return None


def _extract_filename_from_url(url: str) -> str:
    if not url:
        return ""
    clean = str(url).split("?", 1)[0]
    return os.path.basename(clean)


def init_p7_sqlite(conn) -> None:
    """Initialise les colonnes et tables P7 pour SQLite (développement local)."""
    c = conn.cursor()
    for alter_stmt in (
        "ALTER TABLE users ADD COLUMN avatar_url TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE users ADD COLUMN status TEXT NOT NULL DEFAULT 'active'",
        "ALTER TABLE users ADD COLUMN suspended_until TEXT",
        "ALTER TABLE users ADD COLUMN moderation_note TEXT NOT NULL DEFAULT ''",
        "ALTER TABLE users ADD COLUMN notifications_enabled INTEGER NOT NULL DEFAULT 1",
    ):
        try:
            c.execute(alter_stmt)
        except Exception:
            pass

    c.execute("""
        CREATE TABLE IF NOT EXISTS push_tokens (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            token TEXT NOT NULL UNIQUE,
            platform TEXT NOT NULL DEFAULT 'android',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
        )
    """)
    c.execute("CREATE INDEX IF NOT EXISTS idx_push_tokens_user ON push_tokens(user_id)")

    c.execute("""
        CREATE TABLE IF NOT EXISTS notification_reads (
            user_id TEXT NOT NULL,
            notification_id TEXT NOT NULL,
            read_at TEXT NOT NULL,
            PRIMARY KEY (user_id, notification_id)
        )
    """)

    c.execute("""
        CREATE TABLE IF NOT EXISTS user_blocks (
            id TEXT PRIMARY KEY,
            blocker_id TEXT NOT NULL,
            blocked_id TEXT NOT NULL,
            created_at TEXT NOT NULL,
            UNIQUE (blocker_id, blocked_id)
        )
    """)

    c.execute("""
        CREATE TABLE IF NOT EXISTS conversations (
            id TEXT PRIMARY KEY,
            requester_id TEXT NOT NULL,
            recipient_id TEXT NOT NULL,
            signalement_id TEXT,
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
        )
    """)
    c.execute("CREATE INDEX IF NOT EXISTS idx_conversations_requester ON conversations(requester_id, updated_at DESC)")
    c.execute("CREATE INDEX IF NOT EXISTS idx_conversations_recipient ON conversations(recipient_id, updated_at DESC)")

    c.execute("""
        CREATE TABLE IF NOT EXISTS chat_messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            sender_id TEXT NOT NULL,
            body TEXT NOT NULL,
            read_at TEXT,
            created_at TEXT NOT NULL
        )
    """)
    c.execute("CREATE INDEX IF NOT EXISTS idx_chat_messages_conv_date ON chat_messages(conversation_id, created_at DESC)")

    c.execute("""
        CREATE TABLE IF NOT EXISTS user_reports (
            id TEXT PRIMARY KEY,
            reporter_id TEXT NOT NULL,
            reported_user_id TEXT NOT NULL,
            reason TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'open',
            decision TEXT NOT NULL DEFAULT '',
            decision_note TEXT NOT NULL DEFAULT '',
            decided_by TEXT,
            decided_at TEXT,
            created_at TEXT NOT NULL
        )
    """)
    c.execute("CREATE INDEX IF NOT EXISTS idx_user_reports_status ON user_reports(status, created_at DESC)")

    c.execute("""
        CREATE TABLE IF NOT EXISTS user_sanctions (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            admin_id TEXT,
            action TEXT NOT NULL,
            reason TEXT NOT NULL,
            expires_at TEXT,
            report_id TEXT,
            created_at TEXT NOT NULL
        )
    """)
    c.execute("CREATE INDEX IF NOT EXISTS idx_user_sanctions_user ON user_sanctions(user_id, created_at DESC)")
    conn.commit()


def check_user_active_status(user_id: str) -> Tuple[bool, str]:
    """
    Vérifie côté serveur qu'un compte n'est ni banni ni suspendu.
    Si une suspension temporaire est expirée, réactive automatiquement le compte.
    """
    conn = None
    try:
        conn = get_db_connection(row_factory=True)
        c = conn.cursor()
        c.execute("SELECT status, suspended_until FROM users WHERE id=?", (user_id,))
        row = c.fetchone()
        if not row:
            return False, "Compte introuvable."
        d = dict(row)
        status = (d.get("status") or "active").strip().lower()
        if status == "banned":
            return False, "Votre compte a été bloqué par un administrateur."
        if status == "suspended":
            until = _parse_iso(d.get("suspended_until"))
            now = datetime.datetime.now(datetime.timezone.utc)
            if until and until <= now:
                c.execute("UPDATE users SET status='active', suspended_until=NULL WHERE id=?", (user_id,))
                conn.commit()
                return True, "ok"
            if until:
                return False, f"Votre compte est suspendu jusqu'au {until.strftime('%Y-%m-%d %H:%M UTC')}."
            return False, "Votre compte est actuellement suspendu."
        return True, "ok"
    except Exception as exc:
        # Tolère uniquement l'absence des colonnes P7 avant application de la migration 006.
        # Toute erreur de connexion ou SQL inattendue échoue fermé (fail-closed).
        msg = str(exc).lower()
        pgcode = getattr(exc, "pgcode", None)
        if pgcode == "42703" or "no such column" in msg or (
            "column" in msg and "does not exist" in msg
        ):
            return True, "ok"
        return False, "Service temporairement indisponible : vérification du statut du compte impossible."
    finally:
        if conn:
            conn.close()


def _get_fcm_oauth_credentials():
    """
    Charge et met en cache les credentials OAuth2 FCM depuis FCM_SERVICE_ACCOUNT_JSON.
    Renouvelle automatiquement le jeton (scope firebase.messaging) avant expiration.
    """
    raw_sa = os.environ.get("FCM_SERVICE_ACCOUNT_JSON", "").strip()
    if not raw_sa:
        return None, ""
    try:
        from google.auth.transport.requests import Request as GoogleAuthRequest
        from google.oauth2 import service_account
    except ImportError:
        return None, ""

    info = json.loads(raw_sa)
    project_id = os.environ.get("FCM_PROJECT_ID", "").strip() or str(info.get("project_id", "")).strip()
    creds = service_account.Credentials.from_service_account_info(
        info,
        scopes=["https://www.googleapis.com/auth/firebase.messaging"],
    )
    if not creds.valid or not creds.token:
        creds.refresh(GoogleAuthRequest())
    return creds, project_id


def send_fcm_push_if_configured(user_id: str, title: str, body: str, data: Optional[dict] = None) -> int:
    """
    Envoie une notification Push FCM HTTP v1 via OAuth2 auto-renouvelé (FCM_SERVICE_ACCOUNT_JSON).
    Gère 401 (refresh + retry), 403, 404/400 (suppression tokens obsolètes) et 429.
    N'expose jamais de clé privée côté Flutter ou dans les logs.
    """
    try:
        creds, project_id = _get_fcm_oauth_credentials()
    except Exception:
        return 0
    if not creds or not project_id or not creds.token:
        return 0

    conn = get_db_connection(row_factory=True)
    try:
        c = conn.cursor()
        c.execute("SELECT notifications_enabled FROM users WHERE id=?", (user_id,))
        user_row = c.fetchone()
        if not user_row:
            return 0
        enabled = dict(user_row).get("notifications_enabled")
        if enabled in (False, 0, "0"):
            return 0
        c.execute("SELECT id, token FROM push_tokens WHERE user_id=?", (user_id,))
        tokens = [dict(r) for r in c.fetchall()]
    finally:
        conn.close()

    if not tokens:
        return 0

    sent = 0
    endpoint = f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
    safe_data = {str(k): str(v) for k, v in (data or {}).items()}
    stale_ids = []

    for row in tokens:
        payload = {
            "message": {
                "token": row["token"],
                "notification": {"title": title[:100], "body": body[:200]},
                "data": safe_data,
            }
        }
        for attempt in range(2):
            headers = {
                "Authorization": f"Bearer {creds.token}",
                "Content-Type": "application/json",
            }
            try:
                resp = requests.post(endpoint, headers=headers, json=payload, timeout=5)
                if resp.status_code == 200:
                    sent += 1
                    break
                if resp.status_code == 401 and attempt == 0:
                    from google.auth.transport.requests import Request as GoogleAuthRequest
                    creds.refresh(GoogleAuthRequest())
                    continue
                if resp.status_code in (400, 404):
                    stale_ids.append(row["id"])
                    break
                if resp.status_code in (403, 429):
                    print(f"FCM warning HTTP {resp.status_code} lors de l'envoi push.")
                    break
                break
            except Exception:
                break

    if stale_ids:
        conn = get_db_connection()
        try:
            c = conn.cursor()
            for tid in stale_ids:
                c.execute("DELETE FROM push_tokens WHERE id=?", (tid,))
            conn.commit()
        finally:
            conn.close()
    return sent


def _is_blocked(conn, user_a: str, user_b: str) -> bool:
    c = conn.cursor()
    c.execute(
        """SELECT 1 FROM user_blocks
           WHERE (blocker_id=? AND blocked_id=?) OR (blocker_id=? AND blocked_id=?)""",
        (user_a, user_b, user_b, user_a),
    )
    return c.fetchone() is not None


def _write_audit(conn, actor_id: str, actor_role: str, action: str, resource_type: str, resource_id: str, details: dict) -> None:
    c = conn.cursor()
    c.execute(
        """INSERT INTO audit_logs (id, actor_id, actor_role, action, resource_type, resource_id, details, outcome, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
        (
            str(uuid.uuid4()),
            actor_id,
            actor_role,
            action,
            resource_type,
            resource_id,
            json.dumps(details, ensure_ascii=False),
            "SUCCESS",
            _now_iso(),
        ),
    )


def create_p7_blueprint(require_auth, get_authoritative_role, build_media_url):
    bp = Blueprint("p7_features", __name__)

    # ==================== LOT C : PROFIL & AVATAR ====================
    @bp.route("/api/users/me/profile", methods=["GET"])
    @require_auth
    def get_my_profile():
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                """SELECT id, username, role, created_at, avatar_url, status, suspended_until, notifications_enabled
                   FROM users WHERE id=?""",
                (request.user_id,),
            )
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Utilisateur introuvable"}), 404
            d = dict(row)
            d["notifications_enabled"] = bool(d.get("notifications_enabled", True))
            return jsonify({"profile": d}), 200
        finally:
            conn.close()

    @bp.route("/api/users/<uid>/public-profile", methods=["GET"])
    @require_auth
    def get_public_profile(uid):
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id, username, role, avatar_url FROM users WHERE id=?", (uid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Utilisateur introuvable"}), 404
            return jsonify({"profile": dict(row)}), 200
        finally:
            conn.close()

    @bp.route("/api/users/me/avatar", methods=["POST"])
    @require_auth
    def upload_my_avatar():
        ok, retry = rate_limiter.allow(f"avatar:{request.user_id}", 10, 60)
        if not ok:
            return jsonify({"error": "Trop de requêtes, veuillez patienter."}), 429, {"Retry-After": str(retry)}

        f = request.files.get("avatar") or request.files.get("photo") or request.files.get("file")
        if not f or not f.filename:
            return jsonify({"error": "Aucune image fournie."}), 400
        raw_bytes = f.read()
        if len(raw_bytes) > min(MAX_AVATAR_BYTES, MAX_UPLOAD_BYTES):
            return jsonify({"error": "Image trop volumineuse (max 5 Mo)."}), 400

        detected = detect_image_mime(raw_bytes)
        if not detected:
            return jsonify({"error": "Format d'image invalide ou corrompu (JPEG, PNG, WebP ou GIF requis)."}), 400
        mime_type, ext = detected
        filename = f"avatar_{uuid.uuid4().hex}{ext}"

        try:
            upload_media_bytes(raw_bytes, filename, content_type=mime_type)
        except Exception as exc:
            return jsonify({"error": f"Échec stockage avatar : {exc}"}), 502

        new_url = build_media_url(filename)
        old_url = ""
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT avatar_url FROM users WHERE id=?", (request.user_id,))
            row = c.fetchone()
            if row:
                old_url = dict(row).get("avatar_url") or ""
            c.execute("UPDATE users SET avatar_url=? WHERE id=?", (new_url, request.user_id))
            conn.commit()
        except Exception:
            delete_media_object(filename)
            return jsonify({"error": "Impossible de mettre à jour la photo de profil."}), 500
        finally:
            conn.close()

        old_name = _extract_filename_from_url(old_url)
        if old_name and old_name.startswith("avatar_") and old_name != filename:
            delete_media_object(old_name)

        return jsonify({"avatar_url": new_url, "message": "Photo de profil mise à jour."}), 200

    @bp.route("/api/users/me/avatar", methods=["DELETE"])
    @require_auth
    def delete_my_avatar():
        old_url = ""
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT avatar_url FROM users WHERE id=?", (request.user_id,))
            row = c.fetchone()
            if row:
                old_url = dict(row).get("avatar_url") or ""
            c.execute("UPDATE users SET avatar_url='' WHERE id=?", (request.user_id,))
            conn.commit()
        finally:
            conn.close()

        old_name = _extract_filename_from_url(old_url)
        if old_name and old_name.startswith("avatar_"):
            delete_media_object(old_name)

        return jsonify({"avatar_url": "", "message": "Photo de profil supprimée."}), 200

    # ==================== LOT E : NOTIFICATIONS & PUSH FCM ====================
    @bp.route("/api/notifications/push-token", methods=["POST"])
    @require_auth
    def register_push_token():
        data = request.get_json(silent=True) or {}
        token = str(data.get("token", "")).strip()
        platform = str(data.get("platform", "android")).strip().lower()
        if not token or len(token) < 20 or len(token) > 4096:
            return jsonify({"error": "Jeton push invalide."}), 400
        if platform not in VALID_PLATFORMS:
            platform = "android"

        now = _now_iso()
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id FROM push_tokens WHERE token=?", (token,))
            existing = c.fetchone()
            if existing:
                c.execute(
                    "UPDATE push_tokens SET user_id=?, platform=?, updated_at=? WHERE token=?",
                    (request.user_id, platform, now, token),
                )
            else:
                c.execute(
                    "INSERT INTO push_tokens (id, user_id, token, platform, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)",
                    (str(uuid.uuid4()), request.user_id, token, platform, now, now),
                )
            conn.commit()
            return jsonify({"message": "Jeton push enregistré."}), 200
        finally:
            conn.close()

    @bp.route("/api/notifications/push-token", methods=["DELETE"])
    @require_auth
    def unregister_push_token():
        data = request.get_json(silent=True) or {}
        token = str(data.get("token", "")).strip()
        conn = get_db_connection()
        try:
            c = conn.cursor()
            if token:
                c.execute("DELETE FROM push_tokens WHERE user_id=? AND token=?", (request.user_id, token))
            else:
                c.execute("DELETE FROM push_tokens WHERE user_id=?", (request.user_id,))
            conn.commit()
            return jsonify({"message": "Jeton push supprimé."}), 200
        finally:
            conn.close()

    @bp.route("/api/notifications/preferences", methods=["PATCH"])
    @require_auth
    def update_notification_preferences():
        data = request.get_json(silent=True) or {}
        if "notifications_enabled" not in data:
            return jsonify({"error": "Champ notifications_enabled requis."}), 400
        enabled = bool(data.get("notifications_enabled"))
        conn = get_db_connection()
        try:
            c = conn.cursor()
            c.execute(
                "UPDATE users SET notifications_enabled=? WHERE id=?",
                (enabled if conn.is_postgres else (1 if enabled else 0), request.user_id),
            )
            conn.commit()
            return jsonify({"notifications_enabled": enabled}), 200
        finally:
            conn.close()

    @bp.route("/api/notifications/<nid>/read", methods=["PATCH"])
    @require_auth
    def mark_notification_read(nid):
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                "SELECT 1 FROM notification_reads WHERE user_id=? AND notification_id=?",
                (request.user_id, nid),
            )
            if not c.fetchone():
                c.execute(
                    "INSERT INTO notification_reads (user_id, notification_id, read_at) VALUES (?, ?, ?)",
                    (request.user_id, nid, _now_iso()),
                )
                conn.commit()
            return jsonify({"id": nid, "read": True}), 200
        finally:
            conn.close()

    @bp.route("/api/notifications/read-all", methods=["POST"])
    @require_auth
    def mark_all_notifications_read():
        data = request.get_json(silent=True) or {}
        ids = data.get("ids") or []
        if not isinstance(ids, list):
            return jsonify({"error": "Liste ids invalide."}), 400
        now = _now_iso()
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            for raw_id in ids[:200]:
                nid = str(raw_id).strip()
                if not nid:
                    continue
                c.execute(
                    "SELECT 1 FROM notification_reads WHERE user_id=? AND notification_id=?",
                    (request.user_id, nid),
                )
                if not c.fetchone():
                    c.execute(
                        "INSERT INTO notification_reads (user_id, notification_id, read_at) VALUES (?, ?, ?)",
                        (request.user_id, nid, now),
                    )
            conn.commit()
            return jsonify({"marked": len(ids[:200])}), 200
        finally:
            conn.close()

    # ==================== LOT F : BLOCAGE & CHAT AVEC CONSENTEMENT ====================
    @bp.route("/api/users/<uid>/block", methods=["POST"])
    @require_auth
    def block_user(uid):
        if uid == request.user_id:
            return jsonify({"error": "Vous ne pouvez pas vous bloquer vous-même."}), 400
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id FROM users WHERE id=?", (uid,))
            if not c.fetchone():
                return jsonify({"error": "Utilisateur introuvable."}), 404
            c.execute("SELECT id FROM user_blocks WHERE blocker_id=? AND blocked_id=?", (request.user_id, uid))
            if not c.fetchone():
                c.execute(
                    "INSERT INTO user_blocks (id, blocker_id, blocked_id, created_at) VALUES (?, ?, ?, ?)",
                    (str(uuid.uuid4()), request.user_id, uid, _now_iso()),
                )
            # Clôture automatiquement les conversations actives/en attente entre les deux utilisateurs
            c.execute(
                """UPDATE conversations SET status='closed', updated_at=?
                   WHERE ((requester_id=? AND recipient_id=?) OR (requester_id=? AND recipient_id=?))
                     AND status IN ('pending', 'accepted')""",
                (_now_iso(), request.user_id, uid, uid, request.user_id),
            )
            conn.commit()
            return jsonify({"message": "Utilisateur bloqué.", "blocked_user_id": uid}), 200
        finally:
            conn.close()

    @bp.route("/api/users/<uid>/block", methods=["DELETE"])
    @require_auth
    def unblock_user(uid):
        conn = get_db_connection()
        try:
            c = conn.cursor()
            c.execute("DELETE FROM user_blocks WHERE blocker_id=? AND blocked_id=?", (request.user_id, uid))
            conn.commit()
            return jsonify({"message": "Utilisateur débloqué.", "blocked_user_id": uid}), 200
        finally:
            conn.close()

    @bp.route("/api/users/me/blocks", methods=["GET"])
    @require_auth
    def list_blocked_users():
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                """SELECT b.blocked_id, b.created_at, u.username, u.avatar_url
                   FROM user_blocks b
                   JOIN users u ON u.id = b.blocked_id
                   WHERE b.blocker_id=?
                   ORDER BY b.created_at DESC""",
                (request.user_id,),
            )
            return jsonify({"blocks": [dict(r) for r in c.fetchall()]}), 200
        finally:
            conn.close()

    @bp.route("/api/chat/conversations", methods=["POST"])
    @require_auth
    def request_conversation():
        ok, retry = rate_limiter.allow(f"chat_req:{request.user_id}", 10, 60)
        if not ok:
            return jsonify({"error": "Trop de demandes de conversation."}), 429, {"Retry-After": str(retry)}

        data = request.get_json(silent=True) or {}
        recipient_id = str(data.get("recipient_id", "")).strip()
        signalement_id = str(data.get("signalement_id", "")).strip() or None
        if not recipient_id:
            return jsonify({"error": "Destinataire requis."}), 400
        if recipient_id == request.user_id:
            return jsonify({"error": "Vous ne pouvez pas démarrer une conversation avec vous-même."}), 400

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id, username FROM users WHERE id=?", (recipient_id,))
            if not c.fetchone():
                return jsonify({"error": "Utilisateur introuvable."}), 404
            if _is_blocked(conn, request.user_id, recipient_id):
                return jsonify({"error": "Conversation impossible avec cet utilisateur."}), 403

            c.execute(
                """SELECT * FROM conversations
                   WHERE ((requester_id=? AND recipient_id=?) OR (requester_id=? AND recipient_id=?))
                     AND status IN ('pending', 'accepted')
                   ORDER BY updated_at DESC""",
                (request.user_id, recipient_id, recipient_id, request.user_id),
            )
            existing = c.fetchone()
            if existing:
                return jsonify({"conversation": dict(existing), "existing": True}), 200

            now = _now_iso()
            cid = str(uuid.uuid4())
            c.execute(
                """INSERT INTO conversations (id, requester_id, recipient_id, signalement_id, status, created_at, updated_at)
                   VALUES (?, ?, ?, ?, 'pending', ?, ?)""",
                (cid, request.user_id, recipient_id, signalement_id, now, now),
            )
            conn.commit()
            send_fcm_push_if_configured(
                recipient_id,
                "Nouvelle demande de conversation",
                "Un citoyen souhaite échanger avec vous au sujet d'un signalement.",
                {"type": "chat_request", "conversation_id": cid},
            )
            c.execute("SELECT * FROM conversations WHERE id=?", (cid,))
            return jsonify({"conversation": dict(c.fetchone())}), 201
        finally:
            conn.close()

    @bp.route("/api/chat/conversations", methods=["GET"])
    @require_auth
    def list_conversations():
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                """SELECT c.*,
                          ur.username AS requester_username, ur.avatar_url AS requester_avatar,
                          up.username AS recipient_username, up.avatar_url AS recipient_avatar
                   FROM conversations c
                   JOIN users ur ON ur.id = c.requester_id
                   JOIN users up ON up.id = c.recipient_id
                   WHERE c.requester_id=? OR c.recipient_id=?
                   ORDER BY c.updated_at DESC""",
                (request.user_id, request.user_id),
            )
            rows = [dict(r) for r in c.fetchall()]
            for item in rows:
                c.execute(
                    """SELECT COUNT(*) AS cnt FROM chat_messages
                       WHERE conversation_id=? AND sender_id!=? AND read_at IS NULL""",
                    (item["id"], request.user_id),
                )
                cnt_row = c.fetchone()
                item["unread_count"] = int(dict(cnt_row).get("cnt", 0)) if cnt_row else 0
                c.execute(
                    """SELECT body, created_at, sender_id FROM chat_messages
                       WHERE conversation_id=? ORDER BY created_at DESC LIMIT 1""",
                    (item["id"],),
                )
                last_msg = c.fetchone()
                item["last_message"] = dict(last_msg) if last_msg else None
            return jsonify({"conversations": rows}), 200
        finally:
            conn.close()

    @bp.route("/api/chat/conversations/<cid>/respond", methods=["POST"])
    @require_auth
    def respond_conversation(cid):
        data = request.get_json(silent=True) or {}
        decision = str(data.get("decision", "")).strip().lower()
        if decision not in {"accept", "reject"}:
            return jsonify({"error": "Décision invalide (accept ou reject attendu)."}), 400

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT * FROM conversations WHERE id=?", (cid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Conversation introuvable."}), 404
            conv = dict(row)
            if conv["recipient_id"] != request.user_id:
                return jsonify({"error": "Seul le destinataire peut répondre à cette demande."}), 403
            if conv["status"] != "pending":
                return jsonify({"error": "Cette demande a déjà été traitée."}), 409
            if decision == "accept" and _is_blocked(conn, conv["requester_id"], conv["recipient_id"]):
                return jsonify({"error": "Impossible d'accepter : un blocage est actif."}), 403

            new_status = "accepted" if decision == "accept" else "rejected"
            now = _now_iso()
            c.execute("UPDATE conversations SET status=?, updated_at=? WHERE id=?", (new_status, now, cid))
            conn.commit()
            if decision == "accept":
                send_fcm_push_if_configured(
                    conv["requester_id"],
                    "Demande acceptée",
                    "Votre demande de conversation a été acceptée.",
                    {"type": "chat_accepted", "conversation_id": cid},
                )
            return jsonify({"id": cid, "status": new_status}), 200
        finally:
            conn.close()

    @bp.route("/api/chat/conversations/<cid>/close", methods=["POST"])
    @require_auth
    def close_conversation(cid):
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT * FROM conversations WHERE id=?", (cid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Conversation introuvable."}), 404
            conv = dict(row)
            if request.user_id not in (conv["requester_id"], conv["recipient_id"]):
                return jsonify({"error": "Accès interdit."}), 403
            c.execute("UPDATE conversations SET status='closed', updated_at=? WHERE id=?", (_now_iso(), cid))
            conn.commit()
            return jsonify({"id": cid, "status": "closed"}), 200
        finally:
            conn.close()

    @bp.route("/api/chat/conversations/<cid>/messages", methods=["GET"])
    @require_auth
    def list_messages(cid):
        try:
            page = max(1, int(request.args.get("page", 1)))
            per_page = min(50, max(1, int(request.args.get("per_page", 30))))
        except ValueError:
            return jsonify({"error": "Pagination invalide."}), 400
        offset = (page - 1) * per_page

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT * FROM conversations WHERE id=?", (cid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Conversation introuvable."}), 404
            conv = dict(row)
            if request.user_id not in (conv["requester_id"], conv["recipient_id"]):
                return jsonify({"error": "Accès interdit."}), 403

            c.execute(
                """UPDATE chat_messages SET read_at=?
                   WHERE conversation_id=? AND sender_id!=? AND read_at IS NULL""",
                (_now_iso(), cid, request.user_id),
            )
            conn.commit()

            c.execute(
                """SELECT * FROM chat_messages
                   WHERE conversation_id=?
                   ORDER BY created_at DESC LIMIT ? OFFSET ?""",
                (cid, per_page, offset),
            )
            messages = [dict(r) for r in c.fetchall()]
            messages.reverse()
            return jsonify({
                "messages": messages,
                "status": conv["status"],
                "page": page,
                "per_page": per_page,
            }), 200
        finally:
            conn.close()

    @bp.route("/api/chat/conversations/<cid>/messages", methods=["POST"])
    @require_auth
    def send_message(cid):
        ok, retry = rate_limiter.allow(f"chat_msg:{request.user_id}", 30, 60)
        if not ok:
            return jsonify({"error": "Trop de messages envoyés, veuillez patienter."}), 429, {"Retry-After": str(retry)}

        data = request.get_json(silent=True) or {}
        body = str(data.get("body", "")).strip()
        if not body:
            return jsonify({"error": "Le message ne peut pas être vide."}), 400
        if len(body) > 2000:
            return jsonify({"error": "Message trop long (max 2000 caractères)."}), 400

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT * FROM conversations WHERE id=?", (cid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Conversation introuvable."}), 404
            conv = dict(row)
            if request.user_id not in (conv["requester_id"], conv["recipient_id"]):
                return jsonify({"error": "Accès interdit."}), 403
            if conv["status"] != "accepted":
                return jsonify({"error": "Le consentement mutuel est requis avant d'envoyer des messages."}), 403

            other_id = conv["recipient_id"] if conv["requester_id"] == request.user_id else conv["requester_id"]
            if _is_blocked(conn, request.user_id, other_id):
                return jsonify({"error": "Envoi impossible : un blocage est actif."}), 403

            now = _now_iso()
            mid = str(uuid.uuid4())
            c.execute(
                "INSERT INTO chat_messages (id, conversation_id, sender_id, body, created_at) VALUES (?, ?, ?, ?, ?)",
                (mid, cid, request.user_id, body, now),
            )
            c.execute("UPDATE conversations SET updated_at=? WHERE id=?", (now, cid))
            conn.commit()
            send_fcm_push_if_configured(
                other_id,
                "Nouveau message",
                "Vous avez reçu un nouveau message dans Signalement Urbain.",
                {"type": "chat_message", "conversation_id": cid},
            )
            return jsonify({
                "message": {
                    "id": mid,
                    "conversation_id": cid,
                    "sender_id": request.user_id,
                    "body": body,
                    "read_at": None,
                    "created_at": now,
                }
            }), 201
        finally:
            conn.close()

    # ==================== LOT G : SIGNALEMENT & MODÉRATION UTILISATEURS ====================
    @bp.route("/api/user-reports", methods=["POST"])
    @require_auth
    def create_user_report():
        ok, retry = rate_limiter.allow(f"user_report:{request.user_id}", 5, 300)
        if not ok:
            return jsonify({"error": "Trop de signalements envoyés, veuillez patienter."}), 429, {"Retry-After": str(retry)}

        data = request.get_json(silent=True) or {}
        reported_user_id = str(data.get("reported_user_id", "")).strip()
        reason = str(data.get("reason", "")).strip().lower()
        description = str(data.get("description", "")).strip()

        if not reported_user_id:
            return jsonify({"error": "Utilisateur cible requis."}), 400
        if reported_user_id == request.user_id:
            return jsonify({"error": "Vous ne pouvez pas vous signaler vous-même."}), 400
        if reason not in VALID_REPORT_REASONS:
            return jsonify({"error": f"Motif invalide : {reason}"}), 400
        if len(description) > 1000:
            return jsonify({"error": "Description trop longue (max 1000 caractères)."}), 400

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id FROM users WHERE id=?", (reported_user_id,))
            if not c.fetchone():
                return jsonify({"error": "Utilisateur introuvable."}), 404
            c.execute(
                """SELECT id FROM user_reports
                   WHERE reporter_id=? AND reported_user_id=? AND status IN ('open', 'in_review')""",
                (request.user_id, reported_user_id),
            )
            if c.fetchone():
                return jsonify({"error": "Vous avez déjà un signalement en cours pour cet utilisateur."}), 409

            rid = str(uuid.uuid4())
            now = _now_iso()
            c.execute(
                """INSERT INTO user_reports (id, reporter_id, reported_user_id, reason, description, status, created_at)
                   VALUES (?, ?, ?, ?, ?, 'open', ?)""",
                (rid, request.user_id, reported_user_id, reason, description, now),
            )
            conn.commit()
            return jsonify({"id": rid, "status": "open", "message": "Signalement transmis à la modération."}), 201
        finally:
            conn.close()

    @bp.route("/api/admin/user-reports", methods=["GET"])
    @require_auth
    def admin_list_user_reports():
        role = get_authoritative_role(request.user_id)
        if role not in {"admin", "moderator"}:
            return jsonify({"error": "Accès réservé aux administrateurs et modérateurs."}), 403

        status_filter = request.args.get("status", "").strip().lower()
        params = []
        where = ""
        if status_filter:
            if status_filter not in VALID_REPORT_STATUSES:
                return jsonify({"error": "Statut de filtre invalide."}), 400
            where = "WHERE r.status = ?"
            params.append(status_filter)

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                f"""SELECT r.*,
                           u1.username AS reporter_username,
                           u2.username AS reported_username,
                           u2.status AS reported_user_status
                    FROM user_reports r
                    JOIN users u1 ON u1.id = r.reporter_id
                    JOIN users u2 ON u2.id = r.reported_user_id
                    {where}
                    ORDER BY r.created_at DESC
                    LIMIT 100""",
                tuple(params),
            )
            return jsonify({"reports": [dict(r) for r in c.fetchall()]}), 200
        finally:
            conn.close()

    @bp.route("/api/admin/user-reports/<rid>/status", methods=["PATCH"])
    @require_auth
    def admin_update_user_report(rid):
        role = get_authoritative_role(request.user_id)
        if role not in {"admin", "moderator"}:
            return jsonify({"error": "Accès réservé aux administrateurs et modérateurs."}), 403

        data = request.get_json(silent=True) or {}
        new_status = str(data.get("status", "")).strip().lower()
        decision_note = str(data.get("decision_note", "")).strip()
        if new_status not in VALID_REPORT_STATUSES:
            return jsonify({"error": "Statut invalide."}), 400

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT * FROM user_reports WHERE id=?", (rid,))
            row = c.fetchone()
            if not row:
                return jsonify({"error": "Signalement utilisateur introuvable."}), 404
            now = _now_iso()
            c.execute(
                """UPDATE user_reports
                   SET status=?, decision_note=?, decided_by=?, decided_at=?
                   WHERE id=?""",
                (new_status, decision_note, request.user_id, now, rid),
            )
            _write_audit(
                conn,
                request.user_id,
                role,
                "USER_REPORT_UPDATE",
                "user_report",
                rid,
                {"status": new_status, "decision_note": decision_note},
            )
            conn.commit()
            return jsonify({"id": rid, "status": new_status, "decision_note": decision_note}), 200
        finally:
            conn.close()

    @bp.route("/api/admin/users/<uid>/sanction", methods=["POST"])
    @require_auth
    def admin_sanction_user(uid):
        role = get_authoritative_role(request.user_id)
        if role != "admin":
            return jsonify({"error": "Accès réservé aux administrateurs."}), 403
        if uid == request.user_id:
            return jsonify({"error": "Auto-modération interdite."}), 400

        data = request.get_json(silent=True) or {}
        action = str(data.get("action", "")).strip().lower()
        reason = str(data.get("reason", "")).strip()
        report_id = str(data.get("report_id", "")).strip() or None
        duration_hours = data.get("duration_hours")

        if action not in VALID_SANCTIONS:
            return jsonify({"error": f"Action de sanction invalide : {action}"}), 400
        if not reason:
            return jsonify({"error": "Un motif est obligatoire pour toute décision."}), 400

        expires_at = None
        new_user_status = None
        if action == "warning":
            new_user_status = "warned"
        elif action == "suspend":
            hours = 24
            if duration_hours is not None:
                try:
                    hours = max(1, min(24 * 365, int(duration_hours)))
                except (TypeError, ValueError):
                    return jsonify({"error": "duration_hours invalide."}), 400
            expires_at = (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=hours)).isoformat()
            new_user_status = "suspended"
        elif action == "ban":
            new_user_status = "banned"
        elif action == "reactivate":
            new_user_status = "active"

        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute("SELECT id, status FROM users WHERE id=?", (uid,))
            if not c.fetchone():
                return jsonify({"error": "Utilisateur introuvable."}), 404

            sid = str(uuid.uuid4())
            now = _now_iso()
            c.execute(
                """INSERT INTO user_sanctions (id, user_id, admin_id, action, reason, expires_at, report_id, created_at)
                   VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
                (sid, uid, request.user_id, action, reason, expires_at, report_id, now),
            )
            if new_user_status is not None:
                c.execute(
                    "UPDATE users SET status=?, suspended_until=?, moderation_note=? WHERE id=?",
                    (new_user_status, expires_at, reason, uid),
                )
            if report_id:
                c.execute(
                    """UPDATE user_reports
                       SET status='resolved', decision=?, decision_note=?, decided_by=?, decided_at=?
                       WHERE id=?""",
                    (action, reason, request.user_id, now, report_id),
                )
            _write_audit(
                conn,
                request.user_id,
                role,
                f"USER_SANCTION_{action.upper()}",
                "user",
                uid,
                {"action": action, "reason": reason, "expires_at": expires_at, "report_id": report_id},
            )
            conn.commit()
            return jsonify({
                "sanction_id": sid,
                "user_id": uid,
                "action": action,
                "status": new_user_status,
                "expires_at": expires_at,
            }), 201
        except Exception:
            conn.rollback()
            raise
        finally:
            conn.close()

    @bp.route("/api/admin/users/<uid>/sanctions", methods=["GET"])
    @require_auth
    def admin_list_user_sanctions(uid):
        role = get_authoritative_role(request.user_id)
        if role not in {"admin", "moderator"}:
            return jsonify({"error": "Accès réservé aux administrateurs et modérateurs."}), 403
        conn = get_db_connection(row_factory=True)
        try:
            c = conn.cursor()
            c.execute(
                """SELECT s.*, u.username AS admin_username
                   FROM user_sanctions s
                   LEFT JOIN users u ON u.id = s.admin_id
                   WHERE s.user_id=?
                   ORDER BY s.created_at DESC""",
                (uid,),
            )
            return jsonify({"sanctions": [dict(r) for r in c.fetchall()]}), 200
        finally:
            conn.close()

    return bp
