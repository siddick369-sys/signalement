# P3 — Audit Produit & Roadmap Proposée (Validation Requise)

**Date :** 19 décembre 2026  
**Statut :** **EN ATTENTE DE VALIDATION UTILISATEUR** (aucune implémentation P3 lancée sans votre accord explicite, conformément à la Phase D1).

---

## 1. Constat sur l'état actuel du produit

Après **P0 (UI/UX)**, **P1 (Cycle de vie)** et **P2 (Administration & Modération)**, Signalement Urbain couvre :
- Création/consultation citoyenne (B1–B8, A2, A4, A5), mode visiteur, JWT sécurisé.
- Cycle de vie traçable (`RECEIVED → UNDER_REVIEW → IN_PROGRESS → RESOLVED` / `REJECTED`).
- Espace modération/admin avec statistiques réelles, filtres, gestion de rôles et `audit_logs`.
- Staging Supabase dédié **PostgreSQL 17.12** (`msulkyzljmoieoyrxvyq`).

## 2. Aucun backlog P3 formel trouvé dans le dépôt

Conformément à la règle D1 (*« Si aucune définition P3 fiable n'existe : ne pas inventer silencieusement le périmètre. Proposer une roadmap priorisée et attendre une validation explicite »*), voici 4 pistes compatibles **Render Free / Supabase Free** :

| Priorité | Lot P3 proposé | Valeur utilisateur | Coût / Impact Free Tier |
|---|---|---|---|
| **P3.1** | **Filtres avancés & tri côté serveur (carte + liste)** (statut, urgence, catégorie, mes signalements) | Les citoyens trouvent vite les dossiers actifs ou les leurs | Nul (index SQL déjà présents) |
| **P3.2** | **Notifications in-app (cloche + historique des changements de mes dossiers)** (sans push payant ni polling permanent) | Alerter le citoyen quand son signalement change de statut | Faible (1 requête à la demande) |
| **P3.3** | **Preuve de résolution photo (avant/après)** lors du passage à `RESOLVED` | Crédibilité CivicTech & transparence | Faible (réutilise le bucket privé existant) |
| **P3.4** | **Export CSV modération (admin)** des dossiers filtrés | Reporting communal exploitable | Nul (généré à la demande) |

## 3. Décision demandée

Indiquez quels lots (ex. **P3.1 + P3.2**) vous souhaitez que j'implémente pour lancer la phase P3.
