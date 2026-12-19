# P4.5 — Audit Docker, Gunicorn & Préparation Render

**Date :** 19 décembre 2026  

---

## 1. Docker (`backend_api/Dockerfile` & `requirements.txt`)
- Base `python:3.11-slim`, `libpq5`, dépendances épinglées (`Flask==3.1.3`, `gunicorn==22.0.0`, `psycopg2-binary==2.9.9`, `PyJWT==2.13.0`, `Flask-CORS==6.0.5`, `requests==2.34.2`, `Werkzeug==3.1.9`).
- Exécution en utilisateur non-root (`appuser`), aucun secret copié dans l'image, `HEALTHCHECK` intégré sur `/health`.

## 2. Gunicorn & Render Free
- Commande : `gunicorn --preload --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 ... main_server:app`.
- Compatibilité Render Free : `PORT` dynamique respecté, `init_db()` non bloquant en `try/except`, `SEED_DEMO_DATA=0` en production (aucune dépendance à SQLite local en prod), aucun worker de fond ni keep-alive artificiel.
- **Checklist obligatoire pour le déploiement Render :**
  - `APP_ENV=production`, `SEED_DEMO_DATA=0`
  - `DATABASE_URL` (PostgreSQL Supabase), `JWT_SECRET_KEY`, `SECRET_KEY` (aléatoires >= 32 octets)
  - `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_STORAGE_BUCKET=signalements-photos`
  - `ALLOWED_HOSTS=<service>.onrender.com` (ne pas laisser vide)
  - `CORS_ALLOWED_ORIGINS` (à renseigner explicitement si un frontend Web est utilisé)
