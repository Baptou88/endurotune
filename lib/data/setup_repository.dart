import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bike.dart';
import '../models/setup_backup.dart';
import '../models/setup_entry.dart';

class SetupRepository {
  static const _bikesKey = 'endurotune.bikes.v1';
  static const _entriesKey = 'endurotune.entries.v1';

  Future<List<Bike>> loadBikes() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_bikesKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((item) => Bike.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<SetupEntry>> loadEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_entriesKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((item) => SetupEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveBike(Bike bike) async {
    final bikes = await loadBikes();
    final preferences = await SharedPreferences.getInstance();
    final updated = [...bikes, bike];
    final saved = await preferences.setString(
      _bikesKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('Impossible d’enregistrer le vélo.');
  }

  Future<void> updateBike(Bike bike) async {
    final bikes = await loadBikes();
    final index = bikes.indexWhere((item) => item.id == bike.id);
    if (index == -1) {
      throw StateError('Le vélo à modifier est introuvable.');
    }

    final updated = [...bikes]..[index] = bike;
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _bikesKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('Impossible de modifier le vélo.');
  }

  Future<void> saveEntry(SetupEntry entry) async {
    final entries = await loadEntries();
    final preferences = await SharedPreferences.getInstance();
    final updated = [...entries, entry];
    final saved = await preferences.setString(
      _entriesKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('Impossible d’enregistrer le réglage.');
  }

  Future<void> updateEntry(SetupEntry entry) async {
    final entries = await loadEntries();
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) {
      throw StateError('Le réglage à modifier est introuvable.');
    }

    final updated = [...entries]..[index] = entry;
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _entriesKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('Impossible de modifier le réglage.');
  }

  Future<String> exportBackup({
    required bool includeBikes,
    required bool includeEntries,
  }) async {
    if (!includeBikes && !includeEntries) {
      throw ArgumentError('Sélectionne au moins une catégorie à exporter.');
    }

    return SetupBackup(
      bikes: includeBikes ? await loadBikes() : null,
      entries: includeEntries ? await loadEntries() : null,
    ).toJsonString();
  }

  Future<void> importBackup({
    required SetupBackup backup,
    required bool importBikes,
    required bool importEntries,
    required bool merge,
  }) async {
    if (!importBikes && !importEntries) {
      throw ArgumentError('Sélectionne au moins une catégorie à importer.');
    }
    if (importBikes && backup.bikes == null ||
        importEntries && backup.entries == null) {
      throw ArgumentError('Le fichier ne contient pas les catégories choisies.');
    }

    final preferences = await SharedPreferences.getInstance();
    if (importBikes) {
      final importedBikes = backup.bikes!;
      final bikes = merge
          ? _mergeById(await loadBikes(), importedBikes, (bike) => bike.id)
          : importedBikes;
      final saved = await preferences.setString(
        _bikesKey,
        jsonEncode(bikes.map((bike) => bike.toJson()).toList()),
      );
      if (!saved) throw StateError('Impossible d’importer les vélos.');
    }

    if (importEntries) {
      final importedEntries = backup.entries!;
      final entries = merge
          ? _mergeById(
              await loadEntries(),
              importedEntries,
              (entry) => entry.id,
            )
          : importedEntries;
      final saved = await preferences.setString(
        _entriesKey,
        jsonEncode(entries.map((entry) => entry.toJson()).toList()),
      );
      if (!saved) throw StateError('Impossible d’importer l’historique.');
    }
  }

  List<T> _mergeById<T>(
    List<T> existing,
    List<T> imported,
    String Function(T item) idFor,
  ) {
    final merged = {for (final item in existing) idFor(item): item};
    for (final item in imported) {
      merged[idFor(item)] = item;
    }
    return merged.values.toList();
  }
}
