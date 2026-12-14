import 'dart:convert';

import 'bike.dart';
import 'setup_entry.dart';

class SetupBackup {
  const SetupBackup({this.bikes, this.entries});

  static const _format = 'endurotune_backup';
  static const _version = 1;

  final List<Bike>? bikes;
  final List<SetupEntry>? entries;

  factory SetupBackup.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != _format ||
        decoded['version'] != _version) {
      throw const FormatException('Fichier de sauvegarde EnduroTune invalide.');
    }

    final bikes = decoded.containsKey('bikes')
        ? _decodeList(
            decoded['bikes'],
            Bike.fromJson,
          )
        : null;
    final entries = decoded.containsKey('entries')
        ? _decodeList(
            decoded['entries'],
            SetupEntry.fromJson,
          )
        : null;
    if (bikes == null && entries == null) {
      throw const FormatException('Le fichier ne contient aucune donnée.');
    }
    return SetupBackup(bikes: bikes, entries: entries);
  }

  String toJsonString() => jsonEncode({
    'format': _format,
    'version': _version,
    if (bikes != null) 'bikes': bikes!.map((bike) => bike.toJson()).toList(),
    if (entries != null)
      'entries': entries!.map((entry) => entry.toJson()).toList(),
  });

  static List<T> _decodeList<T>(
    Object? value,
    T Function(Map<String, dynamic> item) decode,
  ) {
    if (value is! List) {
      throw const FormatException('Une section du fichier est invalide.');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Une donnée du fichier est invalide.');
      }
      return decode(item);
    }).toList();
  }
}
