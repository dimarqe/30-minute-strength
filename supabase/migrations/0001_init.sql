-- 30-Minute Strength — initial schema
-- Tables: profiles, user_progress, workout_sessions
-- Plus a public leaderboard view + get_my_rank() RPC.
--
-- Apply with the Supabase CLI:  supabase db push
-- or paste into the Supabase Studio SQL editor.
--
-- PREREQUISITE: enable Anonymous sign-ins in
--   Authentication -> Providers -> Anonymous (toggle on).

-- ---------------------------------------------------------------------------
-- profiles : one row per auth user (anonymous or upgraded). PK == auth.uid().
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id              uuid primary key references auth.users (id) on delete cascade,
  display_name    text,
  fitness_level   text not null default 'beginner'
                    check (fitness_level in ('beginner', 'intermediate', 'advanced')),
  equipment       text[] not null default '{}',
  current_streak  int  not null default 0,
  longest_streak  int  not null default 0,
  last_active_date date,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- user_progress : where the user sits on each movement pattern's ladder.
-- ---------------------------------------------------------------------------
create table if not exists public.user_progress (
  user_id             uuid not null references auth.users (id) on delete cascade,
  movement_pattern    text not null,
  current_step        int  not null default 0,
  current_reps        int  not null default 5,
  current_sets        int  not null default 3,
  current_hold_seconds int not null default 10,
  updated_at          timestamptz not null default now(),
  primary key (user_id, movement_pattern)
);

-- ---------------------------------------------------------------------------
-- workout_sessions : one row per completed (or attempted) day.
-- ---------------------------------------------------------------------------
create table if not exists public.workout_sessions (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  date             date not null default current_date,
  day_type         text not null check (day_type in ('A', 'B', 'cardio', 'rest')),
  duration_seconds int,
  completed        boolean not null default false,
  completed_at     timestamptz,
  created_at       timestamptz not null default now()
);

create index if not exists workout_sessions_user_date_idx
  on public.workout_sessions (user_id, date desc);

create index if not exists profiles_streak_idx
  on public.profiles (current_streak desc);

-- ---------------------------------------------------------------------------
-- updated_at trigger
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists user_progress_set_updated_at on public.user_progress;
create trigger user_progress_set_updated_at
  before update on public.user_progress
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles         enable row level security;
alter table public.user_progress    enable row level security;
alter table public.workout_sessions enable row level security;

-- profiles: a user manages only their own row.
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select using (auth.uid() = id);

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert with check (auth.uid() = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);

-- user_progress: own rows only.
drop policy if exists user_progress_all_own on public.user_progress;
create policy user_progress_all_own on public.user_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- workout_sessions: own rows only.
drop policy if exists workout_sessions_all_own on public.workout_sessions;
create policy workout_sessions_all_own on public.workout_sessions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Public leaderboard
-- A view exposing only non-sensitive ranking fields, for users who opted in
-- by setting a display_name. SECURITY INVOKER would re-apply the per-row
-- profiles RLS (hiding everyone else), so we expose ranking through a
-- SECURITY DEFINER function instead.
-- ---------------------------------------------------------------------------
create or replace function public.get_leaderboard(
  p_fitness_level text default null,
  p_limit int default 100
)
returns table (
  rank           bigint,
  display_name   text,
  fitness_level  text,
  current_streak int,
  longest_streak int,
  is_me          boolean
)
language sql
security definer
set search_path = public
as $$
  select
    rank() over (order by p.current_streak desc, p.longest_streak desc) as rank,
    p.display_name,
    p.fitness_level,
    p.current_streak,
    p.longest_streak,
    p.id = auth.uid() as is_me
  from public.profiles p
  where p.display_name is not null
    and (p_fitness_level is null or p.fitness_level = p_fitness_level)
  order by p.current_streak desc, p.longest_streak desc
  limit greatest(1, least(p_limit, 500));
$$;

-- Current user's rank among all opted-in profiles (or the same fitness level).
create or replace function public.get_my_rank(
  p_fitness_level text default null
)
returns bigint
language sql
security definer
set search_path = public
as $$
  with ranked as (
    select
      p.id,
      rank() over (order by p.current_streak desc, p.longest_streak desc) as rank
    from public.profiles p
    where p.display_name is not null
      and (p_fitness_level is null or p.fitness_level = p_fitness_level)
  )
  select rank from ranked where id = auth.uid();
$$;

grant execute on function public.get_leaderboard(text, int) to anon, authenticated;
grant execute on function public.get_my_rank(text)          to anon, authenticated;
