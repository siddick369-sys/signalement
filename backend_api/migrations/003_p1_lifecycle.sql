-- Migration P1 — Cycle de vie complet des signalements (Supabase PostgreSQL)
-- NON DESTRUCTIVE et idempotente. À exécuter uniquement après autorisation explicite.
-- Compatible PostgreSQL 15+ (Supabase Free Tier)

-- 1. Rôle utilisateur (défaut : 'citizen'). Aucun compte admin créé automatiquement.
ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'citizen';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'users_role_check'
    ) THEN
        ALTER TABLE public.users
            ADD CONSTRAINT users_role_check CHECK (role IN ('citizen', 'moderator', 'admin'));
    END IF;
END $$;

-- 2. Colonnes de suivi sur signalements
ALTER TABLE public.signalements
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ;

ALTER TABLE public.signalements
    ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- Alignement non destructif de la date updated_at pour les dossiers existants
UPDATE public.signalements
SET updated_at = date_creation
WHERE updated_at IS NULL;

-- Note : Les anciens signalements ayant statut = 'ouvert' sont conservés tels quels
-- et normalisés en lecture vers 'RECEIVED' sans fabrication d'historique artificiel.

-- 3. Table d'historique immuable des transitions de statut
CREATE TABLE IF NOT EXISTS public.signalement_status_history (
    id TEXT PRIMARY KEY,
    signalement_id TEXT NOT NULL REFERENCES public.signalements(id) ON DELETE CASCADE,
    previous_status TEXT,
    new_status TEXT NOT NULL CHECK (new_status IN ('RECEIVED', 'UNDER_REVIEW', 'IN_PROGRESS', 'RESOLVED', 'REJECTED')),
    comment TEXT,
    reason TEXT,
    changed_by TEXT REFERENCES public.users(id) ON DELETE SET NULL,
    changed_by_role TEXT NOT NULL DEFAULT 'service' CHECK (changed_by_role IN ('citizen', 'service')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Index composite pour lecture chronologique sans scan complet ni N+1
CREATE INDEX IF NOT EXISTS idx_status_history_sig_date
    ON public.signalement_status_history(signalement_id, created_at ASC);

-- 5. Index sur le statut pour filtrage / requêtes futures
CREATE INDEX IF NOT EXISTS idx_signalements_statut
    ON public.signalements(statut);

-- 6. Défense en profondeur : RLS activée sur la nouvelle table d'historique
ALTER TABLE public.signalement_status_history ENABLE ROW LEVEL SECURITY;
