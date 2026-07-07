-- Ladder program redesign: chin-up-calibrated descending ladder replaces the
-- RR per-pattern progression. Additive migration (safe whether or not 0001 was
-- ever applied to data): user_progress is left in place but unused.

-- ---------------------------------------------------------------------------
-- ladder_progress : one row per user — the chin-up base everything scales from.
-- ---------------------------------------------------------------------------
create table if not exists public.ladder_progress (
  user_id               uuid primary key references auth.users (id) on delete cascade,
  base                  int  not null default 1 check (base between 1 and 100),
  assisted              boolean not null default false,
  consecutive_successes int  not null default 0,
  consecutive_failures  int  not null default 0,
  last_bump_date        date,
  updated_at            timestamptz not null default now()
);

alter table public.ladder_progress enable row level security;

drop policy if exists ladder_progress_all_own on public.ladder_progress;
create policy ladder_progress_all_own on public.ladder_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop trigger if exists ladder_progress_set_updated_at on public.ladder_progress;
create trigger ladder_progress_set_updated_at
  before update on public.ladder_progress
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- workout_sessions : new day types + how far an unfinished ladder got.
-- ---------------------------------------------------------------------------
alter table public.workout_sessions
  drop constraint if exists workout_sessions_day_type_check;
alter table public.workout_sessions
  add constraint workout_sessions_day_type_check
  check (day_type in ('ladder', 'cardio', 'rest', 'A', 'B')); -- A/B = legacy rows

alter table public.workout_sessions
  add column if not exists rung_reached int;
