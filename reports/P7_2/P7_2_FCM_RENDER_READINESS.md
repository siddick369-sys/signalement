# P7_2_FCM_RENDER_READINESS — Préparation FCM et Render Free (LOT 5)

**Statut :** **`VALIDATED WITH LIMITATIONS`**

## 1. Variables Render obligatoires
- `APP_ENV=production`, `SEED_DEMO_DATA=0`
- `DATABASE_URL` : **URI Transaction Pooler Supabase** (IPv4, port **`6543`**, `sslmode=require`)
- `JWT_SECRET_KEY`, `SECRET_KEY`
- `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_STORAGE_BUCKET=signalements-photos`
- `ALLOWED_HOSTS` (ex. `signalement-urbain-api.onrender.com`), `CORS_ALLOWED_ORIGINS` (explicite si Web)

## 2. FCM HTTP v1 & Firebase Android
- **Limitation actuelle :** `send_fcm_push_if_configured` utilise un jeton statique `FCM_ACCESS_TOKEN` (TTL **1 h**). Pour une production durable, remplacer par `google-auth` + `FCM_SERVICE_ACCOUNT_JSON` (renouvellement OAuth2 automatique) et intégrer côté Android `firebase_core`, `firebase_messaging`, `google-services.json`.
- **Fonctionnalités disponibles sans FCM :** toute l'application (signalements B1–B8, carte, photos Storage, thèmes Clair/Sombre/Auto, profil/avatar, cache local, chat avec consentement via polling contrôlé, modération utilisateurs, notifications in-app à l'ouverture). Seules les notifications Push système **lorsque l'application est fermée** dépendent de FCM.

## 3. Limites Render Free documentées
- **Rate limiter mémoire (`SlidingWindowRateLimiter`) :** local à chaque worker Gunicorn (`--workers 2` → seuil effectif jusqu'à 2×) et réinitialisé à chaque redémarrage/sleep Render.
- **Polling chat (`ChatDetailScreen`) :** polling toutes les `10s` actif **uniquement** lorsque l'écran de conversation est ouvert (`Timer` annulé dans `dispose()`), adapté aux contraintes Render Free sans WebSockets persistants.
