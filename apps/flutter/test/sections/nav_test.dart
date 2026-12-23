import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/sections/nav.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  testSection(
    'NAV',
    material: <String>[
      'NAV-01',
      'NAV-02',
      'NAV-03',
      'NAV-04',
      'NAV-05',
      'NAV-06',
      'NAV-07',
      'NAV-08',
      'NAV-09',
      'NAV-10',
      'NAV-12',
      'NAV-13',
      'NAV-14',
      'NAV-17',
      'NAV-18',
      'NAV-19',
      'NAV-20',
      'NAV-21',
      'NAV-F01',
      'NAV-F02',
      'NAV-F03',
      'NAV-F04',
    ],
    cupertino: <String>[
      'NAV-01',
      'NAV-02',
      'NAV-03',
      'NAV-04',
      'NAV-05',
      'NAV-06',
      'NAV-17',
      'NAV-18',
      'NAV-19',
      'NAV-20',
      'NAV-21',
      'NAV-F01',
      'NAV-F02',
      'NAV-F03',
      'NAV-F04',
    ],
  );

  /// Opens the app on a path on a 360 point wide phone, in one layout direction.
  Future<void> open(
    WidgetTester tester,
    CatalogSet set,
    String path, {
    bool rtl = false,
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
        initialLocation: '/${set.name}$path',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final set in CatalogSet.values) {
    for (final rtl in <bool>[false, true]) {
      final direction = rtl ? 'right to left' : 'left to right';
      testWidgets('NAV in ${set.label} fits a 360 point phone, $direction', (
        tester,
      ) async {
        await open(tester, set, '/catalog/NAV', rtl: rtl);
        expect(tester.takeException(), isNull);
        await close(tester);
        for (final id in navSection.demos.keys) {
          await open(tester, set, '/demo/$id', rtl: rtl);
          expect(tester.takeException(), isNull, reason: id);
          await close(tester);
        }
      });
    }

    testWidgets('NAV-19 in ${set.label}: push, replace, pop to the first', (
      tester,
    ) async {
      await open(tester, set, '/demo/NAV-19-stack');
      expect(find.text('Page 1'), findsWidgets);
      await tester.tap(find.byKey(const Key('NAV-19-push')));
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsWidgets);
      await tester.tap(find.byKey(const Key('NAV-19-push')).last);
      await tester.pumpAndSettle();
      expect(find.text('Page 3'), findsWidgets);
      await tester.tap(find.byKey(const Key('NAV-19-replace')).last);
      await tester.pumpAndSettle();
      expect(find.text('Page 3, a replacement'), findsOneWidget);
      await tester.tap(find.byKey(const Key('NAV-19-pop-to-first')).last);
      await tester.pumpAndSettle();
      expect(find.text('Page 1'), findsWidgets);
      expect(find.text('Page 2'), findsNothing);
      await close(tester);
    });

    testWidgets('NAV-06 in ${set.label}: a tab keeps its stack', (
      tester,
    ) async {
      await open(tester, set, '/demo/NAV-06-tabs');
      await tester.tap(find.text('Item 1').first);
      await tester.pumpAndSettle();
      expect(find.text('Tab: Home, depth: 2'), findsOneWidget);
      await tester.tap(find.byKey(const Key('NAV-06-inbox')));
      await tester.pumpAndSettle();
      expect(find.text('Tab: Inbox, depth: 1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('NAV-06-home')));
      await tester.pumpAndSettle();
      expect(find.text('Tab: Home, depth: 2'), findsOneWidget);
      await close(tester);
    });
  }

  testWidgets('NAV-17 picks its form by width', (tester) async {
    await open(tester, CatalogSet.material, '/demo/NAV-17-adaptive');
    expect(find.byKey(const Key('NAV-17-bar')), findsOneWidget);
    expect(find.byKey(const Key('NAV-17-rail')), findsNothing);
    await close(tester);
  });
}
