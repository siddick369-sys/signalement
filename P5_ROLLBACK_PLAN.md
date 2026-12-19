# P5 — Plan de Rollback en Cas d'Incident

1. **Rollback applicatif Render (rapide, sans perte de données) :**
   - Dans Render Dashboard → **Events / Deploys** → **Rollback** vers le déploiement Docker précédent (`42cad83`).
   - Les migrations `003`, `004`, `005` étant **strictement additives** (colonnes nullable ou à valeur par défaut, nouvelles tables), l'ancien backend continue de fonctionner sans erreur.
2. **Rollback base de données (uniquement si nécessaire) :**
   - Ne jamais exécuter `DROP TABLE` sur `users` ou `signalements`.
   - En cas d'urgence uniquement sur les nouvelles tables P1–P3 : `DROP TABLE IF EXISTS public.audit_logs;` / `DROP TABLE IF EXISTS public.signalement_status_history;` puis suppression des colonnes ajoutées, après sauvegarde préalable.
