"""
Microservice 03 — Validation syntaxique des identifiants (Client Validator)
Membre : Edena
Rôle   : Contrôle le format de l'identifiant et du mot de passe avant tout envoi réseau.
"""
from flask import Blueprint, request, jsonify
import re

bp = Blueprint("edena_validator", __name__, url_prefix="/edena")

def validate_credentials(username: str, password: str):
    errors = []
    if not username:
        errors.append("L'identifiant est obligatoire.")
    elif len(username) < 3:
        errors.append("L'identifiant doit comporter au moins 3 caractères.")
    elif not re.match(r"^[a-zA-Z0-9_\.-]+$", username):
        errors.append("L'identifiant contient des caractères invalides (seuls lettres, chiffres, ., _ et - sont acceptés).")

    if not password:
        errors.append("Le mot de passe est obligatoire.")
    elif len(password) < 6:
        errors.append("Le mot de passe doit comporter au moins 6 caractères.")

    return {
        "is_valid": len(errors) == 0,
        "errors": errors
    }

@bp.route("/validate", methods=["POST"])
def validate_endpoint():
    data = request.get_json(silent=True) or {}
    username = data.get("username", "")
    password = data.get("password", "")

    result = validate_credentials(username, password)
    status_code = 200 if result["is_valid"] else 400

    return jsonify({
        "step": "03_Edena",
        "validation": result,
        "action_suivante": "Envoi HTTP vers Ayouba (POST /auth/verify)" if result["is_valid"] else "Correction requise côté client"
    }), status_code
