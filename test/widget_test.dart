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

    await tester.tap(find.byTooltip('Activer le thème sombre'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.byTooltip('Activer le thème clair'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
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
    await tester.tap(find.text('Vélos'));
    await tester.pumpAndSettle();

    expect(find.text('Mon Enduro V2'), findsOneWidget);
    expect(find.textContaining('SAG'), findsOneWidget);
    expect(find.textContaining('Rebond'), findsOneWidget);
    expect(find.textContaining('28 %'), findsOneWidget);
    expect(find.textContaining('5 clics'), findsOneWidget);
    expect(find.textContaining('SN456'), findsOneWidget);
  });
}
