-- ==============================================================================
-- Migration: Anti-Scraping Creator Privacy & Non-PII Discovery View
-- Run in Supabase Dashboard SQL Editor or via `supabase db push`
-- ==============================================================================

-- 0. Ensure optional omni-feed columns exist before creating the public view
ALTER TABLE public.users_influencer
  ADD COLUMN IF NOT EXISTS media_feed JSONB DEFAULT '[]'::jsonb;

ALTER TABLE public.users_influencer
  ADD COLUMN IF NOT EXISTS last_synced_at TIMESTAMPTZ DEFAULT NOW();

-- 1. Non-PII public view for brand discovery (excludes contact_primary,
--    contact_secondary, email_personal, and street address from scrapeable APIs).
CREATE OR REPLACE VIEW public.public_influencers AS
SELECT
  id,
  name,
  age,
  city,
  state,
  email_work,
  social_links,
  collabs,
  category,
  price_per_reel,
  portfolio_images,
  membership_tier,
  membership_expiry,
  bio,
  followers_count,
  rating,
  impressions_count,
  views_count,
  created_at,
  updated_at,
  media_feed,
  last_synced_at
FROM public.users_influencer;

-- 2. Restrict direct anonymous SELECT on raw users_influencer PII while allowing
--    read access via public_influencers and server-side Edge Functions (`unlock-inquiry`).
REVOKE SELECT ON public.users_influencer FROM anon;
GRANT SELECT ON public.public_influencers TO anon;
GRANT SELECT ON public.public_influencers TO authenticated;
