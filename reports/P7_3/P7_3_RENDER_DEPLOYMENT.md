# P7_3_RENDER_DEPLOYMENT — Guide de déploiement Render (LOT E)

## 1. Architecture vérifiée
- **Dockerfile (`backend_api/Dockerfile`) :** Python `3.11-slim`, utilisateur non-root `appuser`, `gunicorn --preload --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 main_server:app`.
- **Base de données :** `psycopg2-binary==2.9.9` compatible **Transaction Pooler Supabase (IPv4, port `6543`, `sslmode=require`)**.
- **Santé :** `/health` (200 sans DB) et `/ready` (200 avec `SELECT 1` DB, 503 si DB injoignable).

## 2. Variables Render à vérifier dans le Dashboard
- `APP_ENV=production`
- `SEED_DEMO_DATA=0`
- `DATABASE_URL=<URI Transaction Pooler IPv4 port 6543 de Supabase Prod>`
- `JWT_SECRET_KEY=<secret 64 hex>`
- `SECRET_KEY=<secret 64 hex>`
- `SUPABASE_URL=https://chbvbarvwxnlmwymavft.supabase.co`
- `SUPABASE_SERVICE_ROLE_KEY=<clé service_role>`
- `SUPABASE_STORAGE_BUCKET=signalements-photos`
- `ALLOWED_HOSTS=signalement-urbain-api.onrender.com`
- `CORS_ALLOWED_ORIGINS=<origines web autorisées, sans *>`
- *(Optionnels)* `TURNSTILE_SECRET_KEY`, `FCM_SERVICE_ACCOUNT_JSON`, `FCM_PROJECT_ID`

## 3. Actions exactes à effectuer manuellement sur Render
1. Dans **Render Dashboard → Environment**, remplacer `DATABASE_URL` par l'URI **Transaction Pooler** (port `6543`, IPv4) puis cliquer **Save Changes**.
2. Vérifier `GET https://signalement-urbain-api.onrender.com/ready` → doit retourner `200 {"status":"ready"}`.
3. Après autorisation et push du code P7 sur `main`, cliquer **Manual Deploy → Deploy latest commit**.
