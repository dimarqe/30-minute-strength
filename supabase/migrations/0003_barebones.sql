-- Barebones Fitness revision: user-chosen weekly rest days; cardio removed
-- (day_type 'cardio' kept in the check constraint only for legacy rows).

alter table public.profiles
  add column if not exists rest_days int[] not null default '{6,7}';
