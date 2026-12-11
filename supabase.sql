-- Punchcard database. Paste ALL of this into Supabase → SQL Editor → New query → Run.
-- Safe to run again: it updates what's already there and keeps your shifts.

------------------------------------------------------------------------------
-- 1. Tables
------------------------------------------------------------------------------
create table if not exists public.settings (
  user_id      uuid primary key default auth.uid() references auth.users on delete cascade,
  name         text not null default '',
  rate         numeric(10,2) not null default 0,
  currency     text not null default 'USD',
  active_start timestamptz,              -- set while you're clocked in
  updated_at   timestamptz not null default now()
);

create table if not exists public.shifts (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  date       date not null,
  start_time time not null,
  end_time   time not null,
  break_min  integer not null default 0 check (break_min >= 0),
  rate       numeric(10,2) not null default 0,
  note       text not null default '',
  updated_at timestamptz not null default now()
);
create index if not exists shifts_user_date on public.shifts (user_id, date);

-- Jobs: one row per part-time job (e.g. Warehouse, Restaurant), each with its own pay rate and colour.
create table if not exists public.jobs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  name       text not null,
  rate       numeric(10,2) not null default 0,
  color      smallint not null default 0,
  archived   boolean not null default false,  -- removed from the pickers, kept for past shifts
  sort       integer not null default 0,
  updated_at timestamptz not null default now()
);
create index if not exists jobs_user on public.jobs (user_id);
alter table public.jobs drop constraint if exists jobs_name_len;
alter table public.jobs add  constraint jobs_name_len check (char_length(name) between 1 and 40);
alter table public.jobs drop constraint if exists jobs_rate_range;
alter table public.jobs add  constraint jobs_rate_range check (rate >= 0 and rate <= 100000);
alter table public.jobs drop constraint if exists jobs_color_range;
alter table public.jobs add  constraint jobs_color_range check (color between 0 and 11);

-- Which job a shift (or a running clock-in) belongs to. Older shifts may have none.
alter table public.shifts   add column if not exists job_id uuid references public.jobs (id) on delete set null;
alter table public.settings add column if not exists active_job_id uuid references public.jobs (id) on delete set null;
create index if not exists shifts_job on public.shifts (job_id);

-- Sensible limits, checked by the database itself (not just the app).
alter table public.settings drop constraint if exists settings_name_len;
alter table public.settings add  constraint settings_name_len check (char_length(name) <= 60);
alter table public.settings drop constraint if exists settings_rate_range;
alter table public.settings add  constraint settings_rate_range check (rate >= 0 and rate <= 100000);
alter table public.settings drop constraint if exists settings_currency_code;
alter table public.settings add  constraint settings_currency_code check (currency ~ '^[A-Z]{3}$');

alter table public.shifts drop constraint if exists shifts_note_len;
alter table public.shifts add  constraint shifts_note_len check (char_length(note) <= 200);
alter table public.shifts drop constraint if exists shifts_rate_range;
alter table public.shifts add  constraint shifts_rate_range check (rate >= 0 and rate <= 100000);
alter table public.shifts drop constraint if exists shifts_break_range;
alter table public.shifts add  constraint shifts_break_range check (break_min between 0 and 1440);
alter table public.shifts drop constraint if exists shifts_date_range;
alter table public.shifts add  constraint shifts_date_range check (date between '2000-01-01' and '2100-12-31');

------------------------------------------------------------------------------
-- 2. Privacy: every account sees and changes only its own rows
------------------------------------------------------------------------------
alter table public.settings enable row level security;
alter table public.shifts   enable row level security;
alter table public.jobs     enable row level security;

drop policy if exists "own jobs" on public.jobs;
create policy "own jobs" on public.jobs
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "own settings" on public.settings;
create policy "own settings" on public.settings
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "own shifts" on public.shifts;
create policy "own shifts" on public.shifts
  for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- Two-step sign-in: if an account has an authenticator app set up, a session that has only
-- passed the password step (aal1) gets nothing. A stolen password alone can't read or change shifts.
create or replace function public.passed_required_mfa() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select auth.jwt() ->> 'aal'), 'aal1') = 'aal2'
      or not exists (
        select 1 from auth.mfa_factors
        where user_id = (select auth.uid()) and status = 'verified'
      );
$$;

drop policy if exists "two-step when enabled" on public.settings;
create policy "two-step when enabled" on public.settings as restrictive
  for all to authenticated using ((select public.passed_required_mfa())) with check ((select public.passed_required_mfa()));

drop policy if exists "two-step when enabled" on public.shifts;
create policy "two-step when enabled" on public.shifts as restrictive
  for all to authenticated using ((select public.passed_required_mfa())) with check ((select public.passed_required_mfa()));

drop policy if exists "two-step when enabled" on public.jobs;
create policy "two-step when enabled" on public.jobs as restrictive
  for all to authenticated using ((select public.passed_required_mfa())) with check ((select public.passed_required_mfa()));

