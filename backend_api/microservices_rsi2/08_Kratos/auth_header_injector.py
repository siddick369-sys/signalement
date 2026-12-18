"""
Microservice 08 — Injection de l'en-tête HTTP Authorization
Membre : Kratos
Rôle   : Construit l'en-tête standard 'Authorization: Bearer <token>' pour les requêtes protégées.
"""
from flask import Blueprint, request, jsonify

bp = Blueprint("kratos_header", __name__, url_prefix="/kratos")

@bp.route("/build-header", methods=["POST"])
def build_header():
    data = request.get_json(silent=True) or {}
    token = data.get("token", "")
    target_route = data.get("route", "/api/signalements")

    if not token:
        return jsonify({
            "step": "08_Kratos",
            "statut": "NON_AUTHENTIFIÉ",
            "headers": {
                "Content-Type": "application/json"
            },
            "avertissement": "Aucun jeton fourni : l'en-tête 'Authorization' est absent. La requête sera rejetée avec 401."
        }), 200

    header_value = f"Bearer {token}"

    return jsonify({
        "step": "08_Kratos",
        "statut": "PRÊT_À_L_ENVOI",
        "route_cible": target_route,
        "methode": "POST",
        "headers_injectes": {
            "Content-Type": "application/json",
            "Authorization": header_value[:35] + "...[Jeton Bearer complet]",
            "User-Agent": "SignalementUrbain-Flutter/1.0"
        },
        "description": "L'intercepteur HTTP injecte de manière transparente le jeton d'accès dans chaque requête sortante."
    }), 200
