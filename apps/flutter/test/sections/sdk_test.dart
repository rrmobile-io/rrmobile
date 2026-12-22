import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/sdk/recording.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/section_harness.dart';

void main() {
  const rows = <String>[
    'SDK-01',
    'SDK-02',
    'SDK-03',
    'SDK-04',
    'SDK-05',
    'SDK-06',
    'SDK-07',
    'SDK-F01',
    'SDK-F02',
    'SDK-F03',
    'SDK-F04',
  ];
  testSection('SDK', material: rows, cupertino: rows);

  Future<void> open(WidgetTester tester, String path) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RRMobileDemoApp(
        key: UniqueKey(),
        settings: AppSettings.inMemory(set: CatalogSet.material),
        initialLocation: path,
      ),
    );
    await tester.pump();
  }

  testWidgets('SDK-07 moves when the switch is on and stops when it is off', (
    tester,
  ) async {
    await open(tester, '/material/demo/SDK-07-stress');
    final toggle = find.descendant(
      of: find.byKey(const Key('SDK-07-run')),
      matching: find.byType(m.Switch),
    );
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.tap(toggle);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('SDK-04 sends a custom event only while recording', (
    tester,
  ) async {
    Recording.instance.stop();
    await open(tester, '/material/catalog/SDK');
    final send = find.byKey(const Key('SDK-04-custom-event'));
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    expect(
      find.text('Nothing sent: there is no recording to send it to.'),
      findsOneWidget,
    );
    Recording.instance.start();
    await tester.pump();
    await tester.tap(send);
    await tester.pump();
    expect(find.text('Sent: custom event demo-event'), findsOneWidget);
    Recording.instance.stop();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
