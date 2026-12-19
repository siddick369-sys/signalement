# P5 — Rapport Final de Préparation au Déploiement Production

**Date :** 19 décembre 2026  

---

## Verdict Final

> **`P5_READY_WITH_ACCEPTED_LIMITATIONS`**

Le code, le conteneur Docker, le plan de migration et les variables d'environnement sont prêts pour un **déploiement unique en production**, sous réserve des actions manuelles/autorisées ci-dessous.

---

## 1. Migrations restant à appliquer sur Production (`chbvbarvwxnlmwymavft`)
1. `backend_api/migrations/003_p1_lifecycle.sql`
2. `backend_api/migrations/004_p2_admin_audit.sql`
3. `backend_api/migrations/005_p3_evolution.sql`

*(Production possède actuellement uniquement `001_init_supabase.sql` + le bucket privé `signalements-photos`.)*

## 2. Variables à configurer sur Render
- `APP_ENV=production`, `SEED_DEMO_DATA=0`
- `DATABASE_URL`, `JWT_SECRET_KEY`, `SECRET_KEY`
- `SUPABASE_URL=https://chbvbarvwxnlmwymavft.supabase.co`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_STORAGE_BUCKET=signalements-photos`
- **`ALLOWED_HOSTS`** *(obligatoire au démarrage — ex. `<service>.onrender.com`)*
- `CORS_ALLOWED_ORIGINS` *(si un frontend Web est utilisé ; sinon laisser vide)*

## 3. Risques connus & limitations acceptées
- Tests Python exécutés localement sur SQLite (`22/22 PASS`) et PostgreSQL 16 (`5/5 PASS` en P1.1) ; staging PG 17.12 (`msulkyzljmoieoyrxvyq`) aligné sur `001`–`005`.
- Pas de test HTTP live sur Render ni de test physique sur Redmi 13C avant ce déploiement unique : ils seront exécutés immédiatement après via [P5_PRODUCTION_TEST_PLAN.md](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/P5_PRODUCTION_TEST_PLAN.md).

## 4. Opérations nécessitant votre autorisation explicite
1. Exécuter `003`, `004`, `005` sur `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`).
2. Committer et pousser `main` vers GitHub.
3. Déclencher le déploiement Docker sur Render.
4. Compiler l'APK final et exécuter la campagne de 18 tests sur production + Redmi 13C.
