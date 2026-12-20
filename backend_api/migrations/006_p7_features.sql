-- ============================================================================
-- Migration 006 : Fonctionnalités P7 (Profil/Avatar, Notifications Push FCM,
-- Chat privé avec consentement, Blocage, Signalement et Modération utilisateurs)
-- Cible : PostgreSQL 17 (Supabase) — Idempotente et non destructive
-- ============================================================================

-- 1. Colonnes supplémentaires sur users
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS avatar_url TEXT NOT NULL DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'active';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS suspended_until TIMESTAMPTZ;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS moderation_note TEXT NOT NULL DEFAULT '';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS notifications_enabled BOOLEAN NOT NULL DEFAULT TRUE;

-- 2. Tokens Push (FCM)
CREATE TABLE IF NOT EXISTS public.push_tokens (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    token TEXT NOT NULL UNIQUE,
    platform TEXT NOT NULL DEFAULT 'android',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_push_tokens_user ON public.push_tokens(user_id);

-- 3. Notifications lues (suivi par utilisateur sans altérer l'historique P1)
CREATE TABLE IF NOT EXISTS public.notification_reads (
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    notification_id TEXT NOT NULL,
    read_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, notification_id)
);

-- 4. Blocages entre utilisateurs
CREATE TABLE IF NOT EXISTS public.user_blocks (
    id TEXT PRIMARY KEY,
    blocker_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    blocked_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (blocker_id, blocked_id)
);
CREATE INDEX IF NOT EXISTS idx_user_blocks_blocker ON public.user_blocks(blocker_id);
CREATE INDEX IF NOT EXISTS idx_user_blocks_blocked ON public.user_blocks(blocked_id);

-- 5. Conversations privées avec consentement obligatoire
CREATE TABLE IF NOT EXISTS public.conversations (
    id TEXT PRIMARY KEY,
    requester_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    recipient_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    signalement_id TEXT REFERENCES public.signalements(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_conversations_status CHECK (status IN ('pending', 'accepted', 'rejected', 'closed'))
);
CREATE INDEX IF NOT EXISTS idx_conversations_requester ON public.conversations(requester_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_conversations_recipient ON public.conversations(recipient_id, updated_at DESC);

-- 6. Messages privés (textuels)
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id TEXT PRIMARY KEY,
    conversation_id TEXT NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
    sender_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    body TEXT NOT NULL,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_chat_messages_conv_date ON public.chat_messages(conversation_id, created_at DESC);

-- 7. Signalements d'utilisateurs
CREATE TABLE IF NOT EXISTS public.user_reports (
    id TEXT PRIMARY KEY,
    reporter_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    reported_user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    reason TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'open',
    decision TEXT NOT NULL DEFAULT '',
    decision_note TEXT NOT NULL DEFAULT '',
    decided_by TEXT REFERENCES public.users(id) ON DELETE SET NULL,
    decided_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_user_reports_status CHECK (status IN ('open', 'in_review', 'resolved', 'dismissed'))
);
CREATE INDEX IF NOT EXISTS idx_user_reports_status ON public.user_reports(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_user_reports_reported ON public.user_reports(reported_user_id, created_at DESC);

-- 8. Historique immuable des sanctions
CREATE TABLE IF NOT EXISTS public.user_sanctions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    admin_id TEXT REFERENCES public.users(id) ON DELETE SET NULL,
    action TEXT NOT NULL,
    reason TEXT NOT NULL,
    expires_at TIMESTAMPTZ,
    report_id TEXT REFERENCES public.user_reports(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_user_sanctions_action CHECK (action IN ('none', 'warning', 'suspend', 'ban', 'reactivate'))
);
CREATE INDEX IF NOT EXISTS idx_user_sanctions_user ON public.user_sanctions(user_id, created_at DESC);

-- 9. Sécurité RLS (aucune politique publique ; accès autorisé uniquement via backend service_role)
ALTER TABLE public.push_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_sanctions ENABLE ROW LEVEL SECURITY;

-- 10. Extension idempotente des contraintes CHECK de audit_logs pour P3/P7
ALTER TABLE public.audit_logs DROP CONSTRAINT IF EXISTS audit_logs_action_check;
ALTER TABLE public.audit_logs ADD CONSTRAINT audit_logs_action_check
    CHECK (action IN (
        'STATUS_CHANGE', 'STATUS_REJECT', 'ROLE_CHANGE', 'CSV_EXPORT',
        'USER_REPORT_UPDATE', 'USER_SANCTION_NONE', 'USER_SANCTION_WARNING',
        'USER_SANCTION_SUSPEND', 'USER_SANCTION_BAN', 'USER_SANCTION_REACTIVATE'
    ));

ALTER TABLE public.audit_logs DROP CONSTRAINT IF EXISTS audit_logs_resource_type_check;
ALTER TABLE public.audit_logs ADD CONSTRAINT audit_logs_resource_type_check
    CHECK (resource_type IN ('signalement', 'user', 'user_report'));
