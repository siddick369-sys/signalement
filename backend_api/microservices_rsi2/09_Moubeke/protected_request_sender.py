"""
Microservice 09 — Réception et préparation de la requête protégée (Création B1)
Membre : Moubeke
Rôle   : Assemble et transmet le nouveau signalement complet avec son en-tête d'authentification Bearer.
"""
from flask import Blueprint, request, jsonify

bp = Blueprint("moubeke_sender", __name__, url_prefix="/moubeke")

@bp.route("/prepare-payload", methods=["POST"])
def prepare():
    data = request.get_json(silent=True) or {}
    titre = data.get("titre", "Dégradation chaussée rue de la Paix")
    description = data.get("description", "Nid-de-poule dangereux pour les deux-roues")
    type_sig = data.get("type", "voirie")
    lat = data.get("latitude", 48.8566)
    lng = data.get("longitude", 2.3522)
    photo_url = data.get("photo_url", "https://picsum.photos/400/300")
    urgence = data.get("urgence", "moyen")

    payload = {
        "titre": titre,
        "description": description,
        "type": type_sig,
        "latitude": lat,
        "longitude": lng,
        "photo_url": photo_url,
        "urgence": urgence
    }

    return jsonify({
        "step": "09_Moubeke",
        "action": "Préparation du signalement B1 avec métadonnées avancées (A4, A5)",
        "destination": "POST /api/signalements",
        "payload_json": payload,
        "action_suivante": "Envoi sécurisé vers le middleware de Sakinatou (10) avec l'en-tête de Kratos (08)"
    }), 200
