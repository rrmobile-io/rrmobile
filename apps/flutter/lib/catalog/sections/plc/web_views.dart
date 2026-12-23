import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as iaw;
import 'package:webview_flutter/webview_flutter.dart' as wv;

import '../../../sdk/markers.dart';
import '../../../theme/palette.dart';
import '../../demo_link.dart';
import '../../row.dart';

// Rows PLC-03 and PLC-10: web views, one with a page bundled with the app and one with a real
// website, from both web view packages, and the screen PLC-10 opens. Each package shows a web
// view only where an implementation of it is registered; elsewhere, and in tests, the row
// shows a note.

/// The real website of PLC-10.
const String website = 'https://www.rrmobile.io';

/// The origin the bundled page is given, so its links and frame have a base.
const String pageOrigin = 'https://appassets.rrmobile.local';

/// The two web view packages the app has, on purpose: the recorder must find a web view
/// whichever package made it.
enum WebPackage {
  webviewFlutter('webview_flutter'),
  inAppWebView('flutter_inappwebview');

  const WebPackage(this.label);

  final String label;

  /// Whether this platform has an implementation of the package.
  bool get available {
    try {
      return switch (this) {
        WebPackage.webviewFlutter => wv.WebViewPlatform.instance != null,
        WebPackage.inAppWebView => iaw.InAppWebViewPlatform.instance != null,
      };
    } on Object {
      return false;
    }
  }

  String get note =>
      '$label has no web view on $platformLabel, so there is none here.';
}

/// What a web view shows: a page given as HTML, or a URL.
@immutable
class WebSource {
  const WebSource.html(String this.html) : url = null;
  const WebSource.url(String this.url) : html = null;

  final String? html;
  final String? url;
}

/// The bundled page of PLC-03, in the theme in force, with its frame inlined as `srcdoc`, so
/// the page needs no server of its own.
Future<String> loadCatalogPage({required bool dark}) async {
  final theme = dark ? 'dark' : 'light';
  final page = await rootBundle.loadString(
    'assets/catalog/plc/catalog_page.html',
  );
  final frame = await rootBundle.loadString(
    'assets/catalog/plc/catalog_frame.html',
  );
  final inlined = const HtmlEscape(HtmlEscapeMode.attribute)
      .convert(frame.replaceAll('{{theme}}', theme));
  return page
      .replaceAll('{{theme}}', theme)
      .replaceFirst(
        RegExp(r'src="[^"]*catalog_frame\.html"'),
        'srcdoc="$inlined"',
      );
}

/// A web view of one package, in a box of a fixed height, with a line that says how far it
/// got with its page.
class PackageWebView extends StatefulWidget {
  const PackageWebView({
    super.key,
    required this.package,
    required this.source,
    this.height,
    this.showState = true,
  });

  final WebPackage package;
  final WebSource source;

  /// The height of the box, or null to fill the space it is given.
  final double? height;
  final bool showState;

  @override
  State<PackageWebView> createState() => _PackageWebViewState();
}

class _PackageWebViewState extends State<PackageWebView> {
  wv.WebViewController? _controller;
  String _state = 'loading';
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (!widget.package.available) {
      _problem = widget.package.note;
      return;
    }
    if (widget.package == WebPackage.webviewFlutter) {
      _setUpWebViewFlutter();
    }
  }

  void _setState(String state) {
    if (mounted) {
      setState(() => _state = state);
    }
  }

  void _setUpWebViewFlutter() {
    try {
      final controller = wv.WebViewController();
      _controller = controller;
      // Each call may be missing on a platform, so each failure is caught on its own.
      unawaited(
        _guard(
          () => controller.setJavaScriptMode(wv.JavaScriptMode.unrestricted),
        ),
      );
      unawaited(
        _guard(
          () => controller.setNavigationDelegate(
            wv.NavigationDelegate(
              onPageStarted: (_) => _setState('loading'),
              onPageFinished: (_) =>
                  _setState(_state.startsWith('failed') ? _state : 'loaded'),
              onWebResourceError: (error) {
                if (error.isForMainFrame ?? true) {
                  _setState('failed: ${error.description}');
                }
              },
            ),
          ),
        ),
      );
    } on Object catch (error) {
      _controller = null;
      _problem = 'The web view could not be made here: $error';
    }
  }

  iaw.InAppWebViewController? _inApp;
  bool _ready = false;
  bool _loaded = false;

  /// Loads the page once the recorder has the web view, so the page is recorded from its start.
  void _load() {
    if (!_ready || _loaded || !mounted) {
      return;
    }
    final html = widget.source.html;
    switch (widget.package) {
      case WebPackage.webviewFlutter:
        final controller = _controller;
        if (controller == null) {
          return;
        }
        _loaded = true;
        unawaited(
          _guard(
            () => html != null
                ? controller.loadHtmlString(html, baseUrl: '$pageOrigin/')
                : controller.loadRequest(Uri.parse(widget.source.url!)),
          ),
        );
      case WebPackage.inAppWebView:
        final controller = _inApp;
        if (controller == null) {
          return;
        }
        _loaded = true;
        unawaited(
          _guard(
            () => html != null
                ? controller.loadData(
                    data: html,
                    baseUrl: iaw.WebUri('$pageOrigin/'),
                  )
                : controller.loadUrl(
                    urlRequest: iaw.URLRequest(
                      url: iaw.WebUri(widget.source.url!),
                    ),
                  ),
          ),
        );
    }
  }

  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on Object catch (error) {
      _setState('failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    if (_problem != null) {
      return PlatformNote(_problem!);
    }
    // The pages are recorded from inside, on Android and iOS: the marker names the origins.
    final view = RRWebView(
      options: WebViewOptions(
        allowedOrigins: <String>[
          widget.source.html == null ? website : pageOrigin,
        ],
      ),
      onReady: () {
        _ready = true;
        _load();
      },
      child: switch (widget.package) {
        WebPackage.webviewFlutter => wv.WebViewWidget(controller: _controller!),
        WebPackage.inAppWebView => _inAppWebView(),
      },
    );
    final framed = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: palette.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: view,
      ),
    );
    final box = widget.height == null
        ? Expanded(child: framed)
        : SizedBox(height: widget.height, child: framed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: widget.height == null ? MainAxisSize.max : MainAxisSize.min,
      children: <Widget>[box, if (widget.showState) Readout('page: $_state')],
    );
  }

  Widget _inAppWebView() {
    return iaw.InAppWebView(
      onWebViewCreated: (controller) {
        _inApp = controller;
        _load();
      },
      onLoadStart: (controller, url) => _setState('loading'),
      onLoadStop: (controller, url) =>
          _setState(_state.startsWith('failed') ? _state : 'loaded'),
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame ?? true) {
          _setState('failed: ${error.description}');
        }
      },
    );
  }
}

