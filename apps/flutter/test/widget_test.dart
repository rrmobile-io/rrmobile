import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialApp;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/sections.dart';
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
      'shop/details/7',
    );
  });
}
