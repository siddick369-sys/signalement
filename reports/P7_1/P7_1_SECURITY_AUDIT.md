# P7_1_SECURITY_AUDIT — Audit de sécurité et contrôle IDOR des endpoints P7

**Fichiers audités :** [p7_features.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/p7_features.py), [security_utils.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/security_utils.py), [main_server.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py)

## 1. Contrôle par endpoint (Authentification, Autorisation, IDOR)
| Endpoint | Auth | Contrôle de propriété / rôle | Résultat audit |
|---|---|---|---|
| `GET /api/users/me/profile` | `@require_auth` | Utilise `request.user_id` uniquement ; exclut `password_hash` et `moderation_note` | **Conforme** |
| `GET /api/users/<uid>/public-profile` | `@require_auth` | Retourne uniquement `id, username, role, avatar_url` | **Conforme** |
| `POST/DELETE /api/users/me/avatar` | `@require_auth` | `request.user_id`, magic bytes (`detect_image_mime`), limite 5 Mo, UUID aléatoire, nettoyage ancien `avatar_*` après commit | **Conforme** |
| `POST/DELETE /api/notifications/push-token` | `@require_auth` | `DELETE` scopé par `user_id=?` ; `POST` réassocie le token d'appareil au compte connecté | **Conforme** |
| `PATCH /api/notifications/preferences` & `/read` | `@require_auth` | Scopé exclusivement sur `request.user_id` | **Conforme** |
| `POST/DELETE /api/users/<uid>/block`, `GET /me/blocks` | `@require_auth` | Scopé sur `request.user_id`, bloque l'auto-blocage (`400`), clôture les conversations actives | **Conforme** |
| `POST/GET /api/chat/conversations` | `@require_auth` | Liste filtrée sur `requester_id=? OR recipient_id=?`, refus si bloqué (`403`) | **Conforme** |
| `POST /api/chat/conversations/<cid>/respond` | `@require_auth` | Seul `recipient_id == request.user_id` peut accepter/refuser (`403` sinon) | **Conforme** |
| `GET/POST /api/chat/conversations/<cid>/messages`, `POST /close` | `@require_auth` | Tiers rejeté (`403`), envoi interdit si `status != 'accepted'` (`403`) ou si blocage actif (`403`) | **Conforme** |
| `POST /api/user-reports` | `@require_auth` | Empêche auto-signalement (`400`), doublon actif (`409`), masque l'identité du déclarant aux citoyens | **Conforme** |
| `GET/PATCH /api/admin/user-reports*` | `@require_auth` | Rôle lu en base (`_get_authoritative_role_by_id`), réservé `admin`/`moderator` (`403` sinon) | **Conforme** |
| `POST /api/admin/users/<uid>/sanction` | `@require_auth` | Réservé `admin` uniquement (`403` pour `citizen` et `moderator`), interdit auto-modération (`400`), journalisé dans `audit_logs` | **Conforme** |
| `GET /api/admin/users/<uid>/sanctions` | `@require_auth` | Réservé `admin`/`moderator` (`403` sinon) | **Conforme** |

## 2. Anomalies de sécurité détectées
| Gravité | Fichier / Endpoint | Cause | Preuve | Correction recommandée |
|---|---|---|---|---|
| **Moyenne** | `p7_features.py` (`check_user_active_status`) | Le bloc `except Exception: return True, "ok"` destiné à la compatibilité avant migration `006` est **fail-open** si une panne DB survient pendant la vérification d'un compte suspendu/banni. | `backend_api/p7_features.py` lignes 202–205. | Ne tolérer que l'erreur SQL précise de colonne absente (`UndefinedColumn` / `no such column`) et échouer fermé (`503`/`403`) sur toute autre erreur DB. |
| **Faible** | `p7_features.py` (`request_conversation`) | Si B rejette la demande de A (`status='rejected'`), A peut renvoyer immédiatement une nouvelle demande (sauf si B bloque A). | `backend_api/p7_features.py` lignes 505–510. | Ajouter un délai de refroidissement (ex. 24h) après un `rejected` avant toute nouvelle demande vers le même destinataire. |
| **Info** | `main_server.py` (`verify_antibot_token`) | Cloudflare Turnstile reste inactif tant que `TURNSTILE_SECRET_KEY` n'est pas configuré sur Render (jamais de confiance à `captcha=true`). | `backend_api/security_utils.py` lignes 76–86. | Configurer `TURNSTILE_SECRET_KEY` en production si une protection anti-bot active est requise sur `/auth/register` et `/auth/login`. |
