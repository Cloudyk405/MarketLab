-- MarketLab V3: registration-only throttling, no personal information stored.
-- Run after the existing supabase-setup.sql.
begin;
create table if not exists public.marketlab_signup_rate (
  hour_start timestamptz primary key,
  attempts integer not null default 0 check (attempts >= 0)
);
alter table public.marketlab_signup_rate enable row level security;
revoke all on public.marketlab_signup_rate from public, anon, authenticated;
grant select, insert, update, delete on public.marketlab_signup_rate to service_role;

create or replace function public.marketlab_allow_signup()
returns boolean
language plpgsql
security invoker
set search_path = ''
as $$
declare
  bucket timestamptz := date_trunc('hour', now());
  used integer;
begin
  delete from public.marketlab_signup_rate
    where hour_start < now() - interval '2 days';
  insert into public.marketlab_signup_rate(hour_start, attempts)
    values (bucket, 1)
    on conflict (hour_start) do update
       set attempts = public.marketlab_signup_rate.attempts + 1
       where public.marketlab_signup_rate.attempts < 30
    returning attempts into used;
  return used is not null;
end;
$$;
revoke all on function public.marketlab_allow_signup() from public, anon, authenticated;
grant execute on function public.marketlab_allow_signup() to service_role;
commit;
