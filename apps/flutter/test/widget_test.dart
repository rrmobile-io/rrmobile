import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialApp;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/demo_link.dart';
import 'package:rrmobile_demo/catalog/section_screen.dart';
import 'package:rrmobile_demo/catalog/sections.dart';
import 'package:rrmobile_demo/home/home_screen.dart';
import 'package:rrmobile_demo/navigation/router.dart';
import 'package:rrmobile_demo/sdk/recording.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

void main() {
  testWidgets('the Material root shows home', (tester) async {
    await tester.pumpWidget(RRMobileDemoApp(settings: AppSettings.inMemory()));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Flutter,\nMaterial.'), findsOneWidget);
  });

  testWidgets('the Cupertino root holds no Material widget', (tester) async {
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(set: CatalogSet.cupertino),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoApp), findsOneWidget);
    expect(find.byType(MaterialApp), findsNothing);
    expect(find.byType(Material), findsNothing);
    expect(find.text('Flutter,\nCupertino.'), findsOneWidget);
  });

  testWidgets('a path opens the catalog with its sixteen sections', (
    tester,
  ) async {
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(),
        initialLocation: '/material/catalog',
      ),
    );
    await tester.pumpAndSettle();
    for (final section in catalogSections) {
      expect(
        find.byKey(Key('CATALOG-${section.code}'), skipOffstage: false),
        findsOneWidget,
      );
    }
    expect(Recording.instance.screenName, 'catalog');
  });

  testWidgets('a screen pushed over another reports its own name', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(),
        initialLocation: '/material/catalog/LAY',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Recording.instance.screenName, 'catalog/LAY');
    final context = tester.element(find.byKey(const Key('SECTION-LAY')));
    openDemo(context, 'LAY-13-edge');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Recording.instance.screenName, 'catalog/LAY/LAY-13-edge');
    Navigator.of(tester.element(find.byType(DemoScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Recording.instance.screenName, 'catalog/LAY');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'the direction and the text scale of the settings reach the screens',
    (tester) async {
      for (final set in CatalogSet.values) {
        final settings = AppSettings.inMemory(set: set)
          ..direction = DirectionChoice.rtl
          ..textScale = 1.3;
        await tester.pumpWidget(RRMobileDemoApp(settings: settings));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(HomeScreen));
        expect(Directionality.of(context), TextDirection.rtl, reason: set.name);
        expect(
          MediaQuery.textScalerOf(context).scale(10),
          13,
          reason: set.name,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('a path that names the other set changes the root', (
    tester,
  ) async {
    final settings = AppSettings.inMemory();
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: settings,
        initialLocation: '/cupertino/settings',
      ),
    );
    await tester.pumpAndSettle();
    expect(settings.set, CatalogSet.cupertino);
    expect(find.byType(CupertinoApp), findsOneWidget);
    expect(find.byKey(const Key('SETTINGS')), findsOneWidget);
  });

  test('screen names are the same in both sets', () {
    expect(screenNameFor(Uri.parse('/material')), 'home');
    expect(screenNameFor(Uri.parse('/cupertino/catalog/TXT')), 'catalog/TXT');
    expect(
      screenNameFor(Uri.parse('/material/catalog/TXT/TXT-04')),
      'catalog/TXT',
    );
    expect(
      screenNameFor(Uri.parse('/material/demo/SCR-01-list')),
      'catalog/SCR/SCR-01-list',
    );
    expect(
      screenNameFor(Uri.parse('/cupertino/shop/details/7')),
      'shop/details',
    );
  });
}
