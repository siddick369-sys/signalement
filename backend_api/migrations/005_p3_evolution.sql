-- Migration P3 — Preuve photo de résolution, index notifications & action CSV_EXPORT
-- NON DESTRUCTIVE et idempotente.

ALTER TABLE public.signalements
    ADD COLUMN IF NOT EXISTS resolution_photo_url TEXT;

CREATE INDEX IF NOT EXISTS idx_status_history_created_desc
    ON public.signalement_status_history(created_at DESC);

-- Étendre la contrainte d'action sur audit_logs pour inclure CSV_EXPORT
ALTER TABLE public.audit_logs
    DROP CONSTRAINT IF EXISTS audit_logs_action_check;

ALTER TABLE public.audit_logs
    ADD CONSTRAINT audit_logs_action_check
    CHECK (action IN ('STATUS_CHANGE', 'STATUS_REJECT', 'ROLE_CHANGE', 'CSV_EXPORT'));
