import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shell/controls.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'GFX-01',
  'GFX-02',
  'GFX-03',
  'GFX-04',
  'GFX-05',
  'GFX-06',
  'GFX-07',
  'GFX-08',
  'GFX-09',
  'GFX-10',
  'GFX-11',
  'GFX-12',
  'GFX-51',
  'GFX-52',
  'GFX-53',
  'GFX-F01',
  'GFX-F02',
  'GFX-F03',
  'GFX-F04',
];

void main() {
  testSection('GFX', material: _rows, cupertino: _rows);

  // Every sample must fit a 360 point wide phone in both directions. Here no picture
  // arrives, as the test's own network answers every request with an error, so the
  // error paths run too.
  for (final set in CatalogSet.values) {
    for (final direction in <DirectionChoice>[
      DirectionChoice.ltr,
      DirectionChoice.rtl,
    ]) {
      testWidgets('GFX fits 360 points, ${set.label}, ${direction.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final settings = AppSettings.inMemory(set: set)..direction = direction;
        await tester.pumpWidget(
          RRMobileDemoApp(
            settings: settings,
            initialLocation: '/${set.name}/catalog/GFX',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);

        // Turn on what moves, and let it run a moment.
        for (final key in <String>[
          'GFX-51-run',
          'GFX-F02-play',
          'GFX-F03-switch',
        ]) {
          final finder = find.descendant(
            of: find.byKey(Key(key), skipOffstage: false),
            matching: find.byType(SetSwitch, skipOffstage: false),
          );
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
