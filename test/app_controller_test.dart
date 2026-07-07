import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_minute_strength/data/models/fitness.dart';
import 'package:thirty_minute_strength/data/models/workout_session.dart';
import 'package:thirty_minute_strength/state/providers.dart';

import '_catalog_loader.dart';

/// End-to-end controller wiring: onboarding seeds the ladder state, logged
/// sessions move the base, streak + rest days behave.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> makeContainer() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final catalog = loadRealCatalog();
    return ProviderContainer(overrides: [
      catalogProvider.overrideWithValue(catalog),
      sharedPrefsProvider.overrideWithValue(prefs),
    ]);
  }

  test('onboarding seeds profile + ladder with derived fitness level', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    await c.read(appControllerProvider.notifier).completeOnboarding(
          equipment: {'pullup_bar'},
          base: 6,
          assisted: false,
          restDays: {DateTime.wednesday, DateTime.sunday},
          displayName: 'Tester',
        );

    final data = c.read(appControllerProvider);
    expect(data.onboarded, isTrue);
    expect(data.ladder!.base, 6);
    expect(data.profile!.fitnessLevel, FitnessLevel.intermediate);
    expect(data.profile!.displayName, 'Tester');
    expect(data.profile!.restDays, {DateTime.wednesday, DateTime.sunday});
    expect(data.weeklyTarget, 5);
  });

  test('a full training week of completions bumps the base', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    final notifier = c.read(appControllerProvider.notifier);
    // 2 rest days -> weekly training target = 5 -> 5 straight completions.
    await notifier.completeOnboarding(
        equipment: {'pullup_bar'}, restDays: {6, 7}, base: 4, assisted: false);

    for (var i = 1; i <= 4; i++) {
      await notifier.recordWorkout(finishedInTime: true, durationSeconds: 1500);
      expect(c.read(appControllerProvider).ladder!.base, 4,
          reason: 'no bump before the week is complete (session $i)');
    }
    final s5 = await notifier.recordWorkout(
        finishedInTime: true, durationSeconds: 1500);
    expect(s5.changes.any((m) => m.contains('base up to 5') || m.contains('Base up to 5')), isTrue);

    final after = c.read(appControllerProvider);
    expect(after.ladder!.base, 5);
    expect(after.profile!.fitnessLevel, FitnessLevel.intermediate);
    expect(after.sessions.last.dayType, DayType.ladder);
  });

  test('manual adjust nudges the base and resets counters', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    final notifier = c.read(appControllerProvider.notifier);
    await notifier.completeOnboarding(
        equipment: {'pullup_bar'}, restDays: {6, 7}, base: 5, assisted: false);

    // Build up some streak, then adjust manually.
    await notifier.recordWorkout(finishedInTime: true, durationSeconds: 1200);
    final up = await notifier.adjustBase(1);
    expect(up, 6);
    expect(c.read(appControllerProvider).ladder!.consecutiveSuccesses, 0);

    final down = await notifier.adjustBase(-1);
    expect(down, 5);
    // Floor respected.
    await notifier.retestMax(newBase: 1, assisted: false);
    expect(await notifier.adjustBase(-1), 1);
  });

  test('an unfinished session stores the rung reached', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    final notifier = c.read(appControllerProvider.notifier);
    await notifier.completeOnboarding(
        equipment: {'pullup_bar'}, restDays: {6, 7}, base: 5, assisted: false);

    await notifier.recordWorkout(
        finishedInTime: false, rungReached: 3, durationSeconds: 1800);
    final s = c.read(appControllerProvider).sessions.last;
    expect(s.completed, isFalse);
    expect(s.rungReached, 3);
  });

  test('rest day preserves streak and counts sessions correctly', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    final notifier = c.read(appControllerProvider.notifier);
    await notifier.completeOnboarding(
        equipment: {'pullup_bar'}, restDays: {6, 7}, base: 5, assisted: false);

    final streak = await notifier.logDay(DayType.rest);
    expect(streak, 1);
    final data = c.read(appControllerProvider);
    expect(data.sessions.last.dayType, DayType.rest);
    // Rest days don't count toward the weekly 5-ladder target.
    expect(data.ladderSessionsThisWeek, 0);
  });

  test('manual retest overrides the base', () async {
    final c = await makeContainer();
    addTearDown(c.dispose);
    final notifier = c.read(appControllerProvider.notifier);
    await notifier.completeOnboarding(
        equipment: {'pullup_bar'}, restDays: {6, 7}, base: 3, assisted: true);

    await notifier.retestMax(newBase: 11, assisted: false);
    final data = c.read(appControllerProvider);
    expect(data.ladder!.base, 11);
    expect(data.ladder!.assisted, isFalse);
    expect(data.profile!.fitnessLevel, FitnessLevel.advanced);
  });
}

