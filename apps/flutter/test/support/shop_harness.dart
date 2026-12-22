import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/app.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/sdk/recording.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/components/shop_toast.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';
import 'package:rrmobile_demo/theme/palette.dart';
import 'package:rrmobile_demo/theme/themes.dart';

/// The app, opened on a shop screen for a test, and what the test needs to look at it.
class ShopHarness {
  ShopHarness._(this.tester, this.set);

  final WidgetTester tester;
  final CatalogSet set;

  /// The shop's state, the one the app made.
  ShopState get state =>
      tester.widget<ShopScope>(find.byType(ShopScope)).notifier!;

  GoRouter get router =>
      GoRouter.of(tester.element(find.byType(Navigator).first));

  /// The location in front, pushed screens included, such as `/material/shop/home`.
  String get location => router.state.uri.toString();

  /// The screen name the app last gave the SDK.
  String get screenName => Recording.instance.screenName;

  /// Goes to a path of the set, such as `shop/bag`, as a link would, and lets it settle.
  Future<void> go(String path) async {
    await HttpOverrides.runZoned(() async {
      router.go('/${set.name}/$path');
      await settle();
    }, createHttpClient: (_) => _PictureHttpClient());
  }

  /// Lets the frames run for a while. It does not wait for animations to end: a screen may
  /// hold one that never does.
  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Takes the app off the screen, so its timers and tickers are disposed.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
  }
}

/// Opens the app on a phone-sized screen at the shop path [path] of [set], such as
/// `shop/details/7`, with every network picture answered by a one-pixel PNG.
///
/// With [session] none the path opens as a link does: a path past the login makes a guest.
/// With guest or signed in, the app opens on its home screen, the session is set, and then
/// the path opens.
Future<ShopHarness> openShop(
  WidgetTester tester,
  CatalogSet set,
  String path, {
  ShopSession session = ShopSession.none,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final harness = ShopHarness._(tester, set);
  await HttpOverrides.runZoned(() async {
    await tester.pumpWidget(
      RRMobileDemoApp(
        key: UniqueKey(),
        settings: AppSettings.inMemory(set: set),
        initialLocation: session == ShopSession.none
            ? '/${set.name}/$path'
            : '/${set.name}',
      ),
    );
    await harness.settle();
    if (session != ShopSession.none) {
      harness.state.enter(signedIn: session == ShopSession.signedIn);
      await harness.go(path);
    }
  }, createHttpClient: (_) => _PictureHttpClient());
  return harness;
}

/// Pumps one widget, such as a shop component, under the root of [set] with the scopes the
/// shop needs (settings, palette, shop state, the toast host a route gives) and no router, on
/// a phone-sized screen. For a component's own test; a screen is opened with [openShop].
/// Returns the shop state.
Future<ShopState> pumpShopWidget(
  WidgetTester tester,
  CatalogSet set,
  Widget child, {
  ShopState? state,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final shop = state ?? ShopState();
  const palette = Palette.light;
  await HttpOverrides.runZoned(() async {
    await tester.pumpWidget(
      SettingsScope(
        settings: AppSettings.inMemory(set: set),
        child: ShopScope(
          state: shop,
          child: PaletteScope(
            palette: palette,
            child: switch (set) {
              CatalogSet.material => m.MaterialApp(
                key: UniqueKey(),
                theme: materialTheme(palette),
                home: ShopToastHost(child: child),
              ),
              CatalogSet.cupertino => c.CupertinoApp(
                key: UniqueKey(),
                theme: cupertinoTheme(palette),
                home: ShopToastHost(child: child),
              ),
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }, createHttpClient: (_) => _PictureHttpClient());
  return shop;
}

/// Checks that the tree holds no Material widget, as it must under the Cupertino root.
void expectNoMaterial() {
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
