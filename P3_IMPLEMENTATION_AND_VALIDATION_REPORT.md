# P3 — Rapport d'Implémentation, Sécurité & Validation

**Date :** 19 décembre 2026  
**Verdict P3 :** **`P3_CERTIFIED_WITH_LIMITATIONS`**

---

## 1. Lots livrés (P3.1 à P3.4)

| Lot | Backend (`backend_api/`) | Flutter (`mobile_app_flutter/`) | Sécurité & Free Tier |
|---|---|---|---|
| **P3.1 — Filtres & Tri** | `GET /api/signalements` : paramètres `status`, `type`, `urgence`, `mine=1` (`401` si non connecté), `sort` par liste blanche `SORT_SQL_MAP` (`recent`, `oldest`, `urgence`, `reactions`). | `SignalementsProvider.applyFilters()` + contrôles tri (`Plus récents`, `Urgence`, `Plus soutenus`, `Plus anciens`) et `Mes dossiers` dans `b3_b6_paginated_list.dart`. | Zéro injection SQL (allowlist stricte), réutilise les index existants. |
| **P3.2 — Notifications in-app** | `GET /api/notifications` (`@require_auth`) : jointure `signalement_status_history` + `signalements` filtrée sur `s.user_id`, index `idx_status_history_created_desc`. | `NotificationsScreen` (`lib/screens/notifications_screen.dart`) + icône cloche dans `AppBar` (`main.dart`) si authentifié. | Chargement à la demande + pull-to-refresh uniquement (**zéro polling**, zéro table redondante). |
| **P3.3 — Preuve photo avant/après** | Colonne `resolution_photo_url` (`005_p3_evolution.sql`), validation d'URL (`https://`, `http://`, `/api/media/...`) dans `PATCH /api/signalements/<id>/status`. | `Signalement.resolutionPhotoUrl`, carte **Preuve de résolution** dans `SignalementDetailScreen`, champ optionnel dans `ModerationDetailScreen` lors du passage à `RESOLVED`. | Rejette les schémas dangereux (`javascript:`, etc. -> `400`). |
| **P3.4 — Export CSV modération** | `GET /api/admin/signalements/export` (`admin` uniquement, `403` pour citoyen/modérateur), BOM UTF-8, protection contre l'injection de formules CSV (`=`, `+`, `-`, `@`), trace `CSV_EXPORT` dans `audit_logs`. | `AdminService.exportCsv()` + bouton `Exporter CSV` (`admin` uniquement) dans `ModerationDashboardScreen` avec copie presse-papiers. | Contrôle `role == 'admin'` côté serveur + journalisation atomique. |

## 2. Preuves de validation P3

- **Migration `005_p3_evolution.sql` sur staging PG 17.12 (`msulkyzljmoieoyrxvyq`) :** `{"success": true}`, `idx_status_history_created_desc` vérifié.
- **Backend (`test_p3_features.py` + `test_p2_admin.py` + `test_p1_lifecycle.py`) :** **17/17 PASS** (`3/3` P3 + `5/5` P2 + `9/9` P1).
- **`dart analyze` (10 fichiers P3) :** **`No issues found!`**.
- **`flutter test --no-pub` :** **`40/40 PASS`** (`00:14 +40: All tests passed!`).
- **`git diff --check` :** exit `0`.
