import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/sections/inp/fields.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'INP-01',
  'INP-02',
  'INP-03',
  'INP-04',
  'INP-05',
  'INP-06',
  'INP-07',
  'INP-08',
  'INP-09',
  'INP-10',
  'INP-11',
  'INP-12',
  'INP-13',
  'INP-14',
  'INP-51',
  'INP-52',
  'INP-53',
  'INP-F01',
  'INP-F02',
  'INP-F03',
  'INP-F04',
];

void main() {
  testSection('INP', material: _rows, cupertino: _rows);

  test('INP-03 shapes a phone number as it is typed', () {
    final formatter = PhoneNumberFormatter();
    final value = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '55501234567'),
    );
    expect(value.text, '555 012 3456');
  });

  for (final set in CatalogSet.values) {
    testWidgets('INP fits a 360 point phone, right to left, in ${set.label}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final settings = AppSettings.inMemory(set: set)
        ..direction = DirectionChoice.rtl;
      await tester.pumpWidget(
        RRMobileDemoApp(
          settings: settings,
          initialLocation: '/${set.name}/catalog/INP',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('INP-F04'), skipOffstage: false),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
