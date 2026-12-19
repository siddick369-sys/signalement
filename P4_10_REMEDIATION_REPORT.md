# P4.10 — Rapport de Remédiation Ciblée

**Date :** 19 décembre 2026  

---

| ID | Gravité | État avant | Correction appliquée | Fichiers modifiés | Tests ajoutés & résultat | Limitations restantes |
|---|---|---|---|---|---|---|
| **P4-R1** | **P2** | `CORS` fallback `*` et `ALLOWED_HOSTS` optionnel en prod. | `configure_security()` exige `ALLOWED_HOSTS` en production (`RuntimeError` si vide) et n'émet jamais `Access-Control-Allow-Origin: *` en production. | `backend_api/main_server.py` | `test_01`, `test_02`, `test_03` (`test_p4_10_remediations.py`) — **PASS** | Valeurs réelles à renseigner dans Render (`ALLOWED_HOSTS`, `CORS_ALLOWED_ORIGINS` si Web). |
| **P4-R2** | **P2** | Échec d'écriture `audit_logs` avalé dans `admin_export_signalements_csv()`. | `except Exception: conn.rollback(); conn.close(); return 500`. Aucun CSV retourné si la traçabilité échoue. | `backend_api/main_server.py` | `test_04` (`test_p4_10_remediations.py`) — **PASS** | L'audit est committé avant l'envoi du flux HTTP (un crash réseau client après commit reste hors portée serveur). |
| **P4-R3** | **P2** | `ModerationDashboardScreen` chargeait uniquement page 1 (20 dossiers). | Pagination progressive (`Charger plus`), déduplication par `id`, garde anti-concurrence (`_loadingMore`), réinitialisation sur filtre/tri, gestion d'erreur page 2. | `mobile_app_flutter/lib/screens/admin/moderation_dashboard_screen.dart` | `p4_10_moderation_pagination_test.dart` (2 tests) — **PASS** | Non testé sur appareil Android physique. |
| **P4-R4** | **P3** | `resolution_photo_url` acceptait `http://` en prod. | `_is_valid_resolution_photo_url()` impose `https://` ou `/api/media/...` en production (`http://` toléré uniquement en dev) et bloque `..` / schémas dangereux. | `backend_api/main_server.py` | `test_05` (`test_p4_10_remediations.py`) — **PASS** | Anciennes lignes éventuelles préservées en lecture. |
| **P4-R5** | **P3** | Audit `/api/media/<filename>`. | **Maintenu volontairement public en lecture** par UUID aléatoire 32 hex (nécessaire pour les visiteurs B6), path traversal bloqué (`os.path.basename`), extension/MIME vérifiés, `?signed=1` authentifié. | *(audit documentaire)* | Inspecté | Séparation bucket public/privé recommandée seulement si des pièces confidentielles sont ajoutées plus tard. |
| **P4-R6** | **P3** | Troncature silencieuse à `LIMIT 2000` dans l'export CSV. | Requête `LIMIT 2001` -> en-têtes HTTP `X-Export-Truncated` + `X-Export-Limit: 2000` + message d'avertissement dans `ModerationDashboardScreen`. | `backend_api/main_server.py`, `admin_service.dart`, `moderation_dashboard_screen.dart` | `test_04` (`test_p4_10_remediations.py`) — **PASS** | - |
| **P4-R7** | **P3** | Absence d'UI Flutter pour `audit_logs`. | Décision produit : aucun écran supplémentaire ajouté en P4.10 (API `GET /api/admin/audit-logs` disponible, zéro surcomplexification). | *(décision documentée)* | - | Écran dédié optionnel en P5 si demandé. |
