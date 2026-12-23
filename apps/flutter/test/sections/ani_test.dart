import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'ANI-01',
  'ANI-02',
  'ANI-03',
  'ANI-04',
  'ANI-05',
  'ANI-06',
  'ANI-07',
  'ANI-09',
  'ANI-10',
  'ANI-51',
  'ANI-F01',
];

Future<void> _openApp(WidgetTester tester, CatalogSet set, String path) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RRMobileDemoApp(
      key: UniqueKey(),
      settings: AppSettings.inMemory(set: set),
      initialLocation: path,
    ),
  );
  await tester.pump();
}

void main() {
  testSection('ANI', material: _rows, cupertino: _rows);

  // ANI-F01 exists to show a change that no rebuild announces, so its readout must say that
  // the boxes were not rebuilt while the drawing was repainted.
  testWidgets('ANI-F01 changes its boxes with no rebuild', (tester) async {
    await _openApp(tester, CatalogSet.material, '/material/catalog/ANI');
    final play = find.byKey(const Key('ANI-F01-play'), skipOffstage: false);
    await tester.ensureVisible(play);
    await tester.pump();
    await tester.tap(play);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final readout = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('ANI-F01-state')),
        matching: find.byType(Text),
      ),
    );
    expect(readout.data, startsWith('Last run: 0 rebuilds of the boxes'));
    expect(readout.data, isNot(contains(', 0 paints')));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // A photo flies to its own page, by the route of the set, and no Material widget is used
  // on the way under Cupertino.
  for (final set in CatalogSet.values) {
    testWidgets('ANI-07 opens a photo in ${set.label}', (tester) async {
      await _openApp(tester, set, '/${set.name}/demo/ANI-07-list');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('ANI-07-item-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      if (set == CatalogSet.cupertino) {
        expect(find.byType(m.Material, skipOffstage: false), findsNothing);
      }
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('ANI-07-detail')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  // ANI-10's slider slows the whole app, so it must be set back when the row goes away.
  testWidgets('ANI-10 sets timeDilation back when it is disposed', (
    tester,
  ) async {
    await _openApp(tester, CatalogSet.cupertino, '/cupertino/catalog/ANI');
    timeDilation = 4;
    await tester.pumpWidget(const SizedBox.shrink());
    expect(timeDilation, 1);
  });

  // The harness checks a 400-point screen left to right. The rows must also fit a 360-point
  // phone, right to left.
  for (final set in CatalogSet.values) {
    testWidgets('ANI fits 360 points, right to left, in ${set.label}', (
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
          initialLocation: '/${set.name}/catalog/ANI',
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
