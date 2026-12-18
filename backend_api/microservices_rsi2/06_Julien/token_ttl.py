"""
Microservice 06 — Gestion de la durée de validité du jeton (Token TTL / Expiration)
Membre : Julien
Rôle   : Détermine la durée de vie du jeton et calcule le temps restant avant expiration.
"""
from flask import Blueprint, request, jsonify
import jwt, datetime

bp = Blueprint("julien_ttl", __name__, url_prefix="/julien")
SECRET_KEY = "signalement_rsi2_secret_key_2026_super_secure_32bytes"

@bp.route("/calculate-ttl", methods=["POST"])
def calculate_ttl():
    data = request.get_json(silent=True) or {}
    token = data.get("token", "")

    if not token:
        return jsonify({
            "step": "06_Julien",
            "error": "Aucun jeton fourni pour le calcul du TTL."
        }), 400

    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=["HS256"])
        exp_ts = payload.get("exp", 0)
        iat_ts = payload.get("iat", 0)
        now_ts = int(datetime.datetime.now(datetime.timezone.utc).timestamp())

        remaining_seconds = max(0, exp_ts - now_ts)
        total_ttl = max(1, exp_ts - iat_ts)
        pct_left = round((remaining_seconds / total_ttl) * 100, 1)

        is_expired = remaining_seconds == 0

        return jsonify({
            "step": "06_Julien",
            "status": "EXPIRÉ" if is_expired else "VALIDE",
            "temps_restant_secondes": remaining_seconds,
            "duree_totale_secondes": total_ttl,
            "pourcentage_restant": pct_left,
            "expiration_iso": datetime.datetime.utcfromtimestamp(exp_ts).isoformat() + "Z",
            "date_actuelle_iso": datetime.datetime.utcfromtimestamp(now_ts).isoformat() + "Z",
            "action_si_expire": "Rejet 401 Unauthorized par le middleware et reconnexion requise"
        }), 200

    except jwt.ExpiredSignatureError:
        return jsonify({
            "step": "06_Julien",
            "status": "EXPIRÉ",
            "error": "Le jeton a expiré (ExpiredSignatureError).",
            "temps_restant_secondes": 0
        }), 401
    except jwt.InvalidTokenError as e:
        return jsonify({
            "step": "06_Julien",
            "status": "INVALIDE",
            "error": f"Jeton invalide: {str(e)}"
        }), 400
