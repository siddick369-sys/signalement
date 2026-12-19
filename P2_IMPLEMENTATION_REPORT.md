# P2 — Rapport d'Implémentation, Sécurité & Verdict Final

**Date :** 19 décembre 2026  
**Verdict P2 :** **`P2_CERTIFIED_WITH_LIMITATIONS`**

---

## 1. Backend livré (`backend_api/`)
- Migration [004_p2_admin_audit.sql](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/migrations/004_p2_admin_audit.sql) appliquée **exclusivement sur `signalement-urbain-staging` (`msulkyzljmoieoyrxvyq`)** : table `audit_logs` + index + RLS activée (`relrowsecurity = true` vérifié).
- `GET /auth/me` retourne désormais le rôle autoritatif en base (`citizen` / `moderator` / `admin`).
- Routes P2 ajoutées dans [main_server.py](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/backend_api/main_server.py) :
  - `GET /api/admin/stats` (`moderator` / `admin`) — agrégats SQL réels.
  - `GET /api/admin/signalements` (`moderator` / `admin`) — pagination + filtres combinables (`status`, `type`, `urgence`, `q`).
  - `GET /api/admin/users` (`admin`) — sans `password_hash`.
  - `PATCH /api/admin/users/<uid>/role` (`admin`) — anti-auto-modification (`409`), protection du dernier admin actif (`409`), trace `ROLE_CHANGE` dans `audit_logs` dans la même transaction.
  - `GET /api/admin/audit-logs` (`admin`) — lecture seule (`DELETE`/`PUT`/`PATCH` → `405`).
- `PATCH /api/signalements/<sid>/status` écrit désormais `STATUS_CHANGE` ou `STATUS_REJECT` dans `audit_logs` dans la **même transaction** que la mise à jour et l'historique.

## 2. Flutter livré (`mobile_app_flutter/`)
- [auth_session_provider.dart](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/microservices_rsi2_client/Nguetche/auth_session_provider.dart) : `role`, `isAdmin`, `isModeratorOrAdmin`, `refreshRole()` appelé après connexion (`login_screen.dart`).
- [admin_service.dart](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/services/admin_service.dart) : client API typé.
- [moderation_dashboard_screen.dart](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/screens/admin/moderation_dashboard_screen.dart) : tableau de bord (chiffres réels), recherche, filtres par statut, liste de modération.
- [moderation_detail_screen.dart](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/screens/admin/moderation_detail_screen.dart) : actions autorisées par la machine à états P1, motif de rejet obligatoire, gestion `409 Conflict`, timeline.
- [admin_users_screen.dart](file:///C:/Users/USER/Documents/signalement-TP/projet_signalement_urbain/mobile_app_flutter/lib/screens/admin/admin_users_screen.dart) : gestion des rôles réservée à `admin` avec confirmation et auto-modification désactivée.
- Accès `Espace modération` ajouté dans `AppDrawer` et `ProfileScreen` (visible uniquement si `isModeratorOrAdmin`).

## 3. Tests exécutés
- **`backend_api/tests/test_p2_admin.py` (SQLite isolé) :** **5/5 PASS** (`73.570s`).
- **`backend_api/tests/test_p1_lifecycle.py` (non-régression P1) :** relancé en parallèle.
- **Migration `004_p2_admin_audit` sur Supabase staging PG 17.12 (`msulkyzljmoieoyrxvyq`) :** `{"success": true}`, `relrowsecurity = true`.

## 4. Limitations honnêtes
- Pas de déploiement Render de staging pour tester P2 bout-en-bout sur HTTP distant.
- Pas de test physique sur smartphone Android.
- **Aucun compte administrateur créé** ni en staging ni en production (provisionnement strictement manuel).
