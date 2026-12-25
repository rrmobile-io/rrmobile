import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/environment.dart';
import 'package:rrmobile_upload/src/network.dart';
import 'package:rrmobile_upload/src/transport.dart';

/// What the uploader reads from the app and the device (specs/api/uploader.md, Recording
/// metadata, and specs/platforms/flutter.md, Uploader). Runs on the VM and in a browser.
void main() {
  testWidgets('the screen is the view in logical pixels, with its ratio', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final ScreenSize screen = FlutterEnvironment.screenOf(tester.view)!;
    expect(screen.width, 411);
    expect(screen.height, 914);
    expect(screen.devicePixelRatio, 2.625);
    expect(FlutterEnvironment(tester.platformDispatcher).screen(), isNotNull);
  });

  testWidgets('the language is the first locale as a tag', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('de', 'CH'),
      Locale('en'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    expect(FlutterEnvironment(tester.platformDispatcher).language(), 'de-CH');
  });

  test('the visitor stays the same', () {
    final FlutterEnvironment environment = FlutterEnvironment();
    final String visitor = environment.visitor();
    expect(visitor, isNotEmpty);
    expect(FlutterEnvironment().visitor(), visitor);
  });

  test('a time zone is read', () {
    expect(FlutterEnvironment().timeZone(), isNotEmpty);
  });

  test('a UUID is version 4, in lowercase with hyphens', () {
    final RegExp form = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final Set<String> made = <String>{
      for (int i = 0; i < 100; i++) randomUuid(),
    };
    expect(made, hasLength(100));
    expect(made, everyElement(matches(form)));
    expect(randomUuid(Random(1)), randomUuid(Random(1)));
  });

  test('the platform has a network', () {
    expect(createNetwork(), isA<Network>());
  });

  test('UTF-8 length is counted without encoding', () {
    expect(Outgoing('a').bytes, 1);
    expect(Outgoing('é').bytes, 2);
    expect(Outgoing('€').bytes, 3);
    expect(Outgoing('😀').bytes, 4);
    expect(Outgoing('{"t":"aé€😀"}').bytes, 18);
  });
}
