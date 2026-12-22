import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  testSection(
    'OVL',
    material: <String>[
      'OVL-01',
      'OVL-02',
      'OVL-03',
      'OVL-04',
      'OVL-05',
      'OVL-06',
      'OVL-07',
      'OVL-08',
      'OVL-09',
      'OVL-10',
      'OVL-11',
      'OVL-12',
      'OVL-13',
      'OVL-14',
      'OVL-51',
      'OVL-53',
      'OVL-F01',
      'OVL-F02',
    ],
    cupertino: <String>[
      'OVL-01',
      'OVL-02',
      'OVL-03',
      'OVL-04',
      'OVL-05',
      'OVL-06',
      'OVL-07',
      'OVL-08',
      'OVL-09',
      'OVL-10',
      'OVL-12',
      'OVL-13',
      'OVL-14',
      'OVL-51',
      'OVL-53',
      'OVL-F01',
    ],
  );

  // Each overlay opens from its button, shows a keyed part inside the navigator's Overlay,
  // and closes again. Under Cupertino, the open overlay holds no Material widget either.
  final cases = <_Case>[
    for (final set in CatalogSet.values) ...<_Case>[
      _Case(
        set,
        'OVL-01',
        'OVL-01-open',
        'OVL-01-dialog',
        tapKey('OVL-01-ok'),
        'Closed with: OK',
      ),
      if (set == CatalogSet.material)
        _Case(
          set,
          'OVL-02',
          'OVL-02-open',
          'OVL-02-dialog',
          tapKey('OVL-02-done'),
          'Closed with: Add',
        )
      else
        _Case(
          set,
          'OVL-02',
          'OVL-02-open',
          'OVL-02-full',
          tapKey('OVL-02-full-close'),
          'Closed with: Cancel',
        ),
      _Case(
        set,
        'OVL-02',
        'OVL-02-open-general',
        'OVL-02-general',
        tapKey('OVL-02-close'),
        'Closed with: Not now',
      ),
      _Case(
        set,
        'OVL-03',
        'OVL-03-open',
        'OVL-03-popup',
        tapKey('OVL-03-close'),
        'Close (OverlayPortal)',
      ),
      _Case(
        set,
        'OVL-03',
        'OVL-03-open-link',
        'OVL-03-popup-link',
        tapKey('OVL-03-close-link'),
        'Close (LayerLink)',
      ),
      _Case(
        set,
        'OVL-04',
        'OVL-04-open',
        'OVL-04-copy',
        tapKey('OVL-04-copy'),
        'Picked: Copy',
      ),
      _Case(set, 'OVL-05', 'OVL-05-open', 'OVL-05-on-sale', (tester) async {
        await tester.tap(find.byKey(const Key('OVL-05-on-sale')).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('OVL-05-open')));
      }, 'On sale: on'),
      _Case(
        set,
        'OVL-06',
        'OVL-06-open',
        'OVL-06-sheet',
        tapKey('OVL-06-close'),
        'Closed with: Close',
      ),
      _Case(
        set,
        'OVL-07',
        'OVL-07-open',
        'OVL-07-sheet',
        tapKey('OVL-07-close'),
        'closed with: Close',
      ),
      if (set == CatalogSet.material) ...<_Case>[
        _Case(
          set,
          'OVL-08',
          'OVL-08-open',
          'OVL-08-dialog',
          tapTextIn('OVL-08-dialog', 'Cancel'),
          'Closed with',
        ),
        _Case(
          set,
          'OVL-09',
          'OVL-09-open',
          'OVL-09-dialog',
          tapTextIn('OVL-09-dialog', 'Cancel'),
          'Closed with',
        ),
        _Case(set, 'OVL-11', 'OVL-11-open', 'OVL-11-rich-icon', (tester) async {
          m.Tooltip.dismissAllToolTips();
        }, 'last: rich'),
        _Case(
          set,
          'OVL-13',
          'OVL-13-open-floating',
          'OVL-13-snack',
          tapKey('OVL-13-action'),
          'Closed with: action',
        ),
        _Case(
          set,
          'OVL-F02',
          'OVL-F02-open',
          'OVL-F02-about',
          tapTextIn('OVL-F02-about', 'Close'),
          'Closed: the AboutDialog',
        ),
      ] else ...<_Case>[
        _Case(
          set,
          'OVL-08',
          'OVL-08-open',
          'OVL-08-popup',
          tapKey('OVL-08-done'),
          'Picked: 2026-12-23',
        ),
        _Case(
          set,
          'OVL-09',
          'OVL-09-open',
          'OVL-09-popup',
          tapKey('OVL-09-done'),
          'Picked: 09:30',
        ),
        _Case(
          set,
          'OVL-13',
          'OVL-13-open-action',
          'OVL-13-toast',
          tapKey('OVL-13-toast-action'),
          'Closed with: Undo',
        ),
      ],
      _Case(
        set,
        'OVL-10',
        'OVL-10-open',
        'OVL-10-popup',
        tapKey('OVL-10-done'),
        'Quantity: 3',
      ),
      _Case(set, 'OVL-12', 'OVL-12-open', 'OVL-12-tip', (tester) async {
        RawTooltip.dismissAllToolTips();
      }, 'Shown: 1'),
      _Case(
        set,
        'OVL-51',
        'OVL-51-open',
        'OVL-51-sheet',
        tapKey('OVL-51-cancel'),
        'Closed with: Cancel',
      ),
      _Case(
        set,
        'OVL-53',
        'OVL-53-open',
        'OVL-53-panel',
        tapKey('OVL-53-close'),
        'closed with: Close',
      ),
    ],
  ];

  for (final entry in cases) {
    testWidgets(
      '${entry.set.label}: ${entry.open} opens ${entry.part} and closes',
      (tester) async {
        await _open(tester, entry.set);
        final button = find.byKey(Key(entry.open), skipOffstage: false);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        // A Material menu can build an item twice, so at least one is enough.
        expect(find.byKey(Key(entry.part)), findsWidgets);
        if (entry.set == CatalogSet.cupertino) {
          _expectNoMaterial();
        }
        await entry.close(tester);
        await tester.pumpAndSettle();
        expect(find.byKey(Key(entry.part)), findsNothing);
        expect(_readout(tester, entry.row), contains(entry.result));
        await _closeApp(tester);
      },
    );
  }

  for (final set in CatalogSet.values) {
    testWidgets(
      '${set.label}: OVL-14 writes a failure to its readout when a plugin is missing',
      (tester) async {
        await _open(tester, set);
        final button = find.byKey(
          const Key('OVL-14-open-browser'),
          skipOffstage: false,
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        // The plugin call fails on a real event loop turn, which a fake clock does not run.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();
        expect(_readout(tester, 'OVL-14'), startsWith('Browser'));
        expect(_readout(tester, 'OVL-14'), isNot(contains('opening')));
        await _closeApp(tester);
      },
    );

    testWidgets(
      '${set.label}: OVL-F01 shows a toolbar with the app\'s own button',
      (tester) async {
        await _open(tester, set);
        final field = find.byKey(const Key('OVL-F01-own'), skipOffstage: false);
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.longPress(field);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('OVL-F01-toolbar')), findsOneWidget);
        if (set == CatalogSet.cupertino) {
          _expectNoMaterial();
        }
        await tester.tap(find.text('Count words'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('OVL-F01-toolbar')), findsNothing);
        expect(_readout(tester, 'OVL-F01'), 'Own button: 6 words');
        await _closeApp(tester);
      },
    );
  }
}

