# P4.8 — Registre des Risques & Anomalies Détectées

**Date :** 19 décembre 2026  
**Synthèse :** **0 P0**, **0 P1**, **3 P2**, **4 P3** (aucune correction appliquée durant cet audit).

---

| ID | Gravité | Fichier & Ligne | Description & Preuve | Impact | Correction recommandée |
|---|---|---|---|---|---|
| **P4-R1** | **P2** | `backend_api/main_server.py` L56-80 | Si `CORS_ALLOWED_ORIGINS` ou `ALLOWED_HOSTS` sont vides en prod, CORS autorise `*` et tout en-tête `Host`. | Durcissement HTTP insuffisant si config Render incomplète | Rendre `ALLOWED_HOSTS` obligatoire en prod et lister `CORS_ALLOWED_ORIGINS` explicitement. |
| **P4-R2** | **P2** | `backend_api/main_server.py` L1762-1776 | Dans `admin_export_signalements_csv()`, un échec d'écriture `audit_logs` est avalé par `except Exception: conn.rollback()` tout en renvoyant le CSV `200`. | Export possible sans trace d'audit en cas d'erreur BDD | Retourner `500` et refuser l'export si la journalisation `CSV_EXPORT` échoue. |
| **P4-R3** | **P2** | `mobile_app_flutter/lib/screens/admin/moderation_dashboard_screen.dart` L61-66 | Le centre de modération ne charge que la page 1 (`per_page=20`) sans pagination UI. | Dossiers au-delà du 20e inaccessibles sans filtrer | Ajouter un bouton *Charger plus* / scroll infini dans `ModerationDashboardScreen`. |
| **P4-R4** | **P3** | `backend_api/main_server.py` L1030-1032 | `resolution_photo_url` accepte `http://` (clair) en plus de `https://` et `/api/media/`. | Lien image non chiffré possible | Restreindre à `https://` et `/api/media/` en production. |
| **P4-R5** | **P3** | `backend_api/main_server.py` L628-655 | `/api/media/<filename>` streame les images sans `@require_auth` (UUID aléatoire 32 hex ; `?signed=1` requiert JWT). | Accès par connaissance de l'UUID sans session | Acceptable pour photos publiques ; ajouter `@require_auth` si pièces privées. |
| **P4-R6** | **P3** | `backend_api/main_server.py` L1753 | Export CSV tronqué silencieusement à `LIMIT 2000`. | Export incomplet au-delà de 2000 dossiers | Ajouter un en-tête `X-Export-Truncated` ou pagination CSV. |
| **P4-R7** | **P3** | `mobile_app_flutter/lib/screens/admin/` | Aucun écran Flutter dédié pour `GET /api/admin/audit-logs` (API prête uniquement). | Consultation des logs d'audit limitée à l'API | Ajouter `AdminAuditLogsScreen` si besoin produit. |
