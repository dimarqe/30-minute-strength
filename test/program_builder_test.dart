import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_minute_strength/data/models/user_progress.dart';
import 'package:thirty_minute_strength/services/program_builder.dart';

import '_catalog_loader.dart';

void main() {
  final catalog = loadRealCatalog();
  final builder = LadderBuilder(catalog);

  const anchor = {'pullup_bar'};

  LadderState state(int base, {bool assisted = false}) =>
      LadderState(base: base, assisted: assisted);

  test('base 5 opens one below max: 4 rungs from 4 down to 1', () {
    final plan = builder.build(state: state(5), ownedEquipment: anchor.toSet());
    expect(plan.topRung, 4);
    expect(plan.rungs.length, 4);
    expect(plan.rungs.first.reps,
        {'chinup': 4, 'pushup': 8, 'squat': 12, 'crunch': 8, 'burpee': 4});
    expect(plan.rungs.last.reps,
        {'chinup': 1, 'pushup': 2, 'squat': 3, 'crunch': 2, 'burpee': 1});
  });

  test('rungs descend from base−1 to 1 — no time cap', () {
    for (final base in [2, 3, 5, 10, 20, 30]) {
      final plan =
          builder.build(state: state(base), ownedEquipment: anchor.toSet());
      final chins = plan.rungs.map((r) => r.chinups).toList();
      expect(chins.first, base - 1, reason: 'base $base opens at base−1');
      expect(chins.last, 1);
      for (var i = 1; i < chins.length; i++) {
        expect(chins[i], chins[i - 1] - 1);
      }
    }
  });

  test('base 1 still yields a single rung of 1 (never empty)', () {
    final plan = builder.build(state: state(1), ownedEquipment: anchor.toSet());
    expect(plan.rungs.length, 1);
    expect(plan.rungs.single.chinups, 1);
  });

  test('estimate grows with the base and is informational only', () {
    final small = builder.estimateSeconds(3);
    final large = builder.estimateSeconds(10);
    expect(large, greaterThan(small));
    final plan =
        builder.build(state: state(10), ownedEquipment: anchor.toSet());
    // Estimate matches the actual opening rung (base − 1).
    expect(plan.estimatedSeconds, builder.estimateSeconds(9));
    expect(plan.notes, isEmpty); // no cap note anymore
  });

  test('assisted mode keeps identical math, different naming', () {
    final normal = builder.build(state: state(4), ownedEquipment: anchor.toSet());
    final assisted = builder.build(
        state: state(4, assisted: true), ownedEquipment: anchor.toSet());
    expect(assisted.rungs.length, normal.rungs.length);
    for (var i = 0; i < normal.rungs.length; i++) {
      expect(assisted.rungs[i].reps, normal.rungs[i].reps);
    }
    final chin = catalog.exercise('chinup');
    expect(chin.displayName(true), 'Assisted Chin-Ups');
  });

  test('missing anchor produces a helpful note instead of crashing', () {
    final plan = builder.build(state: state(5), ownedEquipment: <String>{});
    expect(plan.notes.any((n) => n.toLowerCase().contains('pull-up')), isTrue);
  });

  test('rings satisfy the anchor', () {
    final plan = builder.build(state: state(5), ownedEquipment: {'rings'});
    expect(plan.notes.where((n) => n.contains('Missing equipment')), isEmpty);
  });
}
