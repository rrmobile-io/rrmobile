import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoApp, GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart'
    show GlobalMaterialLocalizations, MaterialApp, ThemeMode;

import 'catalog/catalog_set.dart';
import 'navigation/router.dart';
import 'sdk/demo_mode.dart';
import 'settings/app_settings.dart';
import 'shell/demo_notice.dart';
import 'shell/legacy_bridge.dart';
import 'shop/data/shop_state.dart';
import 'theme/palette.dart';
import 'theme/themes.dart';

/// The app's root. It is a MaterialApp or a CupertinoApp, as the settings say, never both:
/// under the Cupertino root there is no Material widget anywhere, so the recorder meets
/// Cupertino as an app made only with it would show it.
class RRMobileDemoApp extends StatefulWidget {
  const RRMobileDemoApp({
    super.key,
    required this.settings,
    this.initialLocation,
  });

  final AppSettings settings;

  /// The path to open on, or null for the home of the set in the settings.
  final String? initialLocation;

  @override
  State<RRMobileDemoApp> createState() => _RRMobileDemoAppState();
}

/// The languages the app can show the widgets' own words in. Its own words are English only;
/// the catalog rows about language set a language for one sample.
const List<Locale> supportedLocales = <Locale>[
  Locale('en'),
  Locale('ar'),
  Locale('de'),
  Locale('ja'),
];

class _RRMobileDemoAppState extends State<RRMobileDemoApp> {
  late final GoRouter _router = buildRouter(
    widget.settings,
    initialLocation: widget.initialLocation,
  );

  /// The shop's state: one for the app, in memory only. It sits above both roots, so the
  /// shop's routes, screens, sheets and dialogs all reach it, and it outlives a change of set.
  final ShopState _shop = ShopState();

  bool _saidDemoEnded = false;

  @override
  void initState() {
    super.initState();
    DemoMode.instance.addListener(_demoChanged);
  }

  @override
  void dispose() {
    DemoMode.instance.removeListener(_demoChanged);
    _router.dispose();
    _shop.dispose();
    super.dispose();
  }

  /// When a demo's time is up, says so once, over whatever screen is in front.
  void _demoChanged() {
    if (!DemoMode.instance.ended || _saidDemoEnded) {
      return;
    }
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (context == null) {
      return;
    }
    _saidDemoEnded = true;
    unawaited(showDemoEnded(context, widget.settings.set));
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final dark = switch (settings.theme) {
          ThemeChoice.light => false,
          ThemeChoice.dark => true,
          ThemeChoice.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final palette = dark ? Palette.dark : Palette.light;
        final Widget app = switch (settings.set) {
          CatalogSet.material => MaterialApp.router(
            key: const ValueKey<CatalogSet>(CatalogSet.material),
            title: 'RRMobileDemo',
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
            theme: materialTheme(palette),
            themeMode: ThemeMode.light,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: supportedLocales,
            builder: _withSettings,
          ),
          CatalogSet.cupertino => CupertinoApp.router(
            key: const ValueKey<CatalogSet>(CatalogSet.cupertino),
            title: 'RRMobileDemo',
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
            theme: cupertinoTheme(palette),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: supportedLocales,
            builder: _withSettings,
          ),
        };
        return SettingsScope(
          settings: settings,
          child: ShopScope(
            state: _shop,
            child: PaletteScope(palette: palette, child: app),
          ),
        );
      },
    );
  }

  /// Puts the text scale and the layout direction of the settings over the app's screens.
  Widget _withSettings(BuildContext context, Widget? child) {
    final settings = widget.settings;
    Widget result = child ?? const SizedBox.shrink();
    final direction = switch (settings.direction) {
      DirectionChoice.system => null,
      DirectionChoice.ltr => TextDirection.ltr,
      DirectionChoice.rtl => TextDirection.rtl,
    };
    if (direction != null) {
      result = Directionality(textDirection: direction, child: result);
    }
    final scale = settings.textScale;
    if (scale != null) {
      result = MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: result,
      );
    }
    // The bridge goes outside: it brings a Localizations of its own, which sets the direction
    // from the language, and the direction of the settings has to win over that.
    return LegacyBridge(set: settings.set, child: result);
  }
}
