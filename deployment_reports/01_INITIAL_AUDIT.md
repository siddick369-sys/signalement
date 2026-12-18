# 01 — AUDIT INITIAL DE MISE EN PRODUCTION (ÉTAPE A)

**Date :** 18 décembre 2026  
**Racine du projet :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`

---

## 1. État Git, MCP et Environnement

- **Git :** Dépôt **non initialisé** (`fatal: not a git repository`). Aucun historique de commits ni branche active — l'initialisation d'un dépôt GitHub/GitLab propre (sans secrets, ni bases SQLite locales, ni APK) sera nécessaire pour le déploiement Render via Git (ou push d'image Docker).
- **MCP Supabase :** **Actif et authentifié.**
  - Organisation détectée : `siddick369@gmail.com's Org` (`id: lroefcklkllpuyvmrbfb`).
  - Projets existants : **aucun** (`projects: []`).
- **MCP Render :** Non présent (déploiement manuel par le développeur conformément aux règles).
- **Versions vérifiées :** Python `3.11.8`, Flask `3.1.3`, Flask-CORS `6.0.5`, PyJWT `2.13.0`, Werkzeug `3.1.9`, Flutter `3.44.6`, Dart `3.12.2`, Docker CLI `28.4.0`.

---

## 2. Empreintes SHA-256 & APK existants

- Fichiers critiques audités et hachés (voir aussi `AUDIT_OFFLINE_AUTONOME/01_ETAT_INITIAL.md`) :
  - `backend_api\main_server.py` : `ADE3779B6870ED9E6C23A6A980B37A4D375F088305CC7DD093AAEDC91948336D`
  - `backend_api\config.py` : `BBBA90828502FC1BE497F7F5987204C1E29BCDCAEFE213C7FCDF71E1F879B887`
  - `mobile_app_flutter\lib\config\api_config.dart` : `F2D7EB1C40F87E8E4C4E49B93647C5E4533EEE97BD67F68B264016440B60D7AF`
  - `mobile_app_flutter\lib\main.dart` : `B0443A13F86A32FE02616D41A14B4015929C8FB38FBEB3FB0BDC8EF17F34A6B2`
- **APK existants conservés (non écrasés) :**
  - `release_candidate_2026_12_18/EXAM_SUBMISSION/Signalement_Urbain_Final.apk` (`localHttp`, `181 391 899` octets, SHA-256 `E625D8B3F30A3AAD956570806478C05FEDEF6E10B8327E3D3EE3B1F2FAD96772`)
  - `mobile_app_flutter/build/app/outputs/flutter-apk/app-securehttps-debug.apk` (`157 638 627` octets, SHA-256 `E0FBB551FD63FB866020F4525A32431F4F341FFBEDE5AC3CB85C512382A10AD3`)
  - `app-debug.apk` & `app-debug.backup-2026-11-08.apk`

---

## 3. Cartographie Backend, Base de données & Problèmes bloquants pour la production

### Backend Flask (`backend_api/main_server.py`)
- **Point d'entrée :** `app = Flask(__name__)`, actuellement lancé par `app.run(debug=True)` sans `requirements.txt`, sans `Dockerfile`, sans `.dockerignore` et sans configuration Gunicorn.
- **Routes principales :** `/`, `/auth/login`, `/auth/register`, `/auth/verify`, `/auth/logout`, `/auth/me`, `/api/signalements` (`GET`, `POST`), `/api/signalements/<sid>` (`GET`, `DELETE`), `/api/signalements/<sid>/reactions` (`POST`), `/api/upload` (`POST`), `/uploads/<filename>` (`GET`), `/api/protected-test` (`GET`).
- **Health checks manquants :** Aucune route dédiée `/health` ou `/ready` (indispensable pour Render).

### Incompatibilités identifiées pour Render + Supabase
1. **Persistance SQLite éphémère :** `backend_api/signalements.db` est un fichier local. Sur Render (système de fichiers éphémère à chaque redémarrage/déploiement), toutes les données seraient perdues. De plus, `main_server.py` et 5 blueprints RSI 2 (`04_Ayouba`, `10_Sakinatou`, `11_Ita`, `12_Tres_Simple`) utilisent SQLite directement (`?`, `INSERT OR IGNORE`, `MAX(0, ...)`, `sqlite3.Row`, `11_Ita` ligne 61 appelle même `sqlite3.connect(DB_PATH)` sans import).
2. **Stockage médias éphémère :** `UPLOAD_DIR` (`backend_api/uploads/`) stocke les photos sur le disque local du serveur — perdues au moindre redémarrage du conteneur Render.
3. **Hachage des mots de passe :** `hash_password()` utilise SHA-256 simple sans sel ni dérivation lente (à renforcer tout en conservant la compatibilité ascendante avec les comptes existants `demo` / `admin` si migrés).
4. **Configuration Flutter :** `ApiConfig.baseUrl` force `:5000` et utilise `serverIp` (`192.168.1.235`) sur Android. Il faut supporter une URL HTTPS publique complète sans port (`https://<service>.onrender.com`) via `--dart-define=API_BASE_URL=...` tout en préservant les modes de dev locaux.
5. **UX Connectivité au lancement :** L'app ne distingue pas encore l'absence d'Internet, un Wi-Fi captif, le réveil (*cold start*) de Render ou une erreur serveur via la fenêtre d'information requise.
