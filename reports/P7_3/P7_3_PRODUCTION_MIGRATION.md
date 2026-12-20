# P7_3_PRODUCTION_MIGRATION — Pré-contrôle et Gate Backup Production (LOT B)

**Statut :** **`BLOCKED`** *(STOP volontaire conformément à la règle LOT B : aucune donnée Production modifiée)*  
**Projet Supabase Production :** `signalement-urbain-prod` (`chbvbarvwxnlmwymavft`)

## 1. Vérifications préalables effectuées en lecture seule
1. **Migrations confirmées en Production (`list_migrations`) :**
   - `20261218135830` — `init_signalement_urbain_schema`
   - `20261218135931` — `add_reactions_signalement_id_idx`
   - `20261219135926` — `003_p1_lifecycle`
   - `20261219135936` — `004_p2_admin_audit`
   - `20261219135945` — `005_p3_evolution`
2. **Données présentes en Production (`execute_sql`) :**
   - `users_cnt = 1`, `sig_cnt = 1`, `hist_cnt = 1`, `react_cnt = 1`, `rev_cnt = 0`, `audit_cnt = 0`.
3. **Migration `006_p7_features.sql` :** identique à la version validée en P7.2 (`SHA-256 : 6621E11209032EC1750A05399573FBA6B6FF6F32BABAA8C4382B38B71F9436AA`).

## 2. Raison exacte du STOP (règle LOT B)
- La règle LOT B impose : *« Vérifier une sauvegarde logique récente et exploitable de Supabase Production. Si une sauvegarde ne peut pas être vérifiée, STOP. »*
- Le plan Free Supabase ne fournit pas d'outil de sauvegarde automatique via `supabase_mcp`, et la base Production contient déjà `1` utilisateur et `1` signalement. Antigravity ne dispose pas du mot de passe `DATABASE_URL` de Production pour exécuter `pg_dump` localement.
- **Action requise du propriétaire :** effectuer un `pg_dump` (ou export manuel Supabase) avant d'autoriser l'application de `006_p7_features.sql` via MCP ou SQL Editor.
