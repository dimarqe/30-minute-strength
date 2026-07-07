# 30-Minute Strength

A Flutter app that guides you through **strength-focused bodyweight calisthenics,
30 minutes a day, 6 days a week**, based on the
[r/bodyweightfitness Recommended Routine (RR)](https://www.reddit.com/r/bodyweightfitness/wiki/index/).

- **Push/Pull split, alternated** (A-B-A-B-A-B) — each muscle group ~3×/week, no
  consecutive-day overlap, each session ~25 min. Optional 7th day = cardio or rest.
- **Equipment- and level-aware**: onboarding tailors the exercise variations to
  what you own and how strong you are.
- **RR progression**: reps climb 5→8, then add a set (up to 3), then advance to a
  harder variation — so difficulty scales by leverage and sessions stay ~30 min.
- **Streaks**, a **cloud leaderboard** (Supabase), and a hands-free **audio coach**
  (TTS announcements + a metronome for the 10X0 cadence + hold timers).

> Target platform: **Android first**. iOS is cross-platform-ready but needs a Mac
> to build/ship.

## Project layout

```
assets/exercises.json          The RR catalog: progression ladders, equipment, cues
lib/data/models                Domain models (exercise, progress, session plan, ...)
lib/data/catalog               Catalog parsing + equipment-capability resolver + loader
lib/services/program_builder   Builds a ~30-min session from catalog + progress + equipment
lib/features/progression       Double-progression + set-ramp engine (pure Dart)
lib/features/streak            Streak logic (rest day preserves the streak)
lib/features/today             Today screen (renders the generated session)
lib/core, lib/state, lib/app   Theme, env config, Riverpod providers, app shell
supabase/migrations            Postgres schema, RLS, leaderboard view + RPCs
test/                          Unit + widget tests (catalog, builder, progression, streak)
```

## Prerequisites

1. **Flutter SDK** (Dart 3.12+). This repo was set up with the SDK cloned to
   `C:\src\flutter`. To use `flutter`/`dart` from any terminal, add
   `C:\src\flutter\bin` to your PATH (System Settings → Environment Variables),
   or call it by full path: `C:\src\flutter\bin\flutter.bat`.
2. **Android Studio** + Android SDK + an emulator or a USB device with developer
   mode, to actually run the app. Verify with `flutter doctor`.

## Run the tests (no device or Supabase needed)

```powershell
C:\src\flutter\bin\flutter.bat analyze
C:\src\flutter\bin\flutter.bat test
```

## Set up Supabase (for cloud sync + leaderboard)

The app runs **without** Supabase (local/offline) — but accounts, stre​ak backup,
and the leaderboard need it.

1. Create a free project at <https://supabase.com>.
2. **Authentication → Providers → Anonymous**: toggle **on**.
3. Apply the schema: open **SQL Editor**, paste
   [`supabase/migrations/0001_init.sql`](supabase/migrations/0001_init.sql), run it.
   (Or use the Supabase CLI: `supabase db push`.)
4. Grab **Project URL** and the **publishable/anon key** from
   **Settings → API**.

## Run the app

```powershell
C:\src\flutter\bin\flutter.bat run `
  --dart-define=SUPABASE_URL=https://YOURPROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

Omit the `--dart-define`s to run locally without cloud features.

## Status

**Feature-complete** (pending your on-device testing). Implemented and verified
(clean `flutter analyze`, 52 passing tests):

- Onboarding (equipment with mandatory row anchor, fitness level, name)
- Today screen: generated A/B session, streak, start / cardio / rest-day
- Guided session player with the **audio coach** — TTS announcements, a metronome
  for the 10X0 rep cadence, hold timers, pause/skip
- Session logging → **progression engine** (reps→sets→variation) + **streaks**
- History, **leaderboard** (Supabase RPC) with level filters, account upgrade
- Settings: edit equipment/level/name, optional warm-up, daily reminder
- Offline-first: everything works locally; Supabase sync layers on when configured

### Known notes / future polish
- The session keeps the **screen on** (dimmable) during a workout so audio/timers
  run reliably. True locked-screen background audio would need an Android
  foreground service (`audio_service`) — a deliberate future enhancement.
- Account upgrade currently supports **email/password**; Google sign-in needs
  OAuth redirect setup.

### To run it on a phone
`flutter doctor` currently reports **no Android SDK** on this machine. Install
**Android Studio** (it bundles the SDK + an emulator), accept licenses
(`flutter doctor --android-licenses`), then `flutter run` as above.
