# P1.2 — Staging Baseline & Identification du Projet Cible

**Date :** 19 décembre 2026  
**Dépôt :** `C:\Users\USER\Documents\signalement-TP\projet_signalement_urbain`  
**Branche :** `main`  
**HEAD :** `42cad83da143ce64e4f8d4ff871ef4bac35eca78`

---

## 1. Résultat de la vérification MCP Supabase (`list_projects`)

| Nom | Référence (`ref`) | Organisation | Région | Statut | Moteur PostgreSQL |
|---|---|---|---|---|---|
| `signalement-urbain-prod` | `chbvbarvwxnlmwymavft` | `lroefcklkllpuyvmrbfb` | `eu-west-3` | `ACTIVE_HEALTHY` | **17.12.0.010** |

- **Projet attendu :** `signalement-urbain-staging` → **NON TROUVÉ**.
- **Seul projet existant :** `signalement-urbain-prod` (interdit pour les tests/migrations de staging).

## 2. Décision de sécurité (Phase A)

Conformément à la règle absolue :
- **Toutes les opérations distantes sont arrêtées.**
- Aucune migration, aucun test, aucun compte ni bucket n'ont été créés ou modifiés sur `signalement-urbain-prod`.
- **Aucun passage à P2 ni P3** tant que le gate P1.2 sur `signalement-urbain-staging` n'est pas exécuté et validé.

## 3. Intervention humaine requise

Pour poursuivre immédiatement la certification P1.2 puis P2 et P3 :
1. **Option 1 (création manuelle) :** créez un projet Supabase Free nommé `signalement-urbain-staging` (région `eu-west-3`, idéalement PostgreSQL 17 comme la prod) puis indiquez-moi que c'est fait.
2. **Option 2 (création via MCP) :** confirmez explicitement que vous m'autorisez à créer `signalement-urbain-staging` (plan Free, région `eu-west-3`, org `lroefcklkllpuyvmrbfb`). Note : vérifiez que votre compte Supabase dispose encore d'un quota Free (max 2 projets actifs gratuits).
