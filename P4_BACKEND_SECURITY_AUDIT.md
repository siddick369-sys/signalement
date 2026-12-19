# P4.2 — Audit Sécurité Backend & API

**Date :** 19 décembre 2026  

---

## 1. Authentification & JWT
- **Inscription (`/auth/register`), Connexion (`/auth/login`), Déconnexion (`/auth/logout`), Profil (`/auth/me`) :**
  - Hachage PBKDF2-HMAC-SHA256 salé (`werkzeug.security`), `JWT_TTL_SECONDS = 3600`, révocation persistante via `revoked_tokens`.
  - Le rôle est lu **exclusivement en base de données** (`_get_user_role` / `SELECT role FROM users WHERE id=?`), jamais depuis le payload JWT ou le corps JSON client.
  - Aucun compte administrateur par défaut.

## 2. Cycle de vie (P1) & Administration (P2)
- Machine à états (`lifecycle.py`) + garde optimiste atomique (`WHERE id=? AND statut IN (...)`) + insertion transactionnelle dans `signalement_status_history` et `audit_logs`.
- Transitions interdites → `409`, rejet sans motif (`<5` car.) → `400`, citoyen sur route modération/admin → `403`, non authentifié → `401`.
- Auto-modification de rôle bloquée (`409`), rétrogradation du dernier admin actif bloquée (`409`), `password_hash` jamais exposé dans `/api/admin/users`, `audit_logs` en lecture seule (`405` sur écriture).

## 3. P3.1 à P3.4 — Contrôles & faiblesses relevées
- **P3.1 (Filtres & tri) :** `SORT_SQL_MAP` (liste blanche) + requêtes paramétrées empêchent toute injection SQL. `mine=1` sans JWT retourne `401`.
- **P3.2 (Notifications) :** `GET /api/notifications` filtre strictement sur `s.user_id = request.user_id` et `previous_status IS NOT NULL` (zéro fuite inter-utilisateurs).
- **P3.3 (Photos de résolution & `/api/media/<filename>`) :**
  - `PATCH /status` n'effectue aucun appel HTTP sortant sur `resolution_photo_url` (**aucun risque SSRF**).
  - **Constat honnête (P3-S1, gravité P3) :** `resolution_photo_url` accepte `http://` en plus de `https://` et `/api/media/`, et ne vérifie pas l'existence du média.
  - **Constat honnête (P3-S2, gravité P3) :** `/api/media/<filename>` streame les octets sans `@require_auth` (noms UUID aléatoires 32 hex ; `?signed=1` requiert JWT). Acceptable pour des photos publiques de signalements citoyens, à durcir si des pièces confidentielles étaient ajoutées plus tard.
- **P3.4 (Export CSV) :**
  - Strictement réservé à `role == 'admin'` (`403` pour citoyen et modérateur).
  - `_csv_safe` neutralise l'injection de formules (`=`, `+`, `-`, `@`, `\t`, `\r`) + BOM UTF-8.
  - **Constat honnête (P2-A1, gravité P2) :** dans `admin_export_signalements_csv()`, l'exception éventuelle lors de l'insertion `CSV_EXPORT` dans `audit_logs` est interceptée par `except Exception: conn.rollback()` et l'export CSV est quand même renvoyé sans erreur.
  - **Constat honnête (P3-A2, gravité P3) :** troncature silencieuse à `LIMIT 2000` lignes.
- **CORS / Hosts (`main_server.py` L56-80, gravité P2) :** si `CORS_ALLOWED_ORIGINS` ou `ALLOWED_HOSTS` sont vides en production, le serveur autorise `origins: "*"` et tout en-tête `Host`. À renseigner obligatoirement sur Render.
