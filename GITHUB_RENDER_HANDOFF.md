# GITHUB & RENDER HANDOFF — SIGNALEMENT URBAIN

**Date :** 18 décembre 2026  
**Dépôt GitHub :** `https://github.com/siddick369-sys/signalement.git`  
**Projet Supabase :** `signalement-urbain-prod` (`ref: chbvbarvwxnlmwymavft`, région `eu-west-3`)

---

## 1. État du dépôt GitHub avant intervention
- Le dossier local n'était pas initialisé en dépôt Git.
- Un premier essai sur `signalment-tt.git` a renvoyé `fatal: the receiving end does not support this repository's hash algorithm`.
- Bascule effectuée sur le dépôt autorisé `https://github.com/siddick369-sys/signalement.git`, initialement vide (`git fetch origin` / `git ls-remote origin` : 0 référence distante).

## 2. Branche utilisée
- **`main`** (référentiel SHA-1 compatible GitHub).

## 3. Commit publié et SHA
- **Message :** `feat: prepare production backend (Docker, Supabase PostgreSQL/Storage) and Flutter online config`
- **SHA complet :** `42cad83da143ce64e4f8d4ff871ef4bac35eca78`

## 4. Confirmation vérifiable du push
- `git push -u origin main` : `* [new branch] main -> main` (`exit code 0`).
- `git ls-remote origin main` : `42cad83da143ce64e4f8d4ff871ef4bac35eca78	refs/heads/main`.

## 5. Résultat du contrôle des secrets
- **Contrôle avant commit (`SECRET_FILE_CHECK: CLEAN`) :** aucun fichier `.env*`, `RENDER_ENV_VARIABLES.txt`, `*.db`, `*.apk`, `*.key`, `*.pem` ni `backend_api/uploads/` n'a été indexé ou poussé.
- Aucune clé `service_role` ni aucun mot de passe PostgreSQL n'est présent dans Git ou dans Flutter.

## 6. Fichiers ajoutés et fichiers volontairement exclus
- **Ajoutés/suivis :** code backend Flask (`main_server.py`, `config.py`, `db.py`, `storage_service.py`, `Dockerfile`, `.dockerignore`, `requirements.txt`, `migrations/`, `microservices_rsi2/`), code Flutter (`lib/`, `test/`, `android/`, `web/`, `pubspec.yaml`), guides et rapports d'audit.
- **Exclus via `.gitignore` :** `.env`, `.env.*`, `RENDER_ENV_VARIABLES.txt`, `*.db`, `*.sqlite*`, `backend_api/uploads/`, `__pycache__/`, `.venv/`, `venv/`, `mobile_app_flutter/build/`, `mobile_app_flutter/.dart_tool/`, `*.apk`, `*.aab`, `*.key`, `*.pem`, `.signalement_tls/`, `mobile_app_flutter/assets/certs/`, `mobile_app_flutter/android/app/src/main/res/raw/`, `*.zip`.

## 7. Résultat de la vérification Docker
- Image `signalement-backend:test` construite sans erreur (`exit code 0`), utilisateur non-root `appuser`, aucune base `.db` copiée, Gunicorn `--preload` (`--workers 2 --threads 4`), `HEALTHCHECK` `/health` (`200`) et `/ready` (`200`), **9/9 tests E2E HTTP réussis** sur le conteneur local.

## 8. Résultat des tests pertinents
- `flutter analyze` : **0 erreur, 0 warning** (`22 info` préexistants).
- `flutter test` : **25 / 25 PASS**.
- Backend HTTP local : **8 / 8 PASS** | Backend HTTPS : **10 / 10 PASS** | Compatibilité PostgreSQL/Prod : **7 / 7 PASS**.
- Supabase (`chbvbarvwxnlmwymavft`) : migration SQL appliquée (`users`, `signalements`, `signalement_reactions`, `revoked_tokens` + index + RLS `true`), test SQL transactionnel `PASS`, bucket privé `signalements-photos` (`public = false`, accès anonyme bloqué `HTTP 400`).

## 9. Chemin exact du fichier `RENDER_ENV_VARIABLES.txt`
- `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain\RENDER_ENV_VARIABLES.txt` *(et `.env.render.local`, tous deux locaux et ignorés par Git)*.

## 10. Variables déjà prêtes à copier (dans `RENDER_ENV_VARIABLES.txt`)
- `APP_ENV=production`
- `SEED_DEMO_DATA=0`
- `JWT_SECRET_KEY=<clé aléatoire 64 hex générée localement>`
- `SECRET_KEY=<clé aléatoire distincte 64 hex générée localement>`
- `SUPABASE_URL=https://chbvbarvwxnlmwymavft.supabase.co`
- `SUPABASE_STORAGE_BUCKET=signalements-photos`

## 11. Variables encore en attente de Supabase ou Render
- `DATABASE_URL` *(à récupérer dans Supabase Dashboard -> Project Settings -> Database -> Connection string, avec le mot de passe choisi lors de la création / reset DB)*
- `SUPABASE_SERVICE_ROLE_KEY` *(à récupérer dans Supabase Dashboard -> Project Settings -> API -> `service_role`)*
- `ALLOWED_HOSTS` *(à renseigner avec le domaine attribué par Render, ex. `signalement-urbain-api.onrender.com`)*
- `CORS_ALLOWED_ORIGINS` *(optionnel — laisser vide si seul l'APK Android est utilisé)*

## 12. Étapes manuelles restantes pour le propriétaire
1. Ouvrir **Supabase Dashboard** (`signalement-urbain-prod`) pour copier `DATABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` dans `RENDER_ENV_VARIABLES.txt` (sans les partager en public).
2. Ouvrir **Render** (`https://dashboard.render.com`) -> **New + -> Web Service** -> connecter `https://github.com/siddick369-sys/signalement.git` (branche `main`, **Root Directory :** `backend_api`, **Runtime :** `Docker`, **Health Check Path :** `/health`, région **Frankfurt**).
3. Coller les variables d'environnement dans Render et lancer **Deploy Web Service**.
4. Vérifier `https://<ton-service>.onrender.com/health` et `/ready`, puis **communiquer l'URL publique Render** pour lancer les tests publics (Phase 10) et compiler `Signalement_Urbain_Final_Online.apk` (Phase 11).

---

## Verdicts
- **`GITHUB_PUSH_VERIFIED`**
- **`RENDER_PREPARATION_VERIFIED`**
