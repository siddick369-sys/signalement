# P7_3_TEST_RESULTS — Résultats complets des tests (LOT F)

| Domaine | Commande / Vérification | Résultat | Statut |
|---|---|---|---|
| Backend SQLite + P7 | `python -m unittest discover -s tests -p "test_*.py" -v` | `38` exécutés : **`33` OK**, `5` skipped (`TEST_POSTGRES_URL` non défini) | **PASS** |
| PostgreSQL isolé (P7.2) | `postgres:16-alpine` (`PostgreSQL 16.15`) | Migrations `001`–`006` (double passe `EXIT=0`), `5/5` `test_p1_postgres16.py` PASS, `PG_P7_E2E_OK` | **PASS** *(limitation : PG 16.15, pas PG 17)* |
| Flutter `pub get` | `flutter pub get` | Résolution complète des dépendances (`EXIT=0`) | **PASS** |
| Analyse statique Dart | `dart analyze lib/ test/` | `0` erreur, `0` warning (`15` infos préexistantes), `EXIT=0` | **PASS** |
| Tests Flutter | `flutter test --no-pub` | **`45/45` PASS** (`All tests passed!`) | **PASS** |
| Build Docker | `docker build -t signalement-backend:p7_3 .` | Image construite avec `google-auth==2.47.0` (`EXIT=0`) | **PASS** |
| Smoke test Docker | Conteneur `p7_3_backend_smoke` | `/health` → `200`, `/ready` → `200`, `/api/signalements` → `200` | **PASS** |
| Build APK release | `flutter build apk --release --flavor secureHttps --dart-define=API_BASE_URL=https://signalement-urbain-api.onrender.com` | `app-securehttps-release.apk` (`54.3 MB`, SHA-256 : `8E1E2DB571510306BEE9C193E16E83605576372E072A5665353F4681EDAFEC59`), `EXIT=0` | **PASS** |
| Hygiène Git | `git diff --check` | `DIFF_EXIT=0` | **PASS** |
| Redmi 13C physique | Protocole 28 points (`P7_3_REDMI13C_TEST_PLAN.md`) | En attente de migration Prod + déploiement Render | **NOT TESTED** |
