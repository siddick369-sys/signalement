-- Migration P2 — Journal d'audit administratif (Supabase PostgreSQL)
-- NON DESTRUCTIVE et idempotente.

CREATE TABLE IF NOT EXISTS public.audit_logs (
    id TEXT PRIMARY KEY,
    actor_id TEXT REFERENCES public.users(id) ON DELETE SET NULL,
    actor_role TEXT NOT NULL,
    action TEXT NOT NULL CHECK (action IN ('STATUS_CHANGE', 'STATUS_REJECT', 'ROLE_CHANGE')),
    resource_type TEXT NOT NULL CHECK (resource_type IN ('signalement', 'user')),
    resource_id TEXT NOT NULL,
    details JSONB NOT NULL DEFAULT '{}'::jsonb,
    outcome TEXT NOT NULL DEFAULT 'SUCCESS',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_created_desc
    ON public.audit_logs(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_logs_resource
    ON public.audit_logs(resource_type, resource_id);

-- Défense en profondeur : RLS activée sur audit_logs (default-deny pour anon/authenticated)
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
