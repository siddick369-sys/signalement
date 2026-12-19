# P5 — Configuration de Déploiement Render

**Service :** Backend Flask Docker (`backend_api/`)

---

| Paramètre Render | Valeur exacte recommandée | Justification vérifiée |
|---|---|---|
| **Runtime** | `Docker` | `backend_api/Dockerfile` testé (`docker build` exit `0`). |
| **Root Directory** | `backend_api` | Contient `Dockerfile`, `requirements.txt`, `main_server.py`. |
| **Branch** | `main` | Branche principale après commit/push autorisé. |
| **Health Check Path** | `/health` | Route `GET /health` retourne `HTTP 200` (`{"status":"ok","mode":"production"}`). |
| **Commande démarrage** | *(définie dans `Dockerfile` `CMD`)* | `gunicorn --preload --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 ... main_server:app` |
| **Utilisateur conteneur** | `appuser` (non-root) | Configuré dans `Dockerfile`. |
| **Dépendances** | Épinglées (`requirements.txt`) | `Flask==3.1.3`, `gunicorn==22.0.0`, `psycopg2-binary==2.9.9`, `PyJWT==2.13.0`, `Flask-CORS==6.0.5`, `requests==2.34.2`, `Werkzeug==3.1.9`. |
| **Données démo** | Désactivées (`SEED_DEMO_DATA=0`) | Aucune injection démo ni dépendance SQLite en production. |
