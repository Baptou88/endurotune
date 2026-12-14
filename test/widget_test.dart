import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:endurotune/main.dart';

void main() {
  testWidgets('displays the empty journal state', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    expect(find.text('Mon journal'), findsOneWidget);
    expect(find.text('Aucun réglage enregistré'), findsOneWidget);
    expect(find.text('Ajouter un vélo'), findsOneWidget);
  });

  testWidgets('switches between light and dark themes', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    expect(find.byTooltip('Activer le thème sombre'), findsNothing);
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets('settings page lets the user choose backup categories', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter une configuration'), findsOneWidget);
    expect(find.text('Importer une configuration'), findsOneWidget);

    await tester.tap(find.text('Exporter une configuration'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).at(0))
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1))
          .value,
      isTrue,
    );

    await tester.tap(find.text('Historique des réglages'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1))
          .value,
      isFalse,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
  });

  testWidgets('opens setup form when component identifiers are duplicated', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'endurotune.bikes.v1': jsonEncode([
        {
          'id': 'bike-1',
          'name': 'Enduro',
          'brand': '',
          'model': '',
          'components': [
            {
              'id': 'duplicate-id',
              'name': 'Fourche',
              'brand': '',
              'model': '',
              'serialNumber': '',
              'parameters': [
                {'id': 'duplicate-id', 'name': 'SAG', 'unit': '%'},
                {'id': 'duplicate-id', 'name': 'Rebond', 'unit': 'clics'},
              ],
            },
          ],
        },
      ]),
      'endurotune.entries.v1': '[]',
    });
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nouveau réglage'));
    await tester.pumpAndSettle();

    expect(find.text('SAG (%)'), findsOneWidget);
  });

  testWidgets('opens a parameter history filtered by bike and parameter', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'endurotune.bikes.v1': jsonEncode([
        {
          'id': 'bike-1',
          'name': 'Enduro',
          'brand': '',
          'model': '',
          'components': [
            {
              'id': 'fork-1',
              'name': 'Fourche',
              'brand': '',
              'model': '',
              'serialNumber': '',
              'parameters': [
                {'id': 'sag-1', 'name': 'SAG', 'unit': '%'},
                {'id': 'rebound-1', 'name': 'Rebond', 'unit': 'clics'},
              ],
            },
          ],
        },
      ]),
      'endurotune.entries.v1': jsonEncode([
        {
          'id': 'entry-old',
          'bikeId': 'bike-1',
          'date': '2026-03-05T00:00:00.000',
          'changes': [
            {
              'component': 'Fourche',
              'componentId': 'fork-1',
              'parameter': 'SAG',
              'parameterId': 'sag-1',
              'newValue': '28',
              'unit': '%',
            },
            {
              'component': 'Fourche',
              'componentId': 'fork-1',
              'parameter': 'Rebond',
              'parameterId': 'rebound-1',
              'newValue': '5',
              'unit': 'clics',
            },
          ],
          'rating': 3,
        },
        {
          'id': 'entry-new',
          'bikeId': 'bike-1',
          'date': '2026-03-10T00:00:00.000',
          'changes': [
            {
              'component': 'Fourche',
              'componentId': 'fork-1',
              'parameter': 'SAG',
              'parameterId': 'sag-1',
              'newValue': '30',
              'unit': '%',
            },
          ],
          'rating': 4,
        },
      ]),
    });
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Vélos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAG'));
    await tester.pumpAndSettle();

    expect(find.text('Historique du paramètre'), findsOneWidget);
    expect(find.text('Enduro · Fourche · SAG'), findsOneWidget);
    expect(find.text('10/03/2026'), findsOneWidget);
    expect(find.text('05/03/2026'), findsOneWidget);
    expect(find.text('30 %'), findsOneWidget);
    expect(find.text('28 %'), findsOneWidget);
    expect(find.text('5 clics'), findsNothing);
  });

  testWidgets('records a dated adjustment for a bike', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const EnduroTuneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter un vélo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Mon Enduro');
    await tester.enterText(find.byType(TextFormField).at(1), 'Commencal');
    await tester.enterText(find.byType(TextFormField).at(2), 'Meta V5');
    await tester.tap(find.text('Ajouter un composant'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ajouter un paramètre'));
    await tester.tap(find.text('Ajouter un paramètre'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ajouter un paramètre'));
    await tester.tap(find.text('Ajouter un paramètre'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(3), 'Fourche');
    await tester.enterText(find.byType(TextFormField).at(4), 'RockShox');
    await tester.enterText(find.byType(TextFormField).at(5), 'ZEB');
    await tester.enterText(find.byType(TextFormField).at(6), 'SN123');
    await tester.enterText(find.byType(TextFormField).at(7), 'SAG');
    await tester.enterText(find.byType(TextFormField).at(8), '%');
    await tester.enterText(find.byType(TextFormField).at(9), 'Rebond');
    await tester.enterText(find.byType(TextFormField).at(10), 'clics');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nouveau réglage'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '28');
    await tester.ensureVisible(find.text('Ajouter une modification'));
    await tester.tap(find.text('Ajouter une modification'));
    await tester.pumpAndSettle();
    final secondParameterDropdown = find
        .byType(DropdownButtonFormField<int>)
        .at(4);
    await tester.ensureVisible(secondParameterDropdown);
    await tester.tap(secondParameterDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rebond (clics)').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), '5');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final editButton = find.byTooltip('Modifier le réglage');
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(find.text('Modifier le réglage'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '30');
    await tester.enterText(find.byType(TextFormField).at(1), '6');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'Racines et rochers',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'Mont Sainte-Anne',
    );
    await tester.enterText(
      find.byType(TextFormField).at(4),
      'Réglage testé après la sortie',
    );
    await tester.tap(find.text('Enregistrer les modifications'));
    await tester.pumpAndSettle();
    expect(find.textContaining('30 %'), findsOneWidget);
    expect(find.textContaining('6 clics'), findsOneWidget);
    expect(find.text('Terrain : Racines et rochers'), findsOneWidget);
    expect(find.text('Lieu : Mont Sainte-Anne'), findsOneWidget);
    expect(find.text('Réglage testé après la sortie'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    final savedEntries = jsonDecode(
      preferences.getString('endurotune.entries.v1')!,
    ) as List<dynamic>;
    expect(savedEntries, hasLength(1));
    expect((savedEntries.single as Map)['changes'], hasLength(2));
    expect((savedEntries.single as Map)['terrainType'], 'Racines et rochers');
    expect((savedEntries.single as Map)['location'], 'Mont Sainte-Anne');

    await tester.tap(find.text('Vélos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Modifier Mon Enduro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Mon Enduro V2');
    await tester.enterText(find.byType(TextFormField).at(6), 'SN456');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(EnduroTuneApp(key: UniqueKey()));
    await tester.pumpAndSettle();
    expect(find.text('Terrain : Racines et rochers'), findsOneWidget);
    expect(find.text('Lieu : Mont Sainte-Anne'), findsOneWidget);
    await tester.tap(find.text('Vélos'));
    await tester.pumpAndSettle();

    expect(find.text('Mon Enduro V2'), findsOneWidget);
    expect(find.textContaining('SAG'), findsOneWidget);
    expect(find.textContaining('Rebond'), findsOneWidget);
    expect(find.textContaining('30 %'), findsOneWidget);
    expect(find.textContaining('6 clics'), findsOneWidget);
    expect(find.textContaining('SN456'), findsOneWidget);
  });
}
