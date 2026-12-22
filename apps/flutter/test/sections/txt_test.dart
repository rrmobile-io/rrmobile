import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/row.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'TXT-01',
  'TXT-02',
  'TXT-03',
  'TXT-04',
  'TXT-05',
  'TXT-06',
  'TXT-07',
  'TXT-08',
  'TXT-09',
  'TXT-10',
  'TXT-11',
  'TXT-12',
  'TXT-51',
  'TXT-53',
  'TXT-55',
  'TXT-56',
  'TXT-F01',
  'TXT-F02',
  'TXT-F03',
  'TXT-F04',
];

/// Opens the section on a 360 point wide phone, in one layout direction.
Future<AppSettings> _openNarrow(
  WidgetTester tester,
  CatalogSet set, {
  required bool rtl,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final settings = AppSettings.inMemory(set: set)
    ..direction = rtl ? DirectionChoice.rtl : DirectionChoice.ltr;
  await tester.pumpWidget(
    RRMobileDemoApp(
      key: UniqueKey(),
      settings: settings,
      initialLocation: '/${set.name}/catalog/TXT',
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return settings;
}

void main() {
  testSection('TXT', material: _rows, cupertino: _rows);

  for (final set in CatalogSet.values) {
    for (final rtl in <bool>[false, true]) {
      final direction = rtl ? 'right to left' : 'left to right';
      testWidgets(
        'TXT in ${set.label} fits a 360 point phone, $direction, with every switch on',
        (tester) async {
          await _openNarrow(tester, set, rtl: rtl);
          expect(tester.takeException(), isNull);
          // A still page: no frame is scheduled once the first frames are done.
          await tester.pump(const Duration(seconds: 2));
          expect(tester.binding.hasScheduledFrame, isFalse);
          for (final element
              in find.byType(RowSwitch, skipOffstage: false).evaluate()) {
            (element.widget as RowSwitch).onChanged(true);
          }
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 700));
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }

    testWidgets(
      'TXT-56 in ${set.label} keeps its count when the direction changes',
      (tester) async {
        final settings = await _openNarrow(tester, set, rtl: false);
        final more = find.byKey(const Key('TXT-56-more'), skipOffstage: false);
        await tester.ensureVisible(more);
        await tester.pump();
        await tester.tap(more);
        await tester.pump();
        expect(find.text('Count: 2', skipOffstage: false), findsOneWidget);
        expect(
          find.text('2 items in your bag', skipOffstage: false),
          findsOneWidget,
        );
        settings.direction = DirectionChoice.rtl;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Count: 2', skipOffstage: false), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );
  }
}
