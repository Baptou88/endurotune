import 'package:flutter_test/flutter_test.dart';

import 'package:endurotune/models/setup_entry.dart';

void main() {
  test('setup entry preserves date, opinion, and multiple changes in JSON', () {
    final entry = SetupEntry(
      id: 'entry-1',
      bikeId: 'bike-1',
      date: DateTime(2026, 3, 5),
      rating: 4,
      terrainType: 'Racines et rochers',
      location: 'Mont Sainte-Anne',
      notes: 'Plus de maintien dans les virages.',
      changes: const [
        SetupChange(
          component: 'Fourche',
          componentId: 'fork-1',
          parameter: 'Pression',
          parameterId: 'pressure-1',
          newValue: '78',
          unit: 'psi',
        ),
        SetupChange(
          component: 'Pneu arrière',
          parameter: 'Pression',
          newValue: '22',
          unit: 'psi',
        ),
      ],
    );

    final restored = SetupEntry.fromJson(entry.toJson());

    expect(restored.id, entry.id);
    expect(restored.bikeId, entry.bikeId);
    expect(restored.date, entry.date);
    expect(restored.rating, 4);
    expect(restored.terrainType, entry.terrainType);
    expect(restored.location, entry.location);
    expect(restored.notes, entry.notes);
    expect(restored.changes, hasLength(2));
    expect(restored.changes.first.componentId, 'fork-1');
    expect(restored.changes.first.parameterId, 'pressure-1');
    expect(restored.changes.last.newValue, '22');
  });

  test('reads setup entries saved before components had identifiers', () {
    final legacy = SetupEntry.fromJson({
      'id': 'legacy-entry',
      'bikeId': 'bike-1',
      'date': '2026-03-05T00:00:00.000',
      'rating': 4,
      'changes': [
        {
          'component': 'Fourche',
          'parameter': 'SAG',
          'previousValue': '25',
          'newValue': '28',
          'unit': '%',
        },
      ],
    });

    expect(legacy.changes.single.componentId, isNull);
    expect(legacy.changes.single.parameterId, isNull);
    expect(legacy.changes.single.previousValue, '25');
    expect(legacy.changes.single.newValue, '28');
    expect(legacy.terrainType, isEmpty);
    expect(legacy.location, isEmpty);
  });
}
