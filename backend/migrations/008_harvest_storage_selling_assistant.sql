-- ============================================================
-- 008_harvest_storage_selling_assistant.sql
-- Harvest predictions, AI assistant history/reminders, and geo disease alerts
-- ============================================================

ALTER TABLE IF EXISTS public.disease_alerts
    ADD COLUMN IF NOT EXISTS lat DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS lng DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS crop_name TEXT,
    ADD COLUMN IF NOT EXISTS reporter_name TEXT,
    ADD COLUMN IF NOT EXISTS preventive_steps JSONB DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS image_url TEXT;

CREATE TABLE IF NOT EXISTS public.harvest_predictions (
    id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                     UUID NOT NULL,
    farm_id                     TEXT,
    crop_name                   TEXT NOT NULL,
    sowing_date                 DATE,
    area_acres                  DOUBLE PRECISION NOT NULL DEFAULT 1.0,
    readiness_percent           INTEGER NOT NULL DEFAULT 0,
    expected_harvest_date       DATE NOT NULL,
    days_to_harvest             INTEGER NOT NULL DEFAULT 0,
    estimated_yield_qtl_per_acre DOUBLE PRECISION NOT NULL DEFAULT 0,
    estimated_quantity_qtl      DOUBLE PRECISION NOT NULL DEFAULT 0,
    maturity_stage              TEXT,
    quality_notes               TEXT,
    recommendations             JSONB DEFAULT '[]'::jsonb,
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_harvest_predictions_user ON public.harvest_predictions(user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.assistant_reminders (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL,
    title           TEXT NOT NULL,
    due_at          TIMESTAMPTZ NOT NULL,
    category        TEXT DEFAULT 'general',
    route           TEXT,
    is_completed    BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_assistant_reminders_user ON public.assistant_reminders(user_id, is_completed, due_at);

CREATE TABLE IF NOT EXISTS public.assistant_messages (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         UUID NOT NULL,
    role            TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
    content         TEXT NOT NULL,
    screen_context  TEXT,
    suggested_route TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
