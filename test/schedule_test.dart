import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_minute_strength/data/models/fitness.dart';
import 'package:thirty_minute_strength/data/models/profile.dart';
import 'package:thirty_minute_strength/data/models/user_progress.dart';
import 'package:thirty_minute_strength/features/session/session_timeline.dart';
import 'package:thirty_minute_strength/services/program_builder.dart';

import '_catalog_loader.dart';

void main() {
  group('rest-day schedule rules', () {
    test('weekend rest (Sat+Sun) is valid', () {
      expect(Schedule.isValid({DateTime.saturday, DateTime.sunday}), isTrue);
    });

    test('split rest days (Wed+Sun) are valid', () {
      expect(Schedule.isValid({DateTime.wednesday, DateTime.sunday}), isTrue);
    });

    test('no rest days at all is valid', () {
      expect(Schedule.isValid(<int>{}), isTrue);
    });

    test('more than 2 rest days is rejected', () {
      expect(
          Schedule.isValid(
              {DateTime.monday, DateTime.wednesday, DateTime.friday}),
          isFalse);
    });

    test('invalid weekday numbers are rejected', () {
      expect(Schedule.isValid({0, 8}), isFalse);
    });

    test('profile derives weekly target and rest-day checks', () {
      const p = Profile(
        id: 'x',
        fitnessLevel: FitnessLevel.beginner,
        equipment: {},
        restDays: {DateTime.saturday, DateTime.sunday},
      );
      expect(p.weeklyTrainingTarget, 5);
      expect(p.isRestDay(DateTime(2026, 6, 13)), isTrue); // a Saturday
      expect(p.isRestDay(DateTime(2026, 6, 15)), isFalse); // a Monday
    });
  });

  group('narrated timeline', () {
    final catalog = loadRealCatalog();
    final builder = LadderBuilder(catalog);

    test('session opens with a 10s narrated countdown before the first exercise',
        () {
      final plan = builder.build(
          state: const LadderState(base: 3, assisted: false),
          ownedEquipment: {'pullup_bar'});
      final phases = buildTimeline(plan, catalog.rests);

      expect(phases.first.kind, PhaseKind.rest);
      expect(phases.first.seconds, prepSeconds);
      expect(phases.first.speech, contains('First up'));
      expect(phases[1].kind, PhaseKind.work);
      expect(phases[1].speech, contains('Go'));
    });

    test('work phases carry each exercise\'s own cadence', () {
      final plan = builder.build(
          state: const LadderState(base: 2, assisted: false),
          ownedEquipment: {'pullup_bar'});
      final phases = buildTimeline(plan, catalog.rests);
      final work = phases.where((p) => p.kind == PhaseKind.work).toList();
      // First work phase is chin-ups at their own tempo.
      final chin = catalog.exercise('chinup');
      expect(work.first.beatSeconds, chin.secondsPerRep);
      // Burpees phase uses the burpee tempo.
      final burpee = catalog.exercise('burpee');
      final burpeePhase =
          work.firstWhere((p) => p.title.toLowerCase().contains('burpee'));
      expect(burpeePhase.beatSeconds, burpee.secondsPerRep);
    });

    test('rests separate every exercise and every rung', () {
      // base 3 -> opens at 2 -> two rungs, so a long rest must appear.
      final plan = builder.build(
          state: const LadderState(base: 3, assisted: false),
          ownedEquipment: {'pullup_bar'});
      final phases = buildTimeline(plan, catalog.rests);
      // Between two work phases there is always exactly one rest phase.
      for (var i = 0; i < phases.length - 1; i++) {
        if (phases[i].kind == PhaseKind.work &&
            phases[i + 1].kind == PhaseKind.work) {
          fail('two work phases back-to-back at index $i');
        }
      }
      // Long rest appears between rungs.
      expect(
          phases.any((p) =>
              p.kind == PhaseKind.rest &&
              p.seconds == catalog.rests.longSeconds),
          isTrue);
    });
  });
}
