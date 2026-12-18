"""
Microservice 05 — Émission et signature du jeton d'accès (Token Issuer)
Membre : Faiza
Rôle   : Génère et signe cryptographiquement le JWT (Header, Payload, Signature).
"""
from flask import Blueprint, request, jsonify
import jwt, uuid, datetime, base64, json

bp = Blueprint("faiza_issuer", __name__, url_prefix="/faiza")
SECRET_KEY = "signalement_rsi2_secret_key_2026_super_secure_32bytes"

def parse_jwt_unverified(token: str):
    """Découpe pédagogiquement le JWT en ses 3 parties."""
    parts = token.split(".")
    if len(parts) != 3:
        return {}
    def b64_decode(s):
        s += "=" * ((4 - len(s) % 4) % 4)
        return json.loads(base64.urlsafe_b64decode(s).decode("utf-8"))
    try:
        return {
            "header": b64_decode(parts[0]),
            "payload": b64_decode(parts[1]),
            "signature_tronquee": parts[2][:16] + "...[HMAC-SHA256]"
        }
    except Exception:
        return {}

@bp.route("/generate-token", methods=["POST"])
def generate():
    data = request.get_json(silent=True) or {}
    user_id = data.get("user_id", str(uuid.uuid4()))
    username = data.get("username", "demo")
    ttl_seconds = int(data.get("ttl_seconds", 3600))

    jti = str(uuid.uuid4())
    now = datetime.datetime.now(datetime.timezone.utc)
    exp = now + datetime.timedelta(seconds=ttl_seconds)

    payload = {
        "sub": user_id,
        "username": username,
        "jti": jti,
        "iat": int(now.timestamp()),
        "exp": int(exp.timestamp())
    }

    token = jwt.encode(payload, SECRET_KEY, algorithm="HS256")
    structure = parse_jwt_unverified(token)

    return jsonify({
        "step": "05_Faiza",
        "action": "Jeton généré et signé avec succès",
        "access_token": token,
        "token_type": "Bearer",
        "structure_jwt": structure,
        "algorithme": "HS256",
        "jti": jti,
        "action_suivante": "Julien (06) calcule et gère la durée de validité (TTL)"
    }), 200

@bp.route("/inspect-token", methods=["POST"])
def inspect():
    data = request.get_json(silent=True) or {}
    token = data.get("token", "")
    structure = parse_jwt_unverified(token)
    return jsonify({
        "step": "05_Faiza",
        "token_analyse": token[:30] + "...[tronqué]",
        "details": structure
    }), 200
