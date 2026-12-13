class Bike {
  const Bike({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    this.components = const [],
  });

  final String id;
  final String name;
  final String brand;
  final String model;
  final List<BikeComponent> components;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'model': model,
    'components': components.map((component) => component.toJson()).toList(),
  };

  factory Bike.fromJson(Map<String, dynamic> json) => Bike(
    id: json['id'] as String,
    name: json['name'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    components: (json['components'] as List<dynamic>? ?? [])
        .map(
          (component) =>
              BikeComponent.fromJson(component as Map<String, dynamic>),
        )
        .toList(),
  );
}

class BikeComponent {
  const BikeComponent({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    required this.serialNumber,
    this.parameters = const [],
  });

  final String id;
  final String name;
  final String brand;
  final String model;
  final String serialNumber;
  final List<SetupParameter> parameters;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'model': model,
    'serialNumber': serialNumber,
    'parameters': parameters.map((parameter) => parameter.toJson()).toList(),
  };

  factory BikeComponent.fromJson(Map<String, dynamic> json) => BikeComponent(
    id: json['id'] as String,
    name: json['name'] as String,
    brand: json['brand'] as String? ?? '',
    model: json['model'] as String? ?? '',
    serialNumber: json['serialNumber'] as String? ?? '',
    parameters: (json['parameters'] as List<dynamic>? ?? [])
        .map(
          (parameter) =>
              SetupParameter.fromJson(parameter as Map<String, dynamic>),
        )
        .toList(),
  );
}

class SetupParameter {
  const SetupParameter({
    required this.id,
    required this.name,
    required this.unit,
  });

  final String id;
  final String name;
  final String unit;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'unit': unit};

  factory SetupParameter.fromJson(Map<String, dynamic> json) => SetupParameter(
    id: json['id'] as String,
    name: json['name'] as String,
    unit: json['unit'] as String? ?? '',
  );
}
