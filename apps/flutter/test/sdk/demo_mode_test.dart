import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoApp;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show AlertDialog, Material, MaterialApp;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/sdk/demo_mode.dart';
import 'package:rrmobile_demo/sdk/recording.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

const String token = '0123456789abcdef0123456789abcdef';

void main() {
  setUp(DemoMode.instance.reset);
  tearDown(DemoMode.instance.reset);

  group('a token', () {
    test('is 32 lowercase hex characters', () {
      expect(DemoMode.tokenOf(token), token);
    });

    test('is nothing else', () {
      expect(DemoMode.tokenOf(null), isNull);
      expect(DemoMode.tokenOf(42), isNull);
      expect(DemoMode.tokenOf(''), isNull);
      expect(DemoMode.tokenOf(token.toUpperCase()), isNull);
      expect(DemoMode.tokenOf(token.substring(1)), isNull);
      expect(DemoMode.tokenOf('${token}0'), isNull);
      expect(DemoMode.tokenOf(' $token'), isNull);
      expect(DemoMode.tokenOf('${token.substring(1)}g'), isNull);
    });

    test('is read from a web address fragment', () {
      expect(DemoMode.tokenInFragment('rrmobileDemo=$token'), token);
      expect(DemoMode.tokenInFragment('other=1&rrmobileDemo=$token'), token);
    });

    test('is not read from a fragment without one', () {
      expect(DemoMode.tokenInFragment(''), isNull);
      expect(DemoMode.tokenInFragment(token), isNull);
      expect(DemoMode.tokenInFragment('rrmobileDemo=nope'), isNull);
      expect(DemoMode.tokenInFragment('xrrmobileDemo=$token'), isNull);
    });
  });

  group('the shop a demo opens', () {
    test('is Material on Android and on the web', () {
      expect(
        DemoMode.setFor(TargetPlatform.android, web: false),
        CatalogSet.material,
      );
      expect(
        DemoMode.setFor(TargetPlatform.android, web: true),
        CatalogSet.material,
      );
      // A browser on an iPhone still gets the web's shop.
      expect(
        DemoMode.setFor(TargetPlatform.iOS, web: true),
        CatalogSet.material,
      );
    });

    test('is Cupertino on iOS', () {
      expect(
        DemoMode.setFor(TargetPlatform.iOS, web: false),
        CatalogSet.cupertino,
      );
    });
  });

  group('the length of a demo', () {
    test('is 30 seconds on a phone and 2 minutes on the web', () {
      expect(DemoMode.secondsFor(web: false), 30);
      expect(DemoMode.secondsFor(web: true), 120);
      // These tests run on this machine, not in a browser.
      expect(DemoMode.seconds, DemoMode.phoneSeconds);
    });
  });

  testWidgets('a demo stops the recording after its time and says so', (
    tester,
  ) async {
    final recording = Recording.instance..start();
    final demo = DemoMode.instance..begin(token);
    expect(demo.active, isTrue);
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(),
        initialLocation: '/material/shop',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(recording.screenName, startsWith('shop/'));

    await tester.pump(const Duration(seconds: DemoMode.seconds - 1));
    expect(demo.ended, isFalse);
    expect(recording.phase, RecordingPhase.recording);
    expect(find.byKey(const Key('demo-ended-dialog')), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(demo.ended, isTrue);
    expect(recording.phase, RecordingPhase.stopped);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text("Time's up"), findsOneWidget);
    expect(find.text('Your replay is on www.rrmobile.io.'), findsOneWidget);

    // The visitor can go on using the app.
    await tester.tap(find.byKey(const Key('demo-ended-ok')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demo-ended-dialog')), findsNothing);
  });

  testWidgets('under the Cupertino root the notice is Cupertino\'s', (
    tester,
  ) async {
    Recording.instance.start();
    DemoMode.instance.begin(token);
    await tester.pumpWidget(
      RRMobileDemoApp(
        settings: AppSettings.inMemory(set: CatalogSet.cupertino),
        initialLocation: '/cupertino/shop',
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: DemoMode.seconds));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoApp), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.byType(Material), findsNothing);
  });

  testWidgets('the token is not in the log the app shows', (tester) async {
    DemoMode.instance.begin(token);
    expect(
      Recording.instance.recent.where((line) => line.contains(token)),
      isEmpty,
    );
    DemoMode.instance.reset();
  });

  testWidgets('a second token in one launch is ignored', (tester) async {
    final demo = DemoMode.instance..begin(token);
    final before = Recording.instance.recent.length;
    demo.begin('f' * 32);
    expect(Recording.instance.recent.length, before);
    demo.reset();
  });
}
