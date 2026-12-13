import 'package:flutter_test/flutter_test.dart';

import 'package:endurotune/models/bike.dart';

void main() {
  test('bike stores component serial numbers and dynamic parameter units', () {
    const bike = Bike(
      id: 'bike-1',
      name: 'Enduro',
      brand: 'Commencal',
      model: 'Meta',
      components: [
        BikeComponent(
          id: 'fork-1',
          name: 'Fourche',
          brand: 'RockShox',
          model: 'ZEB',
          serialNumber: 'SN123',
          parameters: [SetupParameter(id: 'sag-1', name: 'SAG', unit: '%')],
        ),
      ],
    );

    final restored = Bike.fromJson(bike.toJson());
    final component = restored.components.single;

    expect(component.serialNumber, 'SN123');
    expect(component.parameters.single.name, 'SAG');
    expect(component.parameters.single.unit, '%');
  });

  test('loads bikes saved before component details were added', () {
    final bike = Bike.fromJson({
      'id': 'bike-1',
      'name': 'Enduro',
      'brand': 'Commencal',
      'model': 'Meta',
    });

    expect(bike.components, isEmpty);
  });
}
