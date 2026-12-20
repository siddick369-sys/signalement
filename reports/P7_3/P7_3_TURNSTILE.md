# P7_3_TURNSTILE — Audit et tests Cloudflare Turnstile (LOT C)

**Statut :** **`VALIDATED WITH LIMITATIONS`**

## 1. Vérification côté serveur (`backend_api/security_utils.py`)
- `verify_antibot_token(token, remote_ip)` interroge `https://challenges.cloudflare.com/turnstile/v0/siteverify` avec timeout `5s`.
- Ne fait **jamais** confiance à un champ `captcha=true` envoyé par le client.
- Journalise les codes d'erreur Cloudflare sans jamais exposer `TURNSTILE_SECRET_KEY` ni le jeton complet.
- **Tests unitaires exécutés (`test_10_turnstile_all_response_scenarios` — PASS) :**
  - Jeton valide (`success: true`) → autorisé.
  - Jeton absent → refusé (`403`).
  - Jeton invalide (`invalid-input-response`) → refusé (`403`).
  - Jeton expiré ou réutilisé (`timeout-or-duplicate`) → refusé (`403`) avec message explicite.
  - Service Cloudflare indisponible / timeout → refusé (`403`).

## 2. État côté clients Flutter (Web & Android)
- **Limitation documentée :** ni `TURNSTILE_SECRET_KEY` côté Render ni `TURNSTILE_SITE_KEY` / widget Turnstile (Web JS ou WebView Android) ne sont actuellement configurés.
- **Conséquence honnête :** l'anti-bot Turnstile côté backend est prêt et testé unitairement, mais **n'est pas encore actif sur les parcours réels** sur Render/Android/Web tant que `TURNSTILE_SECRET_KEY` et un widget client générateur de jeton ne sont pas configurés.
