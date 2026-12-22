import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// NAV-F02 to NAV-F04: what is around the app's screen and not drawn by Flutter: the status bar,
// the window's title, the system's menu bar and the browser's address bar.

bool get _isPhone =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

bool get _isMacOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

// ---------------------------------------------------------------------------------------------
// NAV-F02: The status bar and the window title

class NavF02 extends StatelessWidget {
  const NavF02({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DemoButton(id: 'NAV-F02-system', label: 'Open the status bar screen'),
        const SizedBox(height: 8),
        PlatformNote(
          _isPhone
              ? 'On $platformLabel the screen sets the status bar. The title it sets shows in '
                    'the app switcher on Android.'
              : 'There is no status bar on $platformLabel: the screen sets the title that '
                    '${kIsWeb ? 'the browser tab' : 'the window'} shows. Desktop windows may '
                    'keep their own title.',
        ),
      ],
    );
  }
}

enum _StyleWay { region, call }

/// NAV-F02-system: a screen of base widgets that sets the status bar's icons, the system's
/// bars, and the title. It puts them back as they were when it closes.
class NavF02System extends StatefulWidget {
  const NavF02System({super.key});

  @override
  State<NavF02System> createState() => _NavF02SystemState();
}

class _NavF02SystemState extends State<NavF02System> {
  bool _darkIcons = true;
  _StyleWay _way = _StyleWay.region;
  SystemUiMode _mode = SystemUiMode.edgeToEdge;
  String _title = 'Status bar';
  Color _titleColor = const Color(0xFF121212);

  static const Map<SystemUiMode, String> _modes = <SystemUiMode, String>{
    SystemUiMode.edgeToEdge: 'Edge',
    SystemUiMode.immersive: 'Immersive',
    SystemUiMode.immersiveSticky: 'Sticky',
    SystemUiMode.leanBack: 'Lean back',
  };

  SystemUiOverlayStyle get _style =>
      _darkIcons ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light;

  void _setMode(SystemUiMode mode) {
    setState(() => _mode = mode);
    SystemChrome.setEnabledSystemUIMode(mode);
  }

