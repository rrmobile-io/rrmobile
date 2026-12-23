import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/row.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  testSection(
    'PRG',
    material: <String>[
      'PRG-01',
      'PRG-02',
      'PRG-04',
      'PRG-51',
      'PRG-53',
      'PRG-F01',
    ],
    cupertino: <String>['PRG-01', 'PRG-02', 'PRG-51', 'PRG-53', 'PRG-F01'],
  );

  for (final set in CatalogSet.values) {
    for (final rtl in <bool>[false, true]) {
      final direction = rtl ? 'right to left' : 'left to right';
      testWidgets(
        'PRG in ${set.label} fits a 360 point phone, $direction, and runs and stops',
        (tester) async {
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            RRMobileDemoApp(
              key: UniqueKey(),
              settings: AppSettings.inMemory(set: set)
                ..direction = rtl ? DirectionChoice.rtl : DirectionChoice.ltr,
              initialLocation: '/${set.name}/catalog/PRG',
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull);

          // A still page: no frame is scheduled once the first frames are done.
          await tester.pump(const Duration(seconds: 2));
          expect(tester.binding.hasScheduledFrame, isFalse);

          final switches = find.byType(RowSwitch, skipOffstage: false);
          for (final element in switches.evaluate()) {
            (element.widget as RowSwitch).onChanged(true);
          }
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 700));
          }
          expect(tester.takeException(), isNull);
          expect(tester.binding.hasScheduledFrame, isTrue);

          for (final element in switches.evaluate()) {
            (element.widget as RowSwitch).onChanged(false);
          }
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          expect(tester.binding.hasScheduledFrame, isFalse);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }
}
