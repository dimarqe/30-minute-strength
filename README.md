# Barebones Fitness

A Flutter app built around one idea: **a single descending ladder of five basic
exercises, scaled entirely from your chin-up max, narrated out loud so you never
look at the screen.**

## The program

Test your max chin-ups once. That number (your **base**) generates everything:

| Rung | Chin-ups (1×) | Push-ups (2×) | Squats (3×) | Crunches (2×) | Burpees (1×) |
|------|---------------|---------------|-------------|---------------|--------------|
| 1    | base − 1      | 2× that       | 3× that     | 2× that       | 1× that      |
| 2    | −1 again      | …             | …           | …             | …            |
| ⋮    | descending every rung down to a final rung of 1 / 2 / 3 / 2 / 1 |||||

- The ladder **opens one below your max** — hard, but never an all-out first set.
- **20s rest** between exercises, **75s rest** between rungs. No session time limit;
  the app shows an estimate.
- Train on the days you choose: pick up to **2 weekly rest days** (rest days still
  count toward your streak when logged).
- **Can't do a chin-up yet?** Assisted mode (band over the bar, or jump up and
  lower slowly) — identical math, same progression.

## Progression

- Complete the full ladder on **every training day for a week straight** → base +1
  (the whole ladder grows).
- Miss two sessions in a row → base −1, so you always own every rung.
- No increase in 14 days while still training → automatic +1 (your body has had
  time to adapt).
- Or override it: **retest your max** or **manually nudge the base up/down** from
  the Profile screen — your judgement wins.
- Leaderboard tier is earned from the base: ≤4 beginner, 5–9 intermediate,
  10+ advanced.

## The voice coach

Every session is fully narrated — put the phone face-down:

- "Ten seconds… 5, 4, 3, 2, 1" countdown into every exercise, then **"Go!"** with a
  short breather before the first rep.
- Spoken cadence paces each rep at 4 seconds: **"Up… down… two… down… three…
  down…"** — the numbers start each rep, "down" cues a controlled descent.
- Rung transitions, long rests, and the finish are all announced. A one-time
  explainer before your first session decodes the cues.
- Prefers a natural local female voice (Google TTS when installed).

## App features

- **Today** — gradient hero card (base, streak flame, week strip of trained/rest
  days) above the full ladder table with per-exercise totals.
- **Guided player** — countdown ring, pause/skip, wakelock so the screen stays on.
- **Post-session check-in** — one honest question ("Did you complete the full
  ladder?") drives all progression.
- **History** — session log with streak stats.
- **Leaderboard** — streak-ranked, filterable by tier (needs Supabase, below).
- **Profile** — retest max, adjust ladder, rest days, display name, optional
  warm-up, daily reminder notification, account upgrade, reset.
- **Offline-first** — everything works with no backend; cloud sync layers on when
  configured.

## Project layout

```
assets/exercises.json          The 5 exercises: multipliers, cadence, cues, rests, progression tuning
lib/services/program_builder   LadderBuilder — generates the day's ladder from the base
lib/services/audio_coach       TTS voice (female/local preference) + synthesized tones
lib/features/progression       LadderProgression — week-straight bump / 2-miss drop / 14-day auto-bump
lib/features/session           Timeline, narrated player controller, review screen
lib/features/streak            Streak rules (rest days preserve it)
lib/features/{today,history,leaderboard,profile,onboarding,home}   Screens
lib/state                      Riverpod providers + AppController (single mutation point)
lib/data                       Models, catalog parser, local store, Supabase sync
supabase/migrations            0001 schema · 0002 ladder_progress · 0003 rest_days
test/                          48 tests: builder math, progression rules, schedule, streaks, widgets
```

## Development setup

1. **Flutter SDK** (Dart 3.12+). This machine has it at `C:\src\flutter` — call
   `C:\src\flutter\bin\flutter.bat`, or add `C:\src\flutter\bin` to PATH.
2. **Android Studio** (Android SDK + emulator) for running on a device;
   verify with `flutter doctor`.

```powershell
flutter analyze
flutter test          # no device or backend needed
flutter run           # on a connected Android device/emulator
```

## Optional: Supabase (cloud backup + leaderboard)

The app is fully functional offline. To enable accounts and the leaderboard:

1. Create a free project at <https://supabase.com>.
2. **Authentication → Providers → Anonymous**: toggle on.
3. Run the three files in `supabase/migrations/` (in order) in the SQL editor.
4. Launch with your keys:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://YOURPROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

## Notes

- Android-first. iOS is cross-platform-ready but needs a Mac to build.
- The session keeps the screen awake (dimmable); true locked-screen background
  audio would need an Android foreground service — a known future enhancement.
- Cadence, rests, and progression thresholds are all plain numbers in
  `assets/exercises.json` — tune to taste.
