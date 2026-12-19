# P4.9 — Certification CTO Finale

**Date :** 19 décembre 2026  

---

## A. Verdict Final & Décision de Déploiement

- **Verdict CTO :** **`CERTIFIED_WITH_LIMITATIONS`**
- **Décision de déploiement :** **`CONDITIONAL GO`**

Le produit est techniquement solide, cohérent et exempt d'anomalie critique (`P0`) ou majeure (`P1`). Le déploiement en production est **conditionné** au respect strict de la checklist ci-dessous (et à la résolution ou acceptation des 3 risques `P2`).

---

## B. Matrice de Certification

| Domaine | Verdict | Preuves | Limitations |
|---|---|---|---|
| Backend | **VALIDÉ** | `test_p1` (9/9) + `test_p2` (5/5) + `test_p3` (3/3) = **17/17 PASS** | Exécutés sur SQLite isolé |
| Authentification | **VALIDÉ** | PBKDF2, JWT 3600s, `revoked_tokens`, `role` lu en base | Non testé sur Render live |
| Autorisations | **VALIDÉ** | `401`/`403`/`409` vérifiés pour visiteur/citoyen/mod/admin | - |
| PostgreSQL | **VALIDÉ AVEC LIMITATIONS** | PG 17.12 staging (6 tables, 45 colonnes) + PG 16 local (5/5) | Tests Python non rejoués directement sur staging distant |
| Supabase RLS | **VALIDÉ** | `rowsecurity = true` sur 6 tables, `pg_policies = []` (default-deny) | Backend utilise `DATABASE_URL` (privilégié) |
| Storage | **VALIDÉ AVEC LIMITATIONS** | Bucket privé `signalements-photos` (`public=false`, 10 Mo, MIME) | Upload HTTP live non testé sur staging |
| Cycle de vie | **VALIDÉ** | Machine à états, concurrence atomique, motif rejet | - |
| Administration | **VALIDÉ AVEC LIMITATIONS** | Stats réelles, filtres, rôles, dernier admin, `audit_logs` | UI page 1 uniquement (`P4-R3`), pas d'UI `audit-logs` |
| Notifications | **VALIDÉ** | Isolation `user_id`, zéro polling, `NotificationsScreen` | - |
| Export CSV | **VALIDÉ AVEC LIMITATIONS** | Admin only, anti-injection, BOM UTF-8, `CSV_EXPORT` | `audit_logs` catch silencieux (`P4-R2`), limite 2000 |
| Flutter | **VALIDÉ AVEC LIMITATIONS** | `dart analyze` (0 err/warn) + `flutter test` (**40/40 PASS**) | Pas de test appareil Android physique |
| Offline | **VALIDÉ AVEC LIMITATIONS** | B2 v3, B8 idempotence, `En attente d'envoi` distinct | Testé en fallback mémoire (`sqflite` physique non testé) |
| Docker | **VALIDÉ** | Non-root `appuser`, `python:3.11-slim`, `HEALTHCHECK`, 0 secret | Build Docker non relancé en P4 |
| Render readiness | **VALIDÉ AVEC LIMITATIONS** | Gunicorn `--preload`, `PORT` dynamique, `SEED_DEMO_DATA=0` | `ALLOWED_HOSTS`/`CORS_ALLOWED_ORIGINS` à renseigner (`P4-R1`) |
| Performance | **VALIDÉ AVEC LIMITATIONS** | Zéro N+1, pagination bornée, 9 index vérifiés | Pas de benchmark de charge live |
| Non-régression | **VALIDÉ** | Backend 17/17 + Flutter 40/40 + `git diff --check` 0 | - |

---

## C. Plan de correction priorisé (non exécuté durant l'audit)

1. **Sécurité (`P4-R1`, `P4-R2`) :** renseigner `ALLOWED_HOSTS` et `CORS_ALLOWED_ORIGINS` sur Render ; faire échouer l'export CSV (`500`) si l'écriture `audit_logs` échoue.
2. **UX / Fiabilité (`P4-R3`) :** ajouter la pagination dans `ModerationDashboardScreen`.
3. **Améliorations (`P4-R4`..`P4-R7`) :** restreindre `resolution_photo_url` à `https://` et `/api/media/`, signaler une troncature >2000 lignes en CSV, ajouter `AdminAuditLogsScreen` si souhaité.
4. **Validation finale avant ouverture publique :** appliquer `003`, `004`, `005` sur `signalement-urbain-prod`, déployer Render, vérifier `/health` + upload photo réel, compiler l'APK et valider sur Redmi 13C.
