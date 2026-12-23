import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart' as wv;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/size_guide_html.dart';
import '../shop_routes.dart';

/// The size guide: the page that ships with the app, in a web view from `webview_flutter`,
/// on a screen that opens over the product details as a full-screen dialog. JavaScript is
/// off; the page has none. Its screen name is the details screen's.
///
/// Where no web view is registered (Linux, Windows, the web, a test), or the page cannot be
/// loaded, a plain box says so in a sentence. The page loads again when the theme changes, as
/// in the iOS app.
///
/// Its parts are keyed as in the other apps: `SHP-07-size-guide` (the content),
/// `SHP-07-size-guide-web` (the web view) and `SHP-07-size-guide-close`.
class SizeGuideScreen extends StatelessWidget {
  const SizeGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final close = ShopBarButton(
      key: const Key('SHP-07-size-guide-close'),
      icon: ShopIcons.close.of(set),
      label: 'Close',
      onPressed: () => closeShopScreen(context),
    );
    return ShopPage(
      key: const Key('SHP-07'),
      keyPrefix: 'SHP-07',
      title: 'Size guide',
      // Material puts the close button where the back button goes, as a full-screen dialog
      // does; iOS puts it at the end of the bar.
      leading: switch (set) {
        CatalogSet.material => close,
        CatalogSet.cupertino => const SizedBox.shrink(),
      },
      actions: <Widget>[
        if (set == CatalogSet.cupertino) close,
        const ShopSettingsButton(),
      ],
      body: const KeyedSubtree(
        key: Key('SHP-07-size-guide'),
        child: _SizeGuideWebView(),
      ),
    );
  }
}

class _SizeGuideWebView extends StatefulWidget {
  const _SizeGuideWebView();

  @override
  State<_SizeGuideWebView> createState() => _SizeGuideWebViewState();
}

class _SizeGuideWebViewState extends State<_SizeGuideWebView> {
  wv.WebViewController? _controller;
  String? _problem;
  bool? _loadedDark;

  /// Whether this platform has a web view of webview_flutter.
  static bool get _available {
    try {
      return wv.WebViewPlatform.instance != null;
    } on Object {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    if (!_available) {
      _problem = 'The size guide needs a web view, which this platform lacks.';
      return;
    }
    try {
      final controller = wv.WebViewController();
      _controller = controller;
      // Each call may be missing on a platform, so each failure is caught on its own.
      unawaited(
        _guard(() => controller.setJavaScriptMode(wv.JavaScriptMode.disabled)),
      );
      unawaited(
        _guard(() => controller.setBackgroundColor(const Color(0x00000000))),
      );
    } on Object {
      _controller = null;
      _problem = 'The size guide could not be shown here.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Palette.of(context).isDark;
    if (_controller != null && dark != _loadedDark) {
      _loadedDark = dark;
      unawaited(_load(dark));
    }
  }

  Future<void> _load(bool dark) async {
    final String html;
    try {
      html = await loadSizeGuideHtml(dark: dark);
    } on Object {
      _fail();
      return;
    }
    await _guard(() => _controller!.loadHtmlString(html));
  }

  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      _fail();
    }
  }

  void _fail() {
    if (mounted) {
      setState(() => _problem = 'The size guide could not be shown here.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = _controller;
    if (_problem != null || controller == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _problem ?? 'The size guide could not be shown here.',
                key: const Key('SHP-07-size-guide-note'),
                textAlign: TextAlign.center,
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return wv.WebViewWidget(
      key: const Key('SHP-07-size-guide-web'),
      controller: controller,
    );
  }
}
