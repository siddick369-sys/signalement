# P4.6 — Audit Performance & Fiabilité (Render Free / Supabase Free)

**Date :** 19 décembre 2026  

---

## 1. Requêtes SQL & Index
- **Absence de N+1 :** `GET /api/signalements` charge uniquement les réactions utilisateur en une requête `IN (...)` batchée ; l'historique P1 et les notifications P3.2 ne sont chargés qu'à l'ouverture de l'écran concerné.
- **Pagination :** bornée côté serveur (`per_page` max `100` sur signalements/history/admin/audit, max `50` sur `/api/notifications`, `LIMIT 2000` sur export CSV).
- **Index vérifiés :** `idx_signalements_type`, `idx_signalements_date_desc`, `idx_signalements_user_id`, `idx_signalements_statut`, `idx_reactions_signalement_id`, `idx_status_history_sig_date`, `idx_status_history_created_desc`, `idx_audit_logs_created_desc`, `idx_audit_logs_resource`.

## 2. Fiabilité réseau, Render Free & Offline
- **Démarrage à froid Render Free :** aucun polling permanent ni keep-alive artificiel ; `ConnectivityService` + `ConnectivityInfoDialog` gèrent le réveil (`serverWakingUp` + retry 20s).
- **Timeouts & Connexions DB :** `psycopg2.connect(..., connect_timeout=10)` ; `SecureHttp` timeouts 5–20s.
- **Mesures restant à faire :** aucun benchmark de charge ou test de latence bout-en-bout sur Render Free / Supabase Pooler n'a été exécuté (hors périmètre non destructif).