-- Signed-out visitors get no access at all.
revoke all on public.settings, public.shifts, public.jobs from anon;
-- Signed-in users can reach the tables through the API (the rules above still limit them to their own rows).
-- Needed on newer projects where "Grant API access to new tables automatically" is off.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.settings, public.shifts, public.jobs to authenticated;

-- A shift or clock-in can only point at one of your own jobs.
-- (One function per table: a shared one fails because shifts has no active_job_id and settings has no job_id.)
create or replace function public.check_shift_job() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.job_id is not null
     and not exists (select 1 from public.jobs where id = new.job_id and user_id = new.user_id) then
    raise exception 'That job belongs to another account';
  end if;
  return new;
end $$;
create or replace function public.check_active_job() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.active_job_id is not null
     and not exists (select 1 from public.jobs where id = new.active_job_id and user_id = new.user_id) then
    raise exception 'That job belongs to another account';
  end if;
  return new;
end $$;
drop trigger if exists punchcard_own_job on public.shifts;
create trigger punchcard_own_job before insert or update on public.shifts
  for each row execute function public.check_shift_job();
drop trigger if exists punchcard_own_job on public.settings;
create trigger punchcard_own_job before insert or update on public.settings
  for each row execute function public.check_active_job();
drop function if exists public.check_own_job();

-- Stop one account from creating endless jobs.
create or replace function public.limit_jobs() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.jobs where user_id = new.user_id) >= 50 then
    raise exception 'Job limit reached for this account';
  end if;
  return new;
end $$;
drop trigger if exists punchcard_limit_jobs on public.jobs;
create trigger punchcard_limit_jobs before insert on public.jobs
  for each row execute function public.limit_jobs();

-- Stop one account from flooding the database.
create or replace function public.limit_shifts() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.shifts where user_id = new.user_id) >= 5000 then
    raise exception 'Shift limit reached for this account';
  end if;
  return new;
end $$;
drop trigger if exists punchcard_limit_shifts on public.shifts;
create trigger punchcard_limit_shifts before insert on public.shifts
  for each row execute function public.limit_shifts();

------------------------------------------------------------------------------
-- 3. Invite list (OFF): anyone with the link can create an account.
------------------------------------------------------------------------------
-- To allow only invited emails instead: add them to allowed_emails (lowercase), then run
--   create trigger punchcard_allowlist before insert on auth.users
--     for each row execute function public.check_allowed_email();
-- To open sign-up again later:  drop trigger if exists punchcard_allowlist on auth.users;
create table if not exists public.allowed_emails (
  email    text primary key check (email = lower(email)),
  added_at timestamptz not null default now()
);
alter table public.allowed_emails enable row level security; -- no policies: the app can't read or edit it
revoke all on public.allowed_emails from anon, authenticated;

-- insert into public.allowed_emails (email) values
--   ('you@example.com'),
--   ('friend@example.com')
-- on conflict do nothing;

create or replace function public.check_allowed_email() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.allowed_emails where email = lower(new.email)) then
    raise exception 'punchcard: email not invited';
  end if;
  return new;
end $$;
drop trigger if exists punchcard_allowlist on auth.users; -- open sign-up (see above to turn the invite list on)

------------------------------------------------------------------------------
-- 4. Let people delete their own account (and all their shifts)
------------------------------------------------------------------------------
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'Not signed in';
  end if;
  if not public.passed_required_mfa() then
    raise exception 'Enter your authenticator code first';
  end if;
  delete from auth.users where id = auth.uid(); -- shifts and settings go with it (on delete cascade)
end $$;

-- Only signed-in users can call the API functions; the trigger helpers can't be called at all.
revoke all on function public.delete_my_account()   from public, anon;
grant execute on function public.delete_my_account() to authenticated;
revoke all on function public.check_allowed_email() from public, anon, authenticated;
revoke all on function public.limit_shifts()        from public, anon, authenticated;
revoke all on function public.limit_jobs()          from public, anon, authenticated;
revoke all on function public.check_shift_job()     from public, anon, authenticated;
revoke all on function public.check_active_job()    from public, anon, authenticated;
revoke all on function public.passed_required_mfa() from public, anon;
grant execute on function public.passed_required_mfa() to authenticated; -- used by the policies above

------------------------------------------------------------------------------
-- 5. Live updates: a change on your phone appears on your laptop straight away
------------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'shifts') then
    alter publication supabase_realtime add table public.shifts;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'settings') then
    alter publication supabase_realtime add table public.settings;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'jobs') then
    alter publication supabase_realtime add table public.jobs;
  end if;
end $$;

------------------------------------------------------------------------------
-- 6. Keep-alive: free Supabase projects pause after a week with no activity.
--    The GitHub Action in .github/workflows/uptime.yml calls this every few days.
--    It reads nothing and changes nothing: it only proves the database answered.
------------------------------------------------------------------------------
create or replace function public.keep_alive() returns text
language sql stable security invoker set search_path = '' as $$
  select 'ok ' || to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"');
$$;
revoke all on function public.keep_alive() from public;
grant execute on function public.keep_alive() to anon, authenticated;
