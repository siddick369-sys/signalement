# P7_1_POSTGRES17_TESTS — Tests d'intégration PostgreSQL (LOT 3)

## 1. Environnement et limitation PG 17 documentée
- **PostgreSQL 17 local (`postgres:17-alpine`) :** le téléchargement Docker Hub de `postgres:17-alpine` s'est bloqué sur la couche binaire principale (`task-3747` annulée après > 2 min sans progression).
- **Supabase Production & Staging (`17.12.0.010`) :** non modifiés, conformément aux interdictions de la mission.
- **Environnement exécuté :** conteneur Docker isolé **`postgres:16-alpine` (`PostgreSQL 16.15`)** déjà présent localement (`p7_1_pg16_isolated`, port `127.0.0.1:55432`).

## 2. Résultats réels obtenus sur PostgreSQL 16.15 isolé
1. **Migrations `001`, `003`, `004`, `005`, `006` (double passe d'idempotence `ON_ERROR_STOP=1`) :**
   - Passe 1 : `EXIT=0` sur les 5 fichiers.
   - Passe 2 : `EXIT=0` sur les 5 fichiers (notices `already exists, skipping`).
   - **RLS vérifiée :** `rowsecurity = t` sur les **13 tables `public`**.
2. **Suite `test_p1_postgres16.py` (`python -m unittest discover -s tests -p "test_p1_postgres16.py" -v`) :**
   - **`5/5` PASS (`PG16_TEST_EXIT=0`, 10.283s)** — cycle de vie, concurrence, CASCADE, blocage du rôle non privilégié `app_anon` par RLS.
3. **Anomalie critique détectée et corrigée grâce au test PostgreSQL P7 (`p7_1_pg_check.py`) :**
   - **Avant correctif :** `POST /api/admin/users/<uid>/sanction` échouait avec `psycopg2.errors.CheckViolation` sur `audit_logs_action_check` (contrainte `004_p2_admin_audit.sql` limitée à `STATUS_CHANGE`, `STATUS_REJECT`, `ROLE_CHANGE`) et `audit_logs_resource_type_check` (limitée à `signalement`, `user`).
   - **Correctif appliqué dans [006_p7_features.sql](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/migrations/006_p7_features.sql) :** extension idempotente des deux contraintes `CHECK` pour inclure `CSV_EXPORT`, `USER_REPORT_UPDATE`, `USER_SANCTION_*` et `user_report`.
   - **Après correctif :** double passe de migrations `EXIT=0` + **`PG_P7_E2E_OK` (`PG_P7_EXIT=0`)** couvrant profil, préférences booléennes, `push_tokens`, chat avec consentement, contrôles IDOR tiers (`403`), signalement utilisateur, suspension immédiate bloquant le JWT (`403`) et réactivation (`200`).

## 3. Point restant
- Confirmer la réexécution sur **PostgreSQL 17.12** (lors du déploiement autorisé ou dès disponibilité d'un conteneur PG 17).
