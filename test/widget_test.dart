import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_minute_strength/app.dart';
import 'package:thirty_minute_strength/state/providers.dart';

import '_catalog_loader.dart';

void main() {
  Future<ProviderScope> makeApp() async {
    final prefs = await SharedPreferences.getInstance();
    final catalog = loadRealCatalog();
    return ProviderScope(
      overrides: [
        catalogProvider.overrideWithValue(catalog),
        sharedPrefsProvider.overrideWithValue(prefs),
      ],
      child: const ThirtyMinuteStrengthApp(),
    );
  }

  testWidgets('fresh install shows Barebones Fitness onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(await makeApp());
    await tester.pumpAndSettle();

    expect(find.text('Barebones Fitness'), findsWidgets);
    expect(find.text("Let's go"), findsOneWidget);
  });

  testWidgets('onboarding walks bar info -> max test -> rest days',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(await makeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();

    // Bar info page: no picking, just the requirements + improvised options.
    expect(find.text("You'll need a chin-up bar"), findsOneWidget);
    expect(find.textContaining('doorway pull-up bar'), findsOneWidget);
    await tester.tap(find.text('I have a spot'));
    await tester.pumpAndSettle();

    // Max test page.
    expect(find.text('Your chin-up max'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Rest-days page (weekend selected by default -> Next enabled).
    expect(find.text('Pick your rest days'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);
  });

  testWidgets('onboarded user sees the ladder table on Today', (tester) async {
    SharedPreferences.setMockInitialValues({
      // No rest days -> the primary button is always "Start the ladder"
      // regardless of which weekday the test runs on.
      'profile':
          '{"id":"local-1","display_name":"T","fitness_level":"intermediate",'
              '"equipment":["pullup_bar"],"rest_days":[],"current_streak":0,'
              '"longest_streak":0,"last_active_date":null}',
      'ladder_state':
          '{"base":5,"assisted":false,"consecutive_successes":0,'
              '"consecutive_failures":0,"last_bump_date":"2026-06-01"}',
    });
    await tester.pumpWidget(await makeApp());
    await tester.pumpAndSettle();

    // Hero shows the base; ladder opens at base−1 (top rung squats = 12).
    expect(find.text('BASE'), findsOneWidget);
    expect(find.text('12'), findsWidgets);
    // The start button lives below the fold — scroll to it.
    await tester.scrollUntilVisible(find.text('Start the ladder'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Start the ladder'), findsOneWidget);
  });
}
