import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:endurotune/data/setup_repository.dart';
import 'package:endurotune/models/bike.dart';
import 'package:endurotune/models/setup_backup.dart';
import 'package:endurotune/models/setup_entry.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('exports only the selected data categories', () async {
    final repository = SetupRepository();
    await repository.saveBike(
      const Bike(id: 'bike-1', name: 'Enduro', brand: '', model: ''),
    );
    await repository.saveEntry(
      SetupEntry(
        id: 'entry-1',
        bikeId: 'bike-1',
        date: DateTime(2026, 3, 5),
        changes: const [],
        rating: 4,
      ),
    );

    final backup = SetupBackup.fromJsonString(
      await repository.exportBackup(includeBikes: true, includeEntries: false),
    );

    expect(backup.bikes, hasLength(1));
    expect(backup.entries, isNull);
  });

  test(
    'merges by identifier and leaves unselected categories unchanged',
    () async {
      final repository = SetupRepository();
      await repository.saveBike(
        const Bike(id: 'bike-1', name: 'Local', brand: '', model: ''),
      );
      await repository.saveBike(
        const Bike(id: 'bike-2', name: 'Second', brand: '', model: ''),
      );
      await repository.saveEntry(
        SetupEntry(
          id: 'entry-1',
          bikeId: 'bike-1',
          date: DateTime(2026, 3, 5),
          changes: const [],
          rating: 4,
        ),
      );
      final backup = SetupBackup(
        bikes: const [
          Bike(id: 'bike-1', name: 'Imported', brand: '', model: ''),
          Bike(id: 'bike-3', name: 'Third', brand: '', model: ''),
        ],
      );

      await repository.importBackup(
        backup: backup,
        importBikes: true,
        importEntries: false,
        merge: true,
      );

      final bikes = await repository.loadBikes();
      expect(bikes, hasLength(3));
      expect(bikes.first.name, 'Imported');
      expect((await repository.loadEntries()).single.id, 'entry-1');

      await repository.importBackup(
        backup: backup,
        importBikes: true,
        importEntries: false,
        merge: false,
      );
      expect(await repository.loadBikes(), hasLength(2));
      expect((await repository.loadEntries()).single.id, 'entry-1');
    },
  );
}
