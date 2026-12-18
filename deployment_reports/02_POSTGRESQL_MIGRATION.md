# 02 — CONCEPTION DE LA MIGRATION SQLITE VERS SUPABASE POSTGRESQL (PHASE 2)

---

## 1. Inventaire des incompatibilités SQLite -> PostgreSQL détectées

| Élément | SQLite actuel (`main_server.py` & `rsi2`) | PostgreSQL (Supabase) requis | Correction prévue |
|---|---|---|---|
| **Paramètres SQL** | Placeholders `?` | Placeholders `%s` (`psycopg` / `psycopg2`) | Couche d'abstraction DB (`db.py`) adaptant ou utilisant `%s` / wrapper uniforme |
| **Upsert / Ignore** | `INSERT OR IGNORE INTO revoked_tokens ...` (`main_server.py` L.347, `11_Ita` L.31) | `INSERT INTO revoked_tokens ... ON CONFLICT (jti) DO NOTHING` | Remplacement par `ON CONFLICT DO NOTHING` (PostgreSQL) / adaptateur dual |
| **Fonction scalaire** | `MAX(0, col - 1)` (`main_server.py` L.668, 674) | `GREATEST(0, col - 1)` (`MAX` à 2 args échoue en Postgres) | Utiliser `GREATEST(0, ...)` en Postgres |
| **Lignes dictionnaire** | `conn.row_factory = sqlite3.Row` | `dict_row` (`psycopg.rows.dict_row` ou `RealDictCursor`) | Paramètre `dict_cursor=True` dans `db.py` |
| **Clés étrangères** | `PRAGMA foreign_keys = ON` | Contraintes natives PostgreSQL (`REFERENCES`) | Clés étrangères explicites + `ON DELETE CASCADE` sur `signalement_reactions` |
| **Types de colonnes** | `TEXT`, `REAL`, `INTEGER` dynamiques | `TEXT`, `DOUBLE PRECISION`, `INTEGER`, `TIMESTAMPTZ`, `JSONB` | Schéma typé strict avec `DEFAULT now()` et `JSONB` ou `TEXT` JSON validé |
| **Bug latente `11_Ita`** | `11_Ita/logout_service.py` L.61 : `sqlite3.connect(DB_PATH)` | Connexion centralisée `get_db_connection()` | Remplacer L.61 par `get_db_connection()` |
| **Isolation Supabase Data API** | Aucune | Tables dans `public` exposées si RLS inactif | `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` sans politique `anon`/`authenticated` (accès exclusif par le backend Flask via `DATABASE_URL`) |

---

## 2. Schéma PostgreSQL cible (`migrations/001_init_supabase.sql`)

```sql
CREATE TABLE IF NOT EXISTS public.users (
    id TEXT PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.signalements (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL,
    titre TEXT NOT NULL,
    description TEXT NOT NULL,
    photo_url TEXT DEFAULT '',
    photos JSONB NOT NULL DEFAULT '[]'::jsonb,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    statut TEXT NOT NULL DEFAULT 'ouvert',
    date_creation TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    urgence TEXT NOT NULL DEFAULT 'faible',
    service_competent TEXT NOT NULL DEFAULT 'Mairie',
    reactions_jaime INTEGER NOT NULL DEFAULT 0,
    reactions_naime_pas INTEGER NOT NULL DEFAULT 0,
    reactions_insister INTEGER NOT NULL DEFAULT 0,
    is_synced INTEGER NOT NULL DEFAULT 1
);

CREATE INDEX IF NOT EXISTS idx_signalements_type ON public.signalements(type);
CREATE INDEX IF NOT EXISTS idx_signalements_date_desc ON public.signalements(date_creation DESC);
CREATE INDEX IF NOT EXISTS idx_signalements_user_id ON public.signalements(user_id);

CREATE TABLE IF NOT EXISTS public.signalement_reactions (
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    signalement_id TEXT NOT NULL REFERENCES public.signalements(id) ON DELETE CASCADE,
    reaction TEXT NOT NULL CHECK (reaction IN ('jaime', 'naime_pas', 'insister')),
    PRIMARY KEY (user_id, signalement_id)
);

CREATE TABLE IF NOT EXISTS public.revoked_tokens (
    jti TEXT PRIMARY KEY,
    revoked_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Protection RLS : bloquer l'accès direct via Data API publique (seul le backend Flask accède en rôle privilégié)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signalements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signalement_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.revoked_tokens ENABLE ROW LEVEL SECURITY;
```

---

## 3. Stratégie de compatibilité duale (Dev local SQLite + Prod Supabase PostgreSQL)
- Conserver `config.py` / `db.py` compatible avec **PostgreSQL** dès que `DATABASE_URL` est défini (`postgresql://...`), tout en gardant **SQLite** en développement local si `DATABASE_URL` est vide.
- **Sauvegarde & Retour arrière :** avant toute migration de données existantes, exporter `signalements.db` ; le fichier SQLite local n'est jamais supprimé.
- **État MCP Supabase :** Organisation `lroefcklkllpuyvmrbfb` détectée, **0 projet existant** — création du projet en attente d'autorisation explicite de l'utilisateur.
