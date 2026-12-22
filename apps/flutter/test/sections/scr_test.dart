import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  const shared = <String>[
    'SCR-01',
    'SCR-02',
    'SCR-03',
    'SCR-04',
    'SCR-05',
    'SCR-06',
    'SCR-07',
    'SCR-08',
    'SCR-09',
    'SCR-10',
    'SCR-11',
    'SCR-12',
    'SCR-13',
    'SCR-14',
    'SCR-15',
  ];
  const rest = <String>[
    'SCR-52',
    'SCR-53',
    'SCR-54',
    'SCR-F01',
    'SCR-F02',
    'SCR-F03',
    'SCR-F04',
    'SCR-F05',
    'SCR-F06',
    'SCR-F07',
  ];
  testSection(
    'SCR',
    material: <String>[...shared, ...rest],
    cupertino: <String>[...shared, 'SCR-51', ...rest],
  );

  for (final set in CatalogSet.values) {
    testWidgets('SCR lays out right to left in ${set.label}', (tester) async {
      final settings = AppSettings.inMemory(set: set)
        ..direction = DirectionChoice.rtl;
      await _open(tester, settings, '/${set.name}/catalog/SCR');
      expect(find.byKey(const Key('SCR-F07')), findsOneWidget);
      await _close(tester);
    });

    testWidgets('SCR-01 builds only some of its 1,000 rows in ${set.label}', (
      tester,
    ) async {
      await _open(
        tester,
        AppSettings.inMemory(set: set),
        '/${set.name}/demo/SCR-01-list',
      );
      expect(find.byKey(const Key('SCR-01-row-1')), findsOneWidget);
      expect(
        find.byKey(const Key('SCR-01-row-500'), skipOffstage: false),
        findsNothing,
      );
      expect(find.textContaining('Built: Row 1 to Row'), findsOneWidget);
      await _close(tester);
    });

    testWidgets('SCR-10 refreshes from its button in ${set.label}', (
      tester,
    ) async {
      await _open(
        tester,
        AppSettings.inMemory(set: set),
        '/${set.name}/demo/SCR-10-refresh',
      );
      await tester.tap(find.byKey(const Key('SCR-10-start')));
      // The Material indicator first moves into place, then refreshes for two seconds.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('New row 1'), findsOneWidget);
      await _close(tester);
    });
  }

  testWidgets('SCR-02 inserts a row', (tester) async {
    await _open(tester, AppSettings.inMemory(), '/material/catalog/SCR/SCR-02');
    await tester.ensureVisible(find.byKey(const Key('SCR-02-insert')));
    await tester.tap(find.byKey(const Key('SCR-02-insert')));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.byKey(const Key('SCR-02-item-5'), skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Last: inserted Item 5'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('SCR-F01 reports rows in the cache area', (tester) async {
    await _open(tester, AppSettings.inMemory(), '/material/catalog/SCR');
    expect(
      find.textContaining(
        'Built in the cache area, off screen: ',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Built in the cache area, off screen: none',
        skipOffstage: false,
      ),
      findsNothing,
    );
    await _close(tester);
  });
}

Future<void> _open(
  WidgetTester tester,
  AppSettings settings,
  String path,
) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RRMobileDemoApp(
      key: UniqueKey(),
      settings: settings,
      initialLocation: path,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}