/// A small web view for a page of HTML, from the first package this platform has.
class SmallWebView extends StatelessWidget {
  const SmallWebView({super.key, required this.html, required this.height});

  final String html;
  final double height;

  @override
  Widget build(BuildContext context) {
    for (final package in WebPackage.values) {
      if (package.available) {
        return PackageWebView(
          package: package,
          source: WebSource.html(html),
          height: height,
          showState: false,
        );
      }
    }
    return PlatformNote('There is no web view on $platformLabel.');
  }
}

/// PLC-03: the bundled page in each package's web view.
class Plc03 extends StatefulWidget {
  const Plc03({super.key});

  @override
  State<Plc03> createState() => _Plc03State();
}

class _Plc03State extends State<Plc03> {
  String? _page;
  bool? _dark;
  String? _problem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Palette.of(context).isDark;
    if (dark != _dark) {
      _dark = dark;
      _load(dark);
    }
  }

  Future<void> _load(bool dark) async {
    try {
      final page = await loadCatalogPage(dark: dark);
      if (mounted && dark == _dark) {
        setState(() => _page = page);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _problem = 'The bundled page could not be read: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_problem != null) {
      return PlatformNote(_problem!);
    }
    final page = _page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final package in WebPackage.values) ...<Widget>[
          Caption(
            package == WebPackage.webviewFlutter
                ? 'WebViewWidget, from webview_flutter'
                : 'InAppWebView, from flutter_inappwebview',
          ),
          if (!package.available)
            PlatformNote(package.note, key: Key('PLC-03-${package.label}'))
          else if (page == null)
            const Readout('page: reading the bundled file')
          else
            PackageWebView(
              // A new page, in the other theme, makes a new web view.
              key: Key('PLC-03-${package.label}-$_dark'),
              package: package,
              source: WebSource.html(page),
              height: 340,
            ),
        ],
      ],
    );
  }
}

/// PLC-10: a real website in the row, and a button that opens it on a screen of its own.
class Plc10 extends StatelessWidget {
  const Plc10({super.key});

  @override
  Widget build(BuildContext context) {
    final package = _firstPackage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (package == null)
          PlatformNote(
            'There is no web view on $platformLabel.',
            key: const Key('PLC-10-note'),
          )
        else ...<Widget>[
          Caption('From ${package.label}'),
          PackageWebView(
            key: const Key('PLC-10-inline'),
            package: package,
            source: const WebSource.url(website),
            height: 280,
          ),
        ],
        const SizedBox(height: 12),
        DemoButton(id: 'PLC-10-site', label: 'Open it on a screen of its own'),
      ],
    );
  }
}

WebPackage? _firstPackage() {
  for (final package in WebPackage.values) {
    if (package.available) {
      return package;
    }
  }
  return null;
}

/// The screen of PLC-10: the website over the whole screen under the bar.
class WebsiteScreen extends StatelessWidget {
  const WebsiteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final package = _firstPackage();
    if (package == null) {
      return Padding(
        key: const Key('PLC-10-site'),
        padding: const EdgeInsets.all(24),
        child: PlatformNote('There is no web view on $platformLabel.'),
      );
    }
    return PackageWebView(
      key: const Key('PLC-10-site'),
      package: package,
      source: const WebSource.url(website),
    );
  }
}
