# 04 — DOCKERISATION PRODUCTION DU BACKEND FLASK (PHASE 4)

**Statut :** **IMAGE CONSTRUITE ET VALIDÉE EN CONTENEUR LOCAL** (`signalement-backend:test`)

---

## 1. Fichiers créés (`backend_api/`)

- `Dockerfile` :
  - Image de base : `python:3.11-slim` + `libpq5` (client PostgreSQL).
  - Utilisateur non-root : `appuser`.
  - Variables par défaut : `PYTHONDONTWRITEBYTECODE=1`, `PYTHONUNBUFFERED=1`, `APP_ENV=production`, `PORT=5000`.
  - Serveur WSGI : `gunicorn --preload --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 --access-logfile - --error-logfile - main_server:app`.
  - `HEALTHCHECK` intégré sur `/health`.
- `.dockerignore` : exclut `.git`, `.venv`, `__pycache__`, `*.db`, `uploads/`, `.env*`, `migrations/`, `*.apk`, `deployment_reports/`, `AUDIT_OFFLINE_AUTONOME/`, `release_candidate_2026_12_18/`.
- `requirements.txt` : versions épinglées (`Flask==3.1.3`, `Flask-CORS==6.0.5`, `PyJWT==2.13.0`, `Werkzeug==3.1.9`, `psycopg2-binary==2.9.9`, `requests==2.34.2`, `gunicorn==22.0.0`).

---

## 2. Preuves de vérification Docker locale

- **Construction image :** `docker build -t signalement-backend:test .` -> `exit code 0`.
- **Sécurité image :**
  - Exécution vérifiée sous utilisateur non-root (`docker exec sig-docker-verify whoami` -> `appuser`).
  - Absence de base SQLite locale copiée (`ls -la /app/signalements.db` -> `No such file or directory`).
- **Exécution Gunicorn `--preload` :** 2 workers (`gthread`), 0 erreur ni redémarrage de worker, `HEALTHCHECK` interne `200`, et **9/9 tests E2E HTTP réussis** contre `http://127.0.0.1:5509`.
- **Limite honnête de ce test local :** `DATABASE_URL` et `SUPABASE_URL`/`SUPABASE_SERVICE_ROLE_KEY` n'étaient pas encore fournis lors du test local (en attente de l'autorisation **Étape D** pour créer le projet Supabase `signalement-urbain-prod`). Le conteneur a donc validé le chemin de repli interne en attendant les identifiants Supabase réels.
