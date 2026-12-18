"""
Microservice 07 — Réception et mise en session du jeton côté mobile
Membre : Nguetche
Rôle   : Réceptionne le payload JSON retourné par le backend et active l'état connecté en mémoire vive (RAM).
"""
from flask import Blueprint, request, jsonify

bp = Blueprint("nguetche_session", __name__, url_prefix="/nguetche")

# Simulation de session active en mémoire vive (sans stockage persistant)
_current_session = {
    "is_logged_in": False,
    "user_id": None,
    "username": None,
    "token_memoire": None,
    "type_stockage": "RAM (ChangeNotifierProvider) - Sans SQLite (GLO1) ni SecureStorage (RSI3)"
}

@bp.route("/session-status", methods=["GET"])
def get_session():
    return jsonify({
        "step": "07_Nguetche",
        "session_active": _current_session
    }), 200

@bp.route("/store-token-in-session", methods=["POST"])
def store_token():
    data = request.get_json(silent=True) or {}
    token = data.get("access_token", "")
    username = data.get("username", "")
    user_id = data.get("user_id", "")

    if not token:
        return jsonify({
            "step": "07_Nguetche",
            "error": "Aucun jeton reçu."
        }), 400

    _current_session["is_logged_in"] = True
    _current_session["token_memoire"] = token
    _current_session["username"] = username
    _current_session["user_id"] = user_id

    return jsonify({
        "step": "07_Nguetche",
        "result": "SESSION_ACTIVÉE",
        "message": "Jeton réceptionné avec succès et conservé en mémoire vive pour la session courante.",
        "username": username,
        "token_preview": token[:25] + "...[stocké en RAM]",
        "perimetre_rsi2": "Session volatile. Le stockage sécurisé persistant est réservé au groupe RSI 3."
    }), 200
