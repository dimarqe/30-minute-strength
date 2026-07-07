import 'package:flutter_test/flutter_test.dart';

import '_catalog_loader.dart';

void main() {
  final catalog = loadRealCatalog();

  test('the five ladder exercises parse in rung order', () {
    expect(catalog.exercises.map((e) => e.id).toList(),
        ['chinup', 'pushup', 'squat', 'crunch', 'burpee']);
  });

  test('multipliers match the spec: 1x chins, 2x pushups, 3x squats, 2x crunches, 1x burpees',
      () {
    final m = {for (final e in catalog.exercises) e.id: e.multiplier};
    expect(m, {'chinup': 1, 'pushup': 2, 'squat': 3, 'crunch': 2, 'burpee': 1});
  });

  test('chin-ups require an anchor and have an assisted variant', () {
    final chin = catalog.exercise('chinup');
    expect(chin.requiredEquipment, contains('pullup_anchor'));
    expect(chin.assistedName, isNotNull);
    expect(chin.displayName(true), chin.assistedName);
    expect(chin.displayName(false), chin.name);
  });

  test('rests: short between exercises, longer between rungs', () {
    expect(catalog.rests.shortSeconds, greaterThan(0));
    expect(catalog.rests.longSeconds, greaterThan(catalog.rests.shortSeconds));
  });

  test('progression config parses', () {
    expect(catalog.progression.successesToBump, 2);
    expect(catalog.progression.failuresToDrop, 2);
    expect(catalog.progression.autoBumpDays, 14);
    expect(catalog.progression.minBase, 1);
  });

  test('pull-up anchor is the mandatory equipment', () {
    final mandatory =
        catalog.equipmentCatalog.where((e) => e.mandatory).map((e) => e.id);
    expect(mandatory, ['pullup_bar']);
  });
}
