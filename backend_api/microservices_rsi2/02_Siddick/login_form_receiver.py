"""
Microservice 02 — Réception du formulaire de connexion
Membre : Siddick
Rôle   : Reçoit et pré-traite les données du formulaire de connexion (UI Login).
"""
from flask import Blueprint, request, jsonify

bp = Blueprint("siddick_login_ui", __name__, url_prefix="/siddick")

@bp.route("/preview-login", methods=["GET"])
def preview_login_ui():
    """Retourne la description fonctionnelle de l'UI de connexion."""
    return jsonify({
        "step": "02_Siddick",
        "ecran": "Interface Connexion Utilisateur",
        "champs": [
            {
                "nom": "username",
                "label": "Identifiant",
                "type": "text",
                "placeholder": "Ex: demo",
                "icone": "person"
            },
            {
                "nom": "password",
                "label": "Mot de passe",
                "type": "password",
                "masquage": True,
                "toggle_visibilite": True,
                "icone": "lock"
            }
        ],
        "composants": {
            "bouton_soumission": "Se connecter",
            "indicateur_chargement": "CircularProgressIndicator",
            "gestion_erreur": "Bannière d'alerte rouge dynamique"
        }
    }), 200

@bp.route("/receive-form", methods=["POST"])
def receive_form():
    """Réceptionne les données brutes saisies dans l'UI."""
    data = request.get_json(silent=True) or {}
    username = data.get("username", "")
    password = data.get("password", "")

    if not username and not password:
        return jsonify({
            "step": "02_Siddick",
            "status": "ERREUR_SAISIE",
            "message": "Les champs identifiant et mot de passe sont vides."
        }), 400

    return jsonify({
        "step": "02_Siddick",
        "status": "REÇU",
        "message": "Données UI reçues, prêtes pour la validation syntaxique de Edena",
        "username": username,
        "password_longueur": len(password),
        "password_masque": "•" * len(password)
    }), 200
