-- ============================================================
-- 007_marketplace.sql
-- Resource Marketplace: Labour & Equipment listings + reviews
-- ============================================================

CREATE TABLE IF NOT EXISTS public.service_listings (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    provider_id     UUID NOT NULL,
    provider_name   TEXT NOT NULL,
    category        TEXT NOT NULL CHECK (category IN ('labour', 'equipment')),
    title           TEXT NOT NULL,
    work_or_type    TEXT NOT NULL,
    description     TEXT,
    rate_inr        DOUBLE PRECISION NOT NULL,
    rate_unit       TEXT NOT NULL DEFAULT 'day',
    workers_count   INTEGER DEFAULT 1,
    available_from  DATE DEFAULT CURRENT_DATE,
    phone           TEXT NOT NULL,
    district        TEXT NOT NULL,
    village         TEXT,
    lat             DOUBLE PRECISION,
    lng             DOUBLE PRECISION,
    avg_rating      DOUBLE PRECISION NOT NULL DEFAULT 4.5,
    review_count    INTEGER NOT NULL DEFAULT 0,
    is_available    BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_service_listings_cat ON public.service_listings(category, is_available);

CREATE TABLE IF NOT EXISTS public.service_reviews (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id      UUID NOT NULL REFERENCES public.service_listings(id) ON DELETE CASCADE,
    reviewer_id     UUID NOT NULL,
    reviewer_name   TEXT NOT NULL,
    rating          INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment         TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_service_reviews_listing ON public.service_reviews(listing_id);
