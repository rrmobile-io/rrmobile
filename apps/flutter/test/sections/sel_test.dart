import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  testSection(
    'SEL',
    material: <String>[
      'SEL-01',
      'SEL-02',
      'SEL-03',
      'SEL-04',
      'SEL-05',
      'SEL-06',
      'SEL-07',
      'SEL-08',
      'SEL-09',
      'SEL-10',
      'SEL-51',
      'SEL-F01',
    ],
    cupertino: <String>[
      'SEL-01',
      'SEL-02',
      'SEL-03',
      'SEL-04',
      'SEL-06',
      'SEL-51',
    ],
  );

  for (final set in CatalogSet.values) {
    testWidgets('SEL fits a 360 point phone, right to left, in ${set.label}', (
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
          initialLocation: '/${set.name}/catalog/SEL',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('SEL-51 opens its Cupertino picker from the row', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(set: CatalogSet.cupertino),
        initialLocation: '/cupertino/catalog/SEL/SEL-51',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byKey(const Key('SEL-51-row')));
    await tester.tap(find.byKey(const Key('SEL-51-row')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('SEL-51-wheel')), findsOneWidget);
    await tester.tap(find.byKey(const Key('SEL-51-done')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('SEL-51-wheel')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
