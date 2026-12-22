import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shell/controls.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'THM-01',
  'THM-02',
  'THM-03',
  'THM-04',
  'THM-05',
  'THM-06',
  'THM-07',
  'THM-51',
  'THM-52',
  'THM-F01',
  'THM-F02',
  'THM-F03',
  'THM-F04',
  'THM-F05',
];

void main() {
  testSection('THM', material: _rows, cupertino: _rows);

  // Every sample must fit a 360 point wide phone in both directions, and the row's own
  // buttons change the app's settings at run time.
  for (final set in CatalogSet.values) {
    for (final direction in <DirectionChoice>[
      DirectionChoice.ltr,
      DirectionChoice.rtl,
    ]) {
      testWidgets('THM fits 360 points, ${set.label}, ${direction.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final settings = AppSettings.inMemory(set: set)..direction = direction;
        await tester.pumpWidget(
          RRMobileDemoApp(
            settings: settings,
            initialLocation: '/${set.name}/catalog/THM',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pump(const Duration(milliseconds: 300));
        }

        // The theme row switches the app to dark.
        await tap(
          find.byKey(const Key('THM-02-mode-dark'), skipOffstage: false),
        );
        expect(settings.theme, ThemeChoice.dark);

        // The text scale row sets 2x, then gives the scale back to the system.
        await tap(
          find.byKey(const Key('THM-03-scale-2x'), skipOffstage: false),
        );
        expect(settings.textScale, 2.0);
        expect(tester.takeException(), isNull);
        await tap(
          find.byKey(const Key('THM-03-scale-system'), skipOffstage: false),
        );
        expect(settings.textScale, isNull);

        // The development overlays that stay inside the row.
        for (final key in <String>[
          'THM-F03-banner',
          'THM-F03-semantics',
          'THM-F03-performance',
        ]) {
          await tap(
            find.descendant(
              of: find.byKey(Key(key), skipOffstage: false),
              matching: find.byType(SetSwitch, skipOffstage: false),
            ),
          );
        }
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
