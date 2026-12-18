"""
Microservice 04 — Vérification des identifiants (POST /auth/verify)
Membre : Ayouba
Rôle   : Réceptionne identifiant et mot de passe sur le serveur, vérifie en base et rejette avec 401 si invalide.
"""
from flask import Blueprint, request, jsonify
from config import get_db_connection
from db import verify_password

bp = Blueprint("ayouba_verifier", __name__, url_prefix="/ayouba")

@bp.route("/verify-credentials", methods=["POST"])
def verify():
    data = request.get_json(silent=True) or {}
    username = data.get("username", "").strip()
    password = data.get("password", "")

    if not username or not password:
        return jsonify({
            "step": "04_Ayouba",
            "result": "REJET",
            "code_http": 400,
            "error": "Identifiant et mot de passe requis."
        }), 400

    conn = get_db_connection()
    c = conn.cursor()
    c.execute("SELECT id, username, password_hash FROM users WHERE username = ?", (username,))
    user = c.fetchone()
    conn.close()

    if not user or not verify_password(password, user[2]):
        return jsonify({
            "step": "04_Ayouba",
            "result": "REJET",
            "code_http": 401,
            "error": "Identifiants invalides (Unauthorized). Mauvais identifiant ou mot de passe."
        }), 401

    return jsonify({
        "step": "04_Ayouba",
        "result": "SUCCÈS",
        "code_http": 200,
        "message": f"Utilisateur '{username}' authentifié avec succès.",
        "user_id": user[0],
        "action_suivante": "Transmission à Faiza (05) pour émission et signature du token JWT"
    }), 200
