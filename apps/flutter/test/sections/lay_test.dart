import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'LAY-01',
  'LAY-02',
  'LAY-03',
  'LAY-04',
  'LAY-06',
  'LAY-07',
  'LAY-08',
  'LAY-09',
  'LAY-10',
  'LAY-11',
  'LAY-12',
  'LAY-13',
  'LAY-14',
  'LAY-F01',
  'LAY-F02',
  'LAY-F03',
];

void main() {
  testSection('LAY', material: _rows, cupertino: _rows);

  // The harness checks a 400-point screen left to right. The rows must also fit a 360-point
  // phone, right to left.
  for (final set in CatalogSet.values) {
    testWidgets('LAY fits 360 points, right to left, in ${set.label}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final settings = AppSettings.inMemory(set: set)
        ..direction = DirectionChoice.rtl;
      await tester.pumpWidget(
        RRMobileDemoApp(
          key: UniqueKey(),
          settings: settings,
          initialLocation: '/${set.name}/catalog/LAY',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
