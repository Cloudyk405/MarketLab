-- MarketLab educational app: verified-email accounts and private learning records.
-- Run once in your own Supabase SQL Editor. No secret keys are required.
begin;

create table if not exists public.marketlab_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  scene text not null default 'steady' check (scene in ('steady','shock','rotation')),
  preset text not null default 'balanced' check (preset in ('balanced','growth','defensive')),
  quiz_index integer not null default 0 check (quiz_index between 0 and 2),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
alter table public.marketlab_profiles enable row level security;
revoke all on table public.marketlab_profiles from public, anon, authenticated;
grant select, insert, update on table public.marketlab_profiles to authenticated;
drop policy if exists "marketlab profile select own" on public.marketlab_profiles;
drop policy if exists "marketlab profile insert own" on public.marketlab_profiles;
drop policy if exists "marketlab profile update own" on public.marketlab_profiles;
create policy "marketlab profile select own" on public.marketlab_profiles
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "marketlab profile insert own" on public.marketlab_profiles
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "marketlab profile update own" on public.marketlab_profiles
  for update to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create table if not exists public.marketlab_experiments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  scene text not null check (scene in ('steady','shock','rotation')),
  preset text not null check (preset in ('balanced','growth','defensive')),
  end_value numeric(14,2) not null check (end_value >= 0),
  return_pct numeric(10,4) not null,
  drawdown_pct numeric(10,4) not null check (drawdown_pct between 0 and 100),
  created_at timestamptz not null default now()
);
create index if not exists marketlab_experiments_owner_time
  on public.marketlab_experiments(user_id, created_at desc);
alter table public.marketlab_experiments enable row level security;
revoke all on table public.marketlab_experiments from public, anon, authenticated;
grant select, insert, delete on table public.marketlab_experiments to authenticated;
drop policy if exists "marketlab experiment select own" on public.marketlab_experiments;
drop policy if exists "marketlab experiment insert own" on public.marketlab_experiments;
drop policy if exists "marketlab experiment delete own" on public.marketlab_experiments;
create policy "marketlab experiment select own" on public.marketlab_experiments
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "marketlab experiment insert own" on public.marketlab_experiments
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "marketlab experiment delete own" on public.marketlab_experiments
  for delete to authenticated using ((select auth.uid()) = user_id);
commit;
