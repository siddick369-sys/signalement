# 05 — PRÉPARATION DU BACKEND POUR RENDER (PHASE 5)

---

## 1. Paramètres du Web Service Render

- **Type de service :** `Web Service`
- **Runtime :** `Docker`
- **Branche Git :** `main` (dépôt Git propre à initialiser et pousser manuellement sans secrets ni SQLite/APK)
- **Root Directory :** `backend_api`
- **Dockerfile Path :** `Dockerfile` (relatif à `backend_api`, soit `backend_api/Dockerfile`)
- **Région conseillée :** **Frankfurt (`EU Central`)** (au plus proche de la région Supabase `eu-west-3` Paris pour minimiser la latence SQL)
- **Health Check Path :** `/health` (répond `200 {"status": "ok"}` sans révéler de secrets ni dépendre de l'en-tête `Host`)
- **Readiness Endpoint :** `/ready` (exécute `SELECT 1` sur Supabase PostgreSQL ; `200` ou `503`)
- **Commande de démarrage :** définie dans `Dockerfile` (`gunicorn --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 ... main_server:app`)

---

## 2. Hôtes autorisés (`ALLOWED_HOSTS`) et CORS (`CORS_ALLOWED_ORIGINS`)

- **Validation des hôtes (`ALLOWED_HOSTS`) :**
  - Implémentée via `@app.before_request` dans `backend_api/main_server.py`.
  - Si `ALLOWED_HOSTS` est renseigné (ex. `signalement-urbain.onrender.com`), toute requête API avec un en-tête `Host` non listé est rejetée en `400` (sauf `/health` pour les sondes internes Render).
  - Ne jamais coder un domaine Render fictif en dur ni utiliser `*` pour contourner la sécurité.
- **CORS (`CORS_ALLOWED_ORIGINS`) :**
  - Méthodes autorisées : `GET`, `POST`, `PUT`, `DELETE`, `OPTIONS`.
  - En-têtes autorisés : `Authorization`, `Content-Type`, `Accept`.
  - Si `CORS_ALLOWED_ORIGINS` est défini (ex. domaine Flutter Web), seules ces origines sont autorisées ; sans `supports_credentials=True` avec `*`.
  - Sur Android natif, CORS n'intervient pas (seuls HTTPS, DNS et `INTERNET` s'appliquent).
