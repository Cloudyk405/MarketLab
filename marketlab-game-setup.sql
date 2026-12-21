-- Already applied to the connected MarketLab Supabase project.
-- For a fresh installation only.
create table public.marketlab_game_saves (
 user_id uuid primary key references auth.users(id) on delete cascade,
 state jsonb not null check (jsonb_typeof(state) = 'object' and octet_length(state::text) <= 200000),
 revision integer not null default 1 check (revision >= 1),
 updated_at timestamptz not null default now()
);
alter table public.marketlab_game_saves enable row level security;
revoke all on public.marketlab_game_saves from public, anon, authenticated;
grant select, insert, update on public.marketlab_game_saves to authenticated;
grant select, insert, update, delete on public.marketlab_game_saves to service_role;
create policy "Own game save read" on public.marketlab_game_saves for select to authenticated using ((select auth.uid()) = user_id);
create policy "Own game save create" on public.marketlab_game_saves for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Own game save update" on public.marketlab_game_saves for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
