"""
Microservice 10 — Gardien Backend des Requêtes Protégées (Auth Middleware)
Membre : Sakinatou
Rôle   : Valide le jeton sur les requêtes protégées, autorise l'enregistrement (201 Created) ou rejette (401 Unauthorized).
"""
from flask import Blueprint, request, jsonify
import jwt
from config import SECRET_KEY, get_db_connection

bp = Blueprint("sakinatou_middleware", __name__, url_prefix="/sakinatou")

def verify_request_auth(headers):
    auth = headers.get("Authorization", "")
    if not auth.startswith("Bearer "):
        return False, "En-tête Authorization manquant ou ne commençant pas par 'Bearer '.", 401, None

    token = auth[7:].strip()
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
        jti = payload.get("jti")

        # Vérifier si le jeton a été révoqué (déconnexion par Ita)
        conn = get_db_connection()
        c = conn.cursor()
        c.execute("SELECT 1 FROM revoked_tokens WHERE jti = ?", (jti,))
        is_revoked = c.fetchone() is not None
        conn.close()

        if is_revoked:
            return False, "Jeton révoqué suite à une déconnexion.", 401, None

        return True, "Jeton authentique et valide.", 200, payload

    except jwt.ExpiredSignatureError:
        return False, "Jeton expiré (durée TTL dépassée).", 401, None
    except jwt.InvalidTokenError as e:
        return False, f"Signature ou jeton invalide : {str(e)}", 401, None

@bp.route("/verify-header-token", methods=["POST"])
def verify_header():
    is_ok, message, code, payload = verify_request_auth(request.headers)
    if is_ok:
        return jsonify({
            "step": "10_Sakinatou",
            "decision": "AUTORISÉ (201 Created)",
            "message": message,
            "utilisateur_identifie": payload.get("username"),
            "user_id": payload.get("sub"),
            "statut_operation": "Enregistrement en base autorisé"
        }), 201
    else:
        return jsonify({
            "step": "10_Sakinatou",
            "decision": "REFUSÉ (401 Unauthorized)",
            "erreur": message,
            "statut_operation": "Opération annulée, aucune modification en base"
        }), code
