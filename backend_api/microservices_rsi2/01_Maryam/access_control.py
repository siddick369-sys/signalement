"""
Microservice 01 — Contrôle d'accès Mode Visiteur
Membre : Maryam
Rôle   : Autorise la consultation sans compte, bloque la création.
"""
from flask import Blueprint, request, jsonify
import jwt

bp = Blueprint("maryam_access", __name__, url_prefix="/maryam")
SECRET_KEY = "signalement_rsi2_secret_key_2026_super_secure_32bytes"

ROUTES_PUBLIQUES = ["/api/signalements", "/api/signalements/<id>"]
ROUTES_PROTEGEES = ["/api/signalements [POST]", "/auth/logout"]

def is_authenticated(req) -> bool:
    """Vérifie la présence et la validité basique du token sans vérifier la révocation."""
    auth = req.headers.get("Authorization", "")
    if not auth.startswith("Bearer "):
        return False
    try:
        jwt.decode(auth[7:], SECRET_KEY, algorithms=["HS256"])
        return True
    except Exception:
        return False

@bp.route("/check-access", methods=["GET"])
def check_access():
    action = request.args.get("action", "read")
    authenticated = is_authenticated(request)
    if action == "read":
        return jsonify({
            "action": "read",
            "access": "AUTORISÉ",
            "message": "Consultation libre sans compte",
            "authenticated": authenticated
        }), 200
    elif action == "create":
        if authenticated:
            return jsonify({
                "action": "create",
                "access": "AUTORISÉ",
                "message": "Création permise — utilisateur connecté",
                "authenticated": True
            }), 200
        else:
            return jsonify({
                "action": "create",
                "access": "BLOQUÉ",
                "redirect": "/auth/login",
                "message": "Connexion requise pour créer un signalement",
                "authenticated": False
            }), 403

@bp.route("/routes", methods=["GET"])
def show_routes():
    return jsonify({
        "routes_publiques": ROUTES_PUBLIQUES,
        "routes_protegees": ROUTES_PROTEGEES,
        "description": "Maryam — Garde d'accès mode visiteur vs connecté"
    }), 200