  void _setIcons(bool dark) {
    setState(() => _darkIcons = dark);
    if (_way == _StyleWay.call) {
      SystemChrome.setSystemUIOverlayStyle(_style);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _titleColor = Palette.of(context).primary.withValues(alpha: 1);
  }

  @override
  void dispose() {
    // Put back what the rest of the app expects.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(
        label: 'RRMobileDemo',
        primaryColor: _titleColor.toARGB32(),
      ),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The page's colors are the opposite of the icons', so the icons can be seen.
    final background = _darkIcons
        ? const Color(0xFFF3EEE7)
        : const Color(0xFF1A1917);
    final ink = _darkIcons ? const Color(0xFF121212) : const Color(0xFFF3EEE7);
    Widget page = ColoredBox(
      key: const Key('NAV-F02-page'),
      color: background,
      child: SafeArea(
        child: DefaultTextStyle.merge(
          style: TextStyle(color: ink),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Text(
                'Status bar and title',
                style: AppType.titleLarge.copyWith(color: ink),
              ),
              const SizedBox(height: 16),
              Text(
                'Status bar icons',
                style: AppType.labelLarge.copyWith(color: ink),
              ),
              const SizedBox(height: 6),
              SetChoice<bool>(
                key: const Key('NAV-F02-icons'),
                value: _darkIcons,
                options: const <bool, String>{true: 'Dark', false: 'Light'},
                onChanged: _setIcons,
              ),
              const SizedBox(height: 12),
              Text('Set with', style: AppType.labelLarge.copyWith(color: ink)),
              const SizedBox(height: 6),
              SetChoice<_StyleWay>(
                key: const Key('NAV-F02-way'),
                value: _way,
                options: const <_StyleWay, String>{
                  _StyleWay.region: 'AnnotatedRegion',
                  _StyleWay.call: 'A call',
                },
                onChanged: (way) {
                  setState(() => _way = way);
                  if (way == _StyleWay.call) {
                    SystemChrome.setSystemUIOverlayStyle(_style);
                  }
                },
              ),
              const SizedBox(height: 12),
              Text(
                'System bars',
                style: AppType.labelLarge.copyWith(color: ink),
              ),
              const SizedBox(height: 6),
              SetChoice<SystemUiMode>(
                key: const Key('NAV-F02-mode'),
                value: _mode,
                options: _modes,
                onChanged: _setMode,
              ),
              const SizedBox(height: 12),
              Text('Title', style: AppType.labelLarge.copyWith(color: ink)),
              const SizedBox(height: 6),
              SetChoice<String>(
                key: const Key('NAV-F02-title'),
                value: _title,
                options: const <String, String>{
                  'Status bar': 'Status bar',
                  'Orders (3)': 'Orders (3)',
                  'Checkout': 'Checkout',
                },
                onChanged: (title) => setState(() => _title = title),
              ),
              const SizedBox(height: 8),
              Text(
                'Icons: ${_darkIcons ? 'dark' : 'light'}, set with: '
                '${_way == _StyleWay.region ? 'AnnotatedRegion' : 'setSystemUIOverlayStyle'}, '
                'bars: ${_modes[_mode]}, title: $_title',
                key: const Key('NAV-F02-readout'),
                style: AppType.monospace.copyWith(color: ink),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SetButton(
                  key: const Key('NAV-F02-system-close'),
                  label: 'Close',
                  onPressed: () => closeDemo(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (_way == _StyleWay.region) {
      page = AnnotatedRegion<SystemUiOverlayStyle>(value: _style, child: page);
    }
    return Title(title: _title, color: _titleColor, child: page);
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-F03: Menu bars

/// A menu bar Flutter draws (Material only), and the system's menu bar on macOS.
class NavF03 extends StatefulWidget {
  const NavF03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<NavF03> createState() => _NavF03State();
}

class _NavF03State extends State<NavF03> {
  String _last = 'nothing yet';
  bool _system = false;

  void _pick(String item) => setState(() => _last = item);

  /// The shortcut key of the platform: Command on Apple systems, Control elsewhere.
  bool get _apple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  SingleActivator _key(LogicalKeyboardKey key) =>
      SingleActivator(key, meta: _apple, control: !_apple);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.set == CatalogSet.material) ...<Widget>[
          const Caption('MenuBar, drawn by Flutter, with shortcuts'),
          _menuBar(),
        ],
        const Caption('PlatformMenuBar, the system\'s menu bar'),
        if (_isMacOS) ...<Widget>[
          RowSwitch(
            key: const Key('NAV-F03-system'),
            label: 'Put the catalog\'s menus in the menu bar',
            value: _system,
            onChanged: (value) => setState(() => _system = value),
          ),
          if (_system)
            PlatformMenuBar(
              menus: <PlatformMenuItem>[
                const PlatformMenu(
                  label: 'RRMobileDemo',
                  menus: <PlatformMenuItem>[
                    PlatformProvidedMenuItem(
                      type: PlatformProvidedMenuItemType.about,
                    ),
                    PlatformProvidedMenuItem(
                      type: PlatformProvidedMenuItemType.quit,
                    ),
                  ],
                ),
                PlatformMenu(
                  label: 'Catalog',
                  menus: <PlatformMenuItem>[
                    PlatformMenuItem(
                      label: 'Say hello',
                      shortcut: _key(LogicalKeyboardKey.keyH),
                      onSelected: () => _pick('Say hello, from the menu bar'),
                    ),
                    PlatformMenuItem(
                      label: 'Count to three',
                      onSelected: () =>
                          _pick('Count to three, from the menu bar'),
                    ),
                  ],
                ),
              ],
              child: const SizedBox.shrink(),
            ),
        ] else
          PlatformNote(
            'The system\'s menu bar is on macOS only. On $platformLabel, PlatformMenuBar '
            'shows nothing.',
          ),
        Readout('Picked: $_last', key: const Key('NAV-F03-readout')),
      ],
    );
  }

  Widget _menuBar() {
    final shortcuts = <ShortcutActivator, VoidCallback>{
      _key(LogicalKeyboardKey.keyN): () => _pick('New'),
      _key(LogicalKeyboardKey.keyO): () => _pick('Open'),
      _key(LogicalKeyboardKey.keyZ): () => _pick('Undo'),
    };
    m.MenuItemButton item(String label, {SingleActivator? shortcut}) {
      return m.MenuItemButton(
        key: Key(
          'NAV-F03-${label.replaceAll('&', '').toLowerCase().replaceAll(' ', '-')}',
        ),
        shortcut: shortcut,
        onPressed: () => _pick(label.replaceAll('&', '')),
        child: m.MenuAcceleratorLabel(label),
      );
    }

    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        child: Row(
          children: <Widget>[
            Expanded(
              child: m.MenuBar(
                key: const Key('NAV-F03-menu-bar'),
                children: <Widget>[
                  m.SubmenuButton(
                    key: const Key('NAV-F03-file'),
                    menuChildren: <Widget>[
                      item('&New', shortcut: _key(LogicalKeyboardKey.keyN)),
                      item('&Open', shortcut: _key(LogicalKeyboardKey.keyO)),
                      m.SubmenuButton(
                        menuChildren: <Widget>[
                          item('Order 1042'),
                          item('Order 1043'),
                        ],
                        child: const m.MenuAcceleratorLabel('&Recent'),
                      ),
                    ],
                    child: const m.MenuAcceleratorLabel('&File'),
                  ),
                  m.SubmenuButton(
                    key: const Key('NAV-F03-edit'),
                    menuChildren: <Widget>[
                      item('&Undo', shortcut: _key(LogicalKeyboardKey.keyZ)),
                      item('&Copy'),
                      item('&Paste'),
                    ],
                    child: const m.MenuAcceleratorLabel('&Edit'),
                  ),
                  m.SubmenuButton(
                    key: const Key('NAV-F03-view'),
                    menuChildren: <Widget>[item('Zoom &in'), item('Zoom &out')],
                    child: const m.MenuAcceleratorLabel('&View'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-F04: The browser's address bar

/// The app's current path, which is the browser's address on the web.
class NavF04 extends StatelessWidget {
  const NavF04({super.key});

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Readout('Path: $path', key: const Key('NAV-F04-path')),
        const SizedBox(height: 8),
        DemoButton(
          id: 'NAV-F04-path',
          label: 'Open a page that changes the path',
        ),
        const SizedBox(height: 8),
        PlatformNote(
          kIsWeb
              ? 'The app uses paths with no #, and the browser\'s back and forward buttons '
                    'move through them.'
              : 'There is no address bar on $platformLabel. The paths still change, as the '
                    'line above shows.',
        ),
      ],
    );
  }
}

/// NAV-F04-path: a page of the app's router that pushes and replaces its own path.
class NavF04Path extends StatelessWidget {
  const NavF04Path({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final step = int.tryParse(uri.queryParameters['step'] ?? '') ?? 1;
    String next() => '/${set.name}/demo/NAV-F04-path?step=${step + 1}';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Readout('Path: $uri', key: const Key('NAV-F04-path-now')),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('NAV-F04-push'),
            label: 'Push step ${step + 1}',
            onPressed: () => context.push(next()),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('NAV-F04-replace'),
            label: 'Replace with step ${step + 1}',
            onPressed: () => context.replace(next()),
          ),
        ),
        const SizedBox(height: 12),
        PlatformNote(
          kIsWeb
              ? 'A push adds an entry to the browser\'s history and a replace does not: '
                    'the back button shows the difference.'
              : 'On the web this path is the address in the browser\'s bar.',
        ),
      ],
    );
  }
}
