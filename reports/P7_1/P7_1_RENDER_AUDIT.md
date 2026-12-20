# P7_1_RENDER_AUDIT — Audit de compatibilité Render Free et Gunicorn (LOT 5)

**Fichiers audités :** [Dockerfile](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/Dockerfile), [config.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/config.py), [db.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/db.py), [main_server.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py), [security_utils.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/security_utils.py)

## 1. Analyse Gunicorn & PostgreSQL Transaction Pooler (port 6543)
- **Commande Gunicorn (`Dockerfile:33`) :** `exec gunicorn --preload --bind 0.0.0.0:${PORT:-5000} --workers 2 --threads 4 --timeout 60 ... main_server:app`.
- **Compatibilité `psycopg2` + Transaction Pooler Supabase (port `6543`) :** **OUI, COMPATIBLE.**
  - `open_connection()` (`db.py:124-130`) crée une connexion dédiée par requête avec `connect_timeout=10` et `sslmode=require` (ajouté automatiquement par `normalize_postgres_url`), puis la ferme en fin de requête (`conn.close()`).
  - Aucune connexion globale partagée entre `--preload` et les workers après fork, et aucune requête préparée nommée (`PREPARE`) ni variable de session persistante incompatibles avec le mode Transaction Pooler de PgBouncer/Supavisor.
- **Endpoints `/health` et `/ready` :**
  - `/health` (`200`) : ne dépend pas de PostgreSQL → permet à Render de valider le démarrage du conteneur même pendant une coupure réseau DB.
  - `/ready` (`200` / `503`) : exécute `SELECT 1` via `get_db_connection()`. C'est lui qui a révélé immédiatement l'erreur IPv6 de l'ancienne `DATABASE_URL` directe (`db.*.supabase.co:5432`).

## 2. Anomalies et limites sur Render Free
| Gravité | Composant | Cause | Preuve | Recommandation |
|---|---|---|---|---|
| **Bloquante (Config Render)** | Variable `DATABASE_URL` sur Render | L'URL directe `db.chbvbarvwxnlmwymavft.supabase.co:5432` résout en IPv6, injoignable depuis Render (`Network is unreachable`). | Logs Render fournis par l'utilisateur (`psycopg2.OperationalError`). | Remplacer `DATABASE_URL` sur Render par l'URI **Transaction Pooler** IPv4 (port `6543`). |
| **Faible (Design Render Free)** | `SlidingWindowRateLimiter` (`security_utils.py`) | Stockage en mémoire locale au processus ; avec `--workers 2`, chaque worker maintient son propre compteur (seuil effectif jusqu'à 2×) et les compteurs sont réinitialisés au redémarrage/sleep Render. | `Dockerfile:33`, `security_utils.py:34-67`. | Acceptable pour Render Free sans Redis ; passer sur Redis managé si passage à un plan payant multi-instances. |
| **Info** | Réveil après inactivité (~25–50s) | Mise en veille automatique Render Free après 15 min d'inactivité. | Observé lors du test `/health` (26s). | Timeouts Flutter déjà ajustés à `20s` (REST) et `45s` (multipart) dans `auth_interceptor.dart`. |
