"""
Microservice 11 — Déconnexion et Révocation du Jeton (POST /auth/logout)
Membre : Ita
Rôle   : Révoque le jeton côté serveur (inscription en liste noire revoked_tokens) et purge la session mémoire mobile.
"""
from flask import Blueprint, request, jsonify
import jwt, datetime
from config import SECRET_KEY, IS_POSTGRES, get_db_connection

bp = Blueprint("ita_logout", __name__, url_prefix="/ita")

@bp.route("/logout", methods=["POST"])
def logout():
    auth = request.headers.get("Authorization", "")
    if not auth.startswith("Bearer "):
        return jsonify({
            "step": "11_Ita",
            "statut": "ERREUR",
            "message": "En-tête Authorization manquant."
        }), 400

    token = auth[7:].strip()
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
        jti = payload.get("jti")

        # Inscription du jti dans la table de révocation SQLite (liste noire)
        conn = get_db_connection()
        c = conn.cursor()
        if IS_POSTGRES:
            c.execute("""
                INSERT INTO revoked_tokens (jti, revoked_at)
                VALUES (?, ?) ON CONFLICT (jti) DO NOTHING
            """, (jti, datetime.datetime.now(datetime.timezone.utc).isoformat()))
        else:
            c.execute("""
                INSERT OR IGNORE INTO revoked_tokens (jti, revoked_at)
                VALUES (?, ?)
            """, (jti, datetime.datetime.now(datetime.timezone.utc).isoformat()))
        conn.commit()
        conn.close()

        return jsonify({
            "step": "11_Ita",
            "statut": "RÉVOQUÉ",
            "code_http": 200,
            "message": "Déconnexion réussie : jeton révoqué côté serveur et session vidée côté client.",
            "jti_revoque": jti,
            "impact": "Toute future requête avec ce jeton sera bloquée avec 401 Unauthorized"
        }), 200

    except jwt.ExpiredSignatureError:
        return jsonify({
            "step": "11_Ita",
            "statut": "DÉJÀ_EXPIRÉ",
            "message": "Le jeton était déjà expiré."
        }), 200
    except jwt.InvalidTokenError as e:
        return jsonify({
            "step": "11_Ita",
            "statut": "ERREUR",
            "message": f"Jeton invalide : {str(e)}"
        }), 400

@bp.route("/list-revoked", methods=["GET"])
def list_revoked():
    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT jti, revoked_at FROM revoked_tokens ORDER BY revoked_at DESC LIMIT 5")
    rows = [{"jti": r[0], "revoked_at": str(r[1])} for r in c.fetchall()]
    conn.close()
    return jsonify({
        "step": "11_Ita",
        "total_revoques": len(rows),
        "derniers_revoques": rows
    }), 200
