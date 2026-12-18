-- Migration initiale Signalement Urbain -> Supabase PostgreSQL
-- Compatible PostgreSQL 15+ (Supabase)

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

CREATE INDEX IF NOT EXISTS idx_reactions_signalement_id ON public.signalement_reactions(signalement_id);

-- Défense en profondeur : activer RLS pour empêcher tout accès public via la Data API Supabase.
-- Le backend Flask se connecte via DATABASE_URL avec un rôle privilégié.
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signalements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.signalement_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.revoked_tokens ENABLE ROW LEVEL SECURITY;