/// One overlay to open: the row, its button, a keyed part inside the overlay, how to close
/// it, and what the row's readout then says.
class _Case {
  const _Case(
    this.set,
    this.row,
    this.open,
    this.part,
    this.close,
    this.result,
  );

  final CatalogSet set;
  final String row;
  final String open;
  final String part;
  final Future<void> Function(WidgetTester tester) close;
  final String result;
}

Future<void> Function(WidgetTester) tapKey(String key) {
  return (tester) => tester.tap(find.byKey(Key(key)));
}

Future<void> Function(WidgetTester) tapTextIn(String key, String text) {
  return (tester) => tester.tap(
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text)),
  );
}

String _readout(WidgetTester tester, String row) {
  final text = tester.widget<Text>(
    find.descendant(
      of: find.byKey(Key('$row-result'), skipOffstage: false),
      matching: find.byType(Text),
    ),
  );
  return text.data ?? '';
}

/// Opens the OVL section on a phone-sized screen, as the harness does.
Future<void> _open(WidgetTester tester, CatalogSet set) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RRMobileDemoApp(
      key: UniqueKey(),
      settings: AppSettings.inMemory(set: set),
      initialLocation: '/${set.name}/catalog/OVL',
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

void _expectNoMaterial() {
  expect(find.byType(m.Material, skipOffstage: false), findsNothing);
  expect(find.byType(m.Theme, skipOffstage: false), findsNothing);
  expect(find.byType(m.Scaffold, skipOffstage: false), findsNothing);
}
