class SetupChange {
  const SetupChange({
    required this.component,
    required this.parameter,
    required this.newValue,
    this.componentId,
    this.parameterId,
    this.previousValue = '',
    this.unit = '',
  });

  final String component;
  final String parameter;
  final String? componentId;
  final String? parameterId;
  final String previousValue;
  final String newValue;
  final String unit;

  Map<String, Object?> toJson() => {
    'component': component,
    'parameter': parameter,
    'componentId': componentId,
    'parameterId': parameterId,
    'previousValue': previousValue,
    'newValue': newValue,
    'unit': unit,
  };

  factory SetupChange.fromJson(Map<String, dynamic> json) => SetupChange(
    component: json['component'] as String,
    parameter: json['parameter'] as String,
    componentId: json['componentId'] as String?,
    parameterId: json['parameterId'] as String?,
    previousValue: json['previousValue'] as String? ?? '',
    newValue: json['newValue'] as String,
    unit: json['unit'] as String? ?? '',
  );
}

class SetupEntry {
  const SetupEntry({
    required this.id,
    required this.bikeId,
    required this.date,
    required this.changes,
    required this.rating,
    this.terrainType = '',
    this.location = '',
    this.notes = '',
  });

  final String id;
  final String bikeId;
  final DateTime date;
  final List<SetupChange> changes;
  final int rating;
  final String terrainType;
  final String location;
  final String notes;

  Map<String, Object?> toJson() => {
    'id': id,
    'bikeId': bikeId,
    'date': date.toIso8601String(),
    'changes': changes.map((change) => change.toJson()).toList(),
    'rating': rating,
    'terrainType': terrainType,
    'location': location,
    'notes': notes,
  };

  factory SetupEntry.fromJson(Map<String, dynamic> json) => SetupEntry(
    id: json['id'] as String,
    bikeId: json['bikeId'] as String,
    date: DateTime.parse(json['date'] as String),
    changes: (json['changes'] as List<dynamic>)
        .map((change) => SetupChange.fromJson(change as Map<String, dynamic>))
        .toList(),
    rating: (json['rating'] as num).toInt(),
    terrainType: json['terrainType'] as String? ?? '',
    location: json['location'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
  );
}
