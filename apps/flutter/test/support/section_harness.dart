import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/catalog/sections.dart';
import 'package:rrmobile_demo/catalog/sections/index.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

/// The checks every catalog section must pass, in both widget sets:
///
/// 1. The section's screen builds with no error.
/// 2. Every row of the set is on the screen, found by its key, and no other row is.
/// 3. Under the Cupertino root there is no Material widget.
/// 4. Every screen a row opens builds with no error.
///
/// [material] and [cupertino] are the row IDs each catalog must show, in order, as the catalog
/// list gives them.
void testSection(
  String code, {
  required List<String> material,
  required List<String> cupertino,
}) {
  final expected = <CatalogSet, List<String>>{
    CatalogSet.material: material,
    CatalogSet.cupertino: cupertino,
  };

  for (final set in CatalogSet.values) {
    group('$code in ${set.label}', () {
      testWidgets('shows its rows', (tester) async {
        await _open(tester, set, '/${set.name}/catalog/$code');
        final content = builtSections[code];
        expect(content, isNotNull, reason: '$code is not in builtSections');
        final ids = <String>[for (final row in content!.rowsIn(set)) row.id];
        expect(ids, expected[set]);
        for (final id in ids) {
          expect(
            find.byKey(Key(id), skipOffstage: false),
            findsOneWidget,
            reason: '$id is not on the screen',
          );
        }
        if (set == CatalogSet.cupertino) {
          _expectNoMaterial();
        }
        await _close(tester);
      });

      testWidgets('opens the screens of its rows', (tester) async {
        final demos =
            builtSections[code]?.demos ?? const <String, CatalogDemo>{};
        for (final id in demos.keys) {
          await _open(tester, set, '/${set.name}/demo/$id');
          expect(
            tester.takeException(),
            isNull,
            reason: 'The screen $id failed',
          );
          if (set == CatalogSet.cupertino) {
            _expectNoMaterial();
          }
          await _close(tester);
        }
      });
    });
  }
}

/// Opens the app on a path, on a phone-sized screen, and lets the first frames run. It does
/// not wait for animations to end: a section may hold one that never does.
Future<void> _open(WidgetTester tester, CatalogSet set, String path) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await HttpOverrides.runZoned(() async {
    await tester.pumpWidget(
      RRMobileDemoApp(
        key: UniqueKey(),
        settings: AppSettings.inMemory(set: set),
        initialLocation: path,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }, createHttpClient: (_) => _PictureHttpClient());
}

/// Takes the app off the screen, so timers and tickers of the section are disposed.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

void _expectNoMaterial() {
  expect(find.byType(m.Material, skipOffstage: false), findsNothing);
  expect(find.byType(m.Theme, skipOffstage: false), findsNothing);
  expect(find.byType(m.Scaffold, skipOffstage: false), findsNothing);
}

/// A 1 by 1 transparent PNG, which stands in for every network picture in a test.
final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _PictureHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PictureRequest();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _PictureRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PictureRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _PictureResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PictureResponse implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _pixel.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_pixel).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
