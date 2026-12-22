import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show MaterialPage;

import '../catalog/catalog_screen.dart';
import '../catalog/catalog_set.dart';
import '../catalog/section_screen.dart';
import '../home/home_screen.dart';
import '../sdk/recording.dart';
import '../settings/app_settings.dart';
import '../settings/settings_screen.dart';
import '../shop/shop_screen.dart';

/// The scheme of the links that open the app on a screen: `rrmobiledemo://material/catalog/TXT`.
const String linkScheme = 'rrmobiledemo';

/// The app's routes, one set for both widget sets. The first path segment is the set:
/// `/material/catalog/TXT`, `/cupertino/shop`. The same paths are URLs on the web.
GoRouter buildRouter(AppSettings settings, {String? initialLocation}) {
  final router = GoRouter(
    initialLocation: initialLocation ?? '/${settings.set.name}',
    redirect: (context, state) => _redirect(settings, state.uri),
    routes: <RouteBase>[
      GoRoute(
        path: '/:set',
        pageBuilder: (context, state) => _page(state, const HomeScreen()),
        routes: <RouteBase>[
          GoRoute(
            path: 'catalog',
            pageBuilder: (context, state) =>
                _page(state, const CatalogScreen()),
            routes: <RouteBase>[
              GoRoute(
                path: ':code',
                pageBuilder: (context, state) => _page(
                  state,
                  SectionScreen(code: state.pathParameters['code']!),
                ),
              ),
              GoRoute(
                path: ':code/:row',
                pageBuilder: (context, state) => _page(
                  state,
                  SectionScreen(
                    code: state.pathParameters['code']!,
                    row: state.pathParameters['row'],
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'demo/:id',
            pageBuilder: (context, state) =>
                _page(state, DemoScreen(id: state.pathParameters['id']!)),
          ),
          GoRoute(
            path: 'shop',
            pageBuilder: (context, state) => _page(state, const ShopScreen()),
          ),
          GoRoute(
            path: 'settings',
            pageBuilder: (context, state) =>
                _page(state, const SettingsScreen()),
          ),
        ],
      ),
    ],
  );
  void report() {
    final uri = router.routerDelegate.currentConfiguration.uri;
    Recording.instance.setScreenName(screenNameFor(uri));
  }

  router.routerDelegate.addListener(report);
  return router;
}

/// Sends a path with no set, and a link whose set is its host, to the full path, and makes
/// the app's root follow the set a path names.
String? _redirect(AppSettings settings, Uri uri) {
  if (uri.scheme == linkScheme && CatalogSet.named(uri.host) != null) {
    return '/${uri.host}${uri.path}';
  }
  final segments = uri.pathSegments;
  final set = CatalogSet.named(segments.isEmpty ? null : segments.first);
  if (set == null) {
    final rest = uri.path == '/' ? '' : uri.path;
    return '/${settings.set.name}${rest.startsWith('/') || rest.isEmpty ? rest : '/$rest'}';
  }
  if (set != settings.set) {
    // The root is being built now; it changes to the other set right after.
    scheduleMicrotask(() => settings.set = set);
  }
  return null;
}

/// A page of the set its path names: a MaterialPage or a CupertinoPage, each with its own
/// transition and back gesture.
Page<void> _page(GoRouterState state, Widget child) {
  final set =
      CatalogSet.named(state.pathParameters['set']) ?? CatalogSet.material;
  final name = screenNameFor(state.uri);
  return switch (set) {
    CatalogSet.material => MaterialPage<void>(
      key: state.pageKey,
      name: name,
      child: child,
    ),
    CatalogSet.cupertino => CupertinoPage<void>(
      key: state.pageKey,
      name: name,
      child: child,
    ),
  };
}

/// The screen name of a path, the same in both sets: `home`, `catalog`, `catalog/TXT`,
/// `catalog/SCR/SCR-01-list`, `shop/…`, `settings`.
String screenNameFor(Uri uri) {
  final segments = uri.pathSegments
      .where((segment) => segment.isNotEmpty)
      .toList();
  if (segments.isNotEmpty && CatalogSet.named(segments.first) != null) {
    segments.removeAt(0);
  }
  if (segments.isEmpty) {
    return 'home';
  }
  switch (segments.first) {
    case 'catalog':
      return segments.length == 1 ? 'catalog' : 'catalog/${segments[1]}';
    case 'demo':
      if (segments.length < 2) {
        return 'catalog';
      }
      final id = segments[1];
      final code = id.split('-').first;
      return 'catalog/$code/$id';
    default:
      return segments.join('/');
  }
}
