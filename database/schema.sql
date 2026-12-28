-- AgriCanvas production starter schema for Supabase PostgreSQL.
-- Run this in Supabase Dashboard > SQL Editor.
create extension if not exists pgcrypto;

create table if not exists countries (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  iso2 char(2),
  region text
);

create table if not exists industries (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  description text,
  last_ai_reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  country_id uuid references countries(id),
  website_url text,
  logo_url text,
  description text,
  organisation_type text check (organisation_type in ('startup','established_company','cooperative','research_institute','other')),
  operating_status text,
  verification_status text not null default 'unverified' check (verification_status in ('unverified','needs_review','verified','rejected')),
  last_verified_at timestamptz,
  last_ai_reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists company_industries (
  company_id uuid references companies(id) on delete cascade,
  industry_id uuid references industries(id) on delete cascade,
  primary key(company_id, industry_id)
);

create table if not exists startup_analysis (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references companies(id) on delete cascade,
  problem text,
  solution text,
  business_model text,
  target_customers text,
  technology text,
  funding_summary text,
  competitors jsonb not null default '[]'::jsonb,
  swot jsonb not null default '{}'::jsonb,
  india_adaptation text,
  analyst_notes text,
  updated_at timestamptz not null default now()
);

create table if not exists schemes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  country_id uuid references countries(id),
  department text,
  support_type text,
  description text,
  eligibility text,
  benefits text,
  application_url text,
  official_source_url text,
  status text not null default 'needs_review' check (status in ('active','closed','upcoming','needs_review')),
  last_checked_at timestamptz,
  last_ai_reviewed_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists business_ideas (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  sector text,
  investment_band text,
  description text,
  machinery jsonb default '[]'::jsonb,
  risks text,
  sources jsonb default '[]'::jsonb,
  publication_status text not null default 'draft' check (publication_status in ('draft','published','archived'))
);

create table if not exists idea_submissions (
  id uuid primary key default gen_random_uuid(),
  submitter_name text,
  submitter_email text,
  title text not null,
  sector text,
  description text not null,
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists sources (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null,
  entity_id uuid not null,
  source_url text not null,
  source_title text,
  source_type text,
  accessed_at timestamptz not null default now(),
  notes text
);

create table if not exists admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists companies_country_idx on companies(country_id);
create index if not exists companies_verification_idx on companies(verification_status);
create index if not exists schemes_status_idx on schemes(status);

create or replace function public.is_agricanvas_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.admin_users where user_id = auth.uid()); $$;
revoke all on function public.is_agricanvas_admin() from public;
grant execute on function public.is_agricanvas_admin() to authenticated;

alter table countries enable row level security;
alter table industries enable row level security;
alter table companies enable row level security;
alter table company_industries enable row level security;
alter table startup_analysis enable row level security;
alter table schemes enable row level security;
alter table business_ideas enable row level security;
alter table idea_submissions enable row level security;
alter table sources enable row level security;
alter table admin_users enable row level security;

drop policy if exists "Public read countries" on countries;
create policy "Public read countries" on countries for select using (true);
drop policy if exists "Public read industries" on industries;
create policy "Public read industries" on industries for select using (true);
drop policy if exists "Public read verified companies" on companies;
create policy "Public read verified companies" on companies for select using (verification_status = 'verified');
drop policy if exists "Public read company industry links" on company_industries;
create policy "Public read company industry links" on company_industries for select using (
  exists (select 1 from companies c where c.id = company_id and c.verification_status = 'verified')
);
drop policy if exists "Public read verified startup analysis" on startup_analysis;
create policy "Public read verified startup analysis" on startup_analysis for select using (
  exists (select 1 from companies c where c.id = company_id and c.verification_status = 'verified')
);
drop policy if exists "Public read active schemes" on schemes;
create policy "Public read active schemes" on schemes for select using (status = 'active');
drop policy if exists "Public read published business ideas" on business_ideas;
create policy "Public read published business ideas" on business_ideas for select using (publication_status = 'published');

drop policy if exists "Public submit ideas" on idea_submissions;
create policy "Public submit ideas" on idea_submissions for insert to anon, authenticated with check (
  moderation_status = 'pending'
  and length(trim(title)) between 3 and 160
  and length(trim(description)) between 10 and 5000
);

drop policy if exists "Admins manage countries" on countries;
create policy "Admins manage countries" on countries for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage industries" on industries;
create policy "Admins manage industries" on industries for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage companies" on companies;
create policy "Admins manage companies" on companies for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage company industries" on company_industries;
create policy "Admins manage company industries" on company_industries for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage startup analysis" on startup_analysis;
create policy "Admins manage startup analysis" on startup_analysis for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage schemes" on schemes;
create policy "Admins manage schemes" on schemes for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins review submissions" on idea_submissions;
create policy "Admins review submissions" on idea_submissions for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins manage sources" on sources;
create policy "Admins manage sources" on sources for all to authenticated using (public.is_agricanvas_admin()) with check (public.is_agricanvas_admin());
drop policy if exists "Admins read admin list" on admin_users;
create policy "Admins read admin list" on admin_users for select to authenticated using (public.is_agricanvas_admin() or user_id = auth.uid());

insert into industries(name,slug,description) values
('Seeds & Plant Breeding','seeds-plant-breeding','Seed production, genetics, varietal development and quality assurance.'),
('Fertilizers & Biologicals','fertilizers-biologicals','Plant nutrition, chemical fertilizers, biofertilizers and specialty nutrients.'),
('Crop Protection','crop-protection','Crop protection products, integrated pest management and biological control.'),
('Farm Machinery & Mechanisation','farm-machinery','Tractors, implements, harvesting equipment, automation and custom hiring.'),
('AgriTech & Digital Agriculture','agritech-digital','AI, IoT, drones, remote sensing, farm software and precision agriculture.'),
('Food Processing','food-processing','Processing, packaging, preservation and value addition.'),
('Dairy Industry','dairy','Milk production, collection, processing and dairy equipment.'),
('Poultry & Livestock','poultry-livestock','Animal production, feed, breeding, health and veterinary services.'),
('Fisheries & Aquaculture','fisheries-aquaculture','Fish and shrimp farming, hatcheries, feed and processing.'),
('Horticulture & Floriculture','horticulture-floriculture','Fruits, vegetables, flowers, protected cultivation and nurseries.'),
('Organic & Natural Farming','organic-natural-farming','Organic inputs, certification, natural farming and regenerative practices.'),
('Irrigation & Water Management','irrigation-water','Micro-irrigation, pumps, water monitoring and conservation.'),
('Agricultural Biotechnology','agricultural-biotechnology','Plant tissue culture, molecular breeding and agricultural biologicals.'),
('Agricultural Finance & Insurance','agri-finance-insurance','Credit, crop insurance, risk products and financial services.'),
('Cold Chain & Warehousing','cold-chain-warehousing','Cold storage, logistics, warehouses and post-harvest infrastructure.'),
('Agricultural Export & Import','agri-export-import','Trade, export compliance, sourcing and international markets.'),
('Commodity Trading','commodity-trading','Agricultural commodity markets, trading and price discovery.'),
('Renewable Energy & Bioenergy','renewable-bioenergy','Solar irrigation, biomass, biogas and biofuels.'),
('Agricultural Waste Management','agri-waste-management','Residue utilisation, composting, circular bioeconomy and waste processing.'),
('Agricultural Infrastructure','agri-infrastructure','Rural infrastructure, packhouses, markets and processing facilities.')
on conflict (slug) do nothing;

insert into countries(name,iso2,region) values
('India','IN','Asia'),('United States','US','North America'),('Canada','CA','North America'),('Mexico','MX','North America'),
('Germany','DE','Europe'),('Netherlands','NL','Europe'),('United Kingdom','GB','Europe'),('France','FR','Europe'),
('China','CN','Asia'),('Japan','JP','Asia'),('South Korea','KR','Asia'),('Singapore','SG','Asia'),
('Australia','AU','Oceania'),('New Zealand','NZ','Oceania'),('Brazil','BR','South America'),('Argentina','AR','South America'),
('Kenya','KE','Africa'),('Nigeria','NG','Africa'),('South Africa','ZA','Africa'),('Israel','IL','Asia')
on conflict (name) do nothing;
