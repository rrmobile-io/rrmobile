import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

const List<String> _rows = <String>[
  'GES-01',
  'GES-02',
  'GES-03',
  'GES-04',
  'GES-05',
  'GES-06',
  'GES-07',
  'GES-08',
  'GES-09',
  'GES-10',
  'GES-11',
  'GES-51',
  'GES-52',
  'GES-F01',
];

void main() {
  testSection('GES', material: _rows, cupertino: _rows);

  for (final set in CatalogSet.values) {
    group('GES in ${set.label}, by hand', () {
      testWidgets('GES-01 counts a tap and its position', (tester) async {
        await _open(tester, set);
        await _show(tester, 'GES-01-detector');
        await tester.tap(find.byKey(const Key('GES-01-detector')));
        await tester.pumpAndSettle();
        expect(
          _readout(tester, 'GES-01-result'),
          startsWith('Taps: 1, last: GestureDetector at ('),
        );
        await _closeApp(tester);
      });

      testWidgets('GES-04 drags the box and says where it ended', (
        tester,
      ) async {
        await _open(tester, set);
        await _show(tester, 'GES-04-block');
        await tester.drag(
          find.byKey(const Key('GES-04-block')),
          const Offset(60, 30),
        );
        await tester.pumpAndSettle();
        expect(
          _readout(tester, 'GES-04-result'),
          isNot(startsWith('Box at (16, 16)')),
        );
        expect(
          _readout(tester, 'GES-04-velocity'),
          startsWith('Last: pan ended at'),
        );
        await _closeApp(tester);
      });

      testWidgets('GES-08 drops a chip into the bag', (tester) async {
        await _open(tester, set);
        await _show(tester, 'GES-08-shelf');
        final chip = tester.getCenter(
          find.byKey(const Key('GES-08-chip-socks')),
        );
        final bag = tester.getCenter(find.byKey(const Key('GES-08-bag')));
        final gesture = await tester.startGesture(chip);
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.moveTo(Offset.lerp(chip, bag, 0.5)!);
        await tester.pump();
        expect(find.byKey(const Key('GES-08-feedback')), findsOneWidget);
        await gesture.moveTo(bag);
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(_readout(tester, 'GES-08-result'), startsWith('Bag: Socks;'));
        await _closeApp(tester);
      });

      testWidgets('GES-11 opens a page and closes it', (tester) async {
        await _open(tester, set);
        await _show(tester, 'GES-11-open');
        await tester.tap(find.byKey(const Key('GES-11-open')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('GES-11-page')), findsOneWidget);
        await tester.tap(find.byKey(const Key('GES-11-close')));
        await tester.pumpAndSettle();
        expect(
          _readout(tester, 'GES-11-result'),
          'Page closed with: the Close button',
        );
        await _closeApp(tester);
      });

      testWidgets('GES-52 tells who got the pointer', (tester) async {
        await _open(tester, set);
        await _show(tester, 'GES-52-front-child');
        await tester.tap(find.byKey(const Key('GES-52-front-child')));
        await tester.pumpAndSettle();
        expect(_readout(tester, 'GES-52-result'), 'Got the pointer: front box');
        await _closeApp(tester);
      });
    });
  }
}

Future<void> _show(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key), skipOffstage: false));
  await tester.pumpAndSettle();
}

String _readout(WidgetTester tester, String key) {
  final text = tester.widget<Text>(
    find.descendant(
      of: find.byKey(Key(key), skipOffstage: false),
      matching: find.byType(Text),
    ),
  );
  return text.data ?? '';
}

/// Opens the GES section on a phone-sized screen, as the harness does.
Future<void> _open(WidgetTester tester, CatalogSet set) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RRMobileDemoApp(
      key: UniqueKey(),
      settings: AppSettings.inMemory(set: set),
      initialLocation: '/${set.name}/catalog/GES',
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}
