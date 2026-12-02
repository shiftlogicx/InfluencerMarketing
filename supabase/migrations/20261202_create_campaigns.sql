-- Migration: Brand Campaigns & Guest QR Check-In Verification
create table if not exists public.campaigns (
  id text primary key,
  brand_id text,
  brand_email text,
  brand_name text not null,
  name text not null,
  event_type text not null default 'Inauguration',
  description text not null default '',
  influencer_id text not null,
  influencer_name text not null,
  influencer_phone text not null default '',
  influencer_followers text not null default '',
  associated_phones text not null default '',
  venue text not null default '',
  qr_code_token text not null unique,
  expected_guests integer not null default 50,
  actual_checkins integer not null default 0,
  start_date timestamptz not null,
  end_date timestamptz not null,
  status text not null default 'active',
  summary_mail_sent boolean not null default false,
  creator_notified boolean not null default false,
  handoff_notes text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.campaign_checkins (
  id text primary key,
  campaign_id text not null references public.campaigns(id) on delete cascade,
  scanned_code text not null,
  guest_label text not null default 'Walk-in Guest',
  verified_at timestamptz not null default now()
);

create index if not exists campaigns_brand_email_idx on public.campaigns (brand_email);
create index if not exists campaigns_qr_token_idx on public.campaigns (qr_code_token);
create index if not exists campaign_checkins_campaign_id_idx on public.campaign_checkins (campaign_id);

alter table public.campaigns enable row level security;
alter table public.campaign_checkins enable row level security;

drop policy if exists "Public Read Campaigns" on public.campaigns;
create policy "Public Read Campaigns"
  on public.campaigns
  for select
  to public
  using (true);

drop policy if exists "Public Write Campaigns" on public.campaigns;
create policy "Public Write Campaigns"
  on public.campaigns
  for all
  to public
  using (true)
  with check (true);

drop policy if exists "Public Read Checkins" on public.campaign_checkins;
create policy "Public Read Checkins"
  on public.campaign_checkins
  for select
  to public
  using (true);

drop policy if exists "Public Write Checkins" on public.campaign_checkins;
create policy "Public Write Checkins"
  on public.campaign_checkins
  for all
  to public
  using (true)
  with check (true);
