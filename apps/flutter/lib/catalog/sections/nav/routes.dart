import 'package:animations/animations.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../shell/page_frame.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// NAV-19, NAV-20 and NAV-F01: moving between screens. The screens that hold a stack of pages
// build a navigator of their own inside the screen; they add no route to the app's router.

/// A page route of the set: MaterialPageRoute or CupertinoPageRoute.
PageRoute<T> setRoute<T>(
  CatalogSet set,
  WidgetBuilder builder, {
  bool fullscreenDialog = false,
}) {
  return switch (set) {
    CatalogSet.material => m.MaterialPageRoute<T>(
      builder: builder,
      fullscreenDialog: fullscreenDialog,
    ),
    CatalogSet.cupertino => c.CupertinoPageRoute<T>(
      builder: builder,
      fullscreenDialog: fullscreenDialog,
    ),
  };
}

/// A bar and a body, in the widgets of the set, for the pages of a navigator inside a screen.
Widget _page({
  required CatalogSet set,
  required String title,
  required Widget body,
  Widget? leading,
}) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(leading: leading, title: Text(title)),
      body: body,
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        leading: leading,
        middle: Text(title),
      ),
      child: SafeArea(child: body),
    ),
  };
}

/// A column of buttons with some room between them.
Widget _buttons(List<Widget> children) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (final child in children) ...<Widget>[
        child,
        const SizedBox(height: 8),
      ],
    ],
  );
}

// ---------------------------------------------------------------------------------------------
// NAV-19: Screen navigation

/// A button to a stack of pages of the row's own, and a page of the app's router that is given
/// an argument and gives back a result.
class Nav19 extends StatefulWidget {
  const Nav19({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav19> createState() => _Nav19State();
}

class _Nav19State extends State<Nav19> {
  String _result = 'none yet';

  Future<void> _pick() async {
    final result = await context.push<String>(
      '/${widget.set.name}/demo/NAV-19-pick?from=NAV-19',
    );
    if (mounted) {
      setState(() => _result = result ?? 'closed with no result');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DemoButton(id: 'NAV-19-stack', label: 'Open a navigator inside a page'),
        const Caption(
          'go_router: push a page with an argument, wait for a result',
        ),
        SetButton(
          key: const Key('NAV-19-go-pick'),
          label: 'Pick a color',
          onPressed: _pick,
        ),
        Readout('go_router result: $_result', key: const Key('NAV-19-result')),
      ],
    );
  }
}

/// NAV-19-pick: a page of the app's router. It reads its argument from the path and closes
/// with the color picked.
class Nav19Pick extends StatelessWidget {
  const Nav19Pick({super.key});

  @override
  Widget build(BuildContext context) {
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Readout('Argument: from=${from ?? 'none'}'),
        const SizedBox(height: 12),
        _buttons(<Widget>[
          for (final color in <String>['Red', 'Green', 'Blue'])
            SetButton(
              key: Key('NAV-19-pick-${color.toLowerCase()}'),
              label: color,
              onPressed: () {
                if (context.canPop()) {
                  context.pop(color);
                }
              },
            ),
        ]),
      ],
    );
  }
}

/// NAV-19-stack: a navigator of the screen's own, with pages that push, pop, replace, pop to
/// the first, return a result and ask before they close.
class Nav19Stack extends StatefulWidget {
  const Nav19Stack({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav19Stack> createState() => _Nav19StackState();
}

class _Nav19StackState extends State<Nav19Stack> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  /// What the stack has done, shown on every page.
  final ValueNotifier<String> _result = ValueNotifier<String>('none yet');
  final ValueNotifier<int> _backPresses = ValueNotifier<int>(0);

  @override
  void dispose() {
    _result.dispose();
    _backPresses.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The system's back gesture pops this navigator first, and the screen when it is empty.
    return NavigatorPopHandler(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: HeroControllerScope.none(
        child: Navigator(
          key: _navigator,
          onGenerateRoute: (settings) => setRoute<void>(
            widget.set,
            (_) => _StackPage(
              set: widget.set,
              number: 1,
              result: _result,
              backPresses: _backPresses,
            ),
          ),
        ),
      ),
    );
  }
}

class _StackPage extends StatelessWidget {
  const _StackPage({
    required this.set,
    required this.number,
    required this.result,
    required this.backPresses,
    this.replaced = false,
  });

  final CatalogSet set;
  final int number;
  final ValueNotifier<String> result;
  final ValueNotifier<int> backPresses;
  final bool replaced;

  _StackPage _next(int number, {bool replaced = false}) => _StackPage(
    set: set,
    number: number,
    result: result,
    backPresses: backPresses,
    replaced: replaced,
  );

  Future<void> _askForResult(BuildContext context) async {
    final picked = await Navigator.of(context).push<String>(
      setRoute<String>(
        set,
        (_) => _PickPage(set: set, argument: 'page $number'),
      ),
    );
    result.value = picked ?? 'closed with no result';
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final body = ListView(
      key: Key('NAV-19-page-$number'),
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Readout(
          'Page $number${replaced ? ', a replacement' : ''}',
          key: const Key('NAV-19-page-name'),
        ),
        ValueListenableBuilder<String>(
          valueListenable: result,
          builder: (context, value, _) => Readout('Last result: $value'),
        ),
        ValueListenableBuilder<int>(
          valueListenable: backPresses,
          builder: (context, value, _) =>
              Readout('Back button presses heard: $value'),
        ),
        const SizedBox(height: 12),
        _buttons(<Widget>[
          SetButton(
            key: const Key('NAV-19-push'),
            label: 'Push a page',
            onPressed: () =>
                navigator.push(setRoute<void>(set, (_) => _next(number + 1))),
          ),
          SetButton(
            key: const Key('NAV-19-pop'),
            label: 'Pop this page',
            onPressed: () => navigator.maybePop(),
          ),
          SetButton(
            key: const Key('NAV-19-replace'),
            label: 'Replace this page',
            onPressed: () => navigator.pushReplacement(
              setRoute<void>(set, (_) => _next(number, replaced: true)),
            ),
          ),
          SetButton(
            key: const Key('NAV-19-pop-to-first'),
            label: 'Pop to the first page',
            onPressed: () => navigator.popUntil((route) => route.isFirst),
          ),
          SetButton(
            key: const Key('NAV-19-argument'),
            label: 'Push with an argument, wait for a result',
            onPressed: () => _askForResult(context),
          ),
          SetButton(
            key: const Key('NAV-19-guarded'),
            label: 'Push a page that asks before it closes',
            onPressed: () => navigator.push(
              setRoute<void>(set, (_) => _GuardedPage(set: set)),
            ),
          ),
        ]),
      ],
    );
    final page = _page(
      set: set,
      title: 'Page $number',
      leading: number == 1 && !replaced
          ? DemoCloseButton(set: set, id: 'NAV-19-stack')
          : null,
      body: body,
    );
    if (number != 1) {
      return page;
    }
    // Hears the system's back button without taking it: it returns false, so the pop goes on.
    return BackButtonListener(
      onBackButtonPressed: () async {
        backPresses.value++;
        return false;
      },
      child: page,
    );
  }
}

/// A page that is given an argument and closes with a result.
class _PickPage extends StatelessWidget {
  const _PickPage({required this.set, required this.argument});

  final CatalogSet set;
  final String argument;

  @override
  Widget build(BuildContext context) {
    return _page(
      set: set,
      title: 'Pick a size',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Readout('Argument: from $argument'),
          const SizedBox(height: 12),
          _buttons(<Widget>[
            for (final size in <String>['Small', 'Medium', 'Large'])
              SetButton(
                key: Key('NAV-19-size-${size.toLowerCase()}'),
                label: size,
                onPressed: () => Navigator.of(context).pop(size),
              ),
          ]),
        ],
      ),
    );
  }
}

/// A page with a PopScope that stops it closing until the user says so in a dialog.
class _GuardedPage extends StatelessWidget {
  const _GuardedPage({required this.set});

  final CatalogSet set;

  Future<bool> _ask(BuildContext context) async {
    const title = Text('Leave this page?');
    const content = Text('The changes on it are not saved.');
    final Future<bool?> asked = switch (set) {
      CatalogSet.material => m.showDialog<bool>(
        context: context,
        builder: (context) => m.AlertDialog(
          title: title,
          content: content,
          actions: <Widget>[
            m.TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Stay'),
            ),
            m.TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Leave'),
            ),
          ],
        ),
      ),
      CatalogSet.cupertino => c.showCupertinoDialog<bool>(
        context: context,
        builder: (context) => c.CupertinoAlertDialog(
          title: title,
          content: content,
          actions: <Widget>[
            c.CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Stay'),
            ),
            c.CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Leave'),
            ),
          ],
        ),
      ),
    };
    return await asked ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        if (await _ask(context)) {
          navigator.pop();
        }
      },
      child: _page(
        set: set,
        title: 'Unsaved changes',
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: ScreenText(
            'Go back with the bar\'s button or the system\'s back gesture: '
            'the page asks first.',
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-20: Navigation transitions

class Nav20 extends StatelessWidget {
  const Nav20({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'NAV-20-transitions', label: 'Open the transitions');
  }
}

/// A page route that runs one PageTransitionsBuilder, the way a PageTransitionsTheme would for
/// every route of an app.
class _BuilderRoute<T> extends PageRoute<T> {
  _BuilderRoute({required this.transitions, required this.builder});

  final PageTransitionsBuilder transitions;
  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => transitions.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      transitions.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      transitions.delegatedTransition;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return transitions.buildTransitions<T>(
      this,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// The app's own transition, made with DualTransitionBuilder: the page rises and grows in as
/// it opens, and only fades as it closes.
Widget _ownTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return DualTransitionBuilder(
    animation: animation,
    forwardBuilder: (context, animation, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.85, end: 1).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      ),
    ),
    reverseBuilder: (context, animation, child) =>
        FadeTransition(opacity: ReverseAnimation(animation), child: child),
    child: child,
  );
}

/// NAV-20-transitions: one button per transition. Each opens the same page.
class Nav20Transitions extends StatefulWidget {
  const Nav20Transitions({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav20Transitions> createState() => _Nav20TransitionsState();
}

class _Nav20TransitionsState extends State<Nav20Transitions> {
  String _last = 'none yet';

  Widget _target(String name) {
    return PageFrame(
      title: name,
      child: Center(
        key: const Key('NAV-20-page'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ScreenText('Opened with: $name', style: AppType.titleMedium),
        ),
      ),
    );
  }

  void _open(String name, Route<void> Function(WidgetBuilder page) route) {
    setState(() => _last = name);
    Navigator.of(context).push(route((_) => _target(name)));
  }

  Route<void> _builder(
    PageTransitionsBuilder transitions,
    WidgetBuilder page,
  ) => _BuilderRoute<void>(transitions: transitions, builder: page);

  Route<void> _custom(
    WidgetBuilder page,
    RouteTransitionsBuilder transitions, {
    Duration duration = const Duration(milliseconds: 350),
  }) {
    return PageRouteBuilder<void>(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, animation, secondaryAnimation) => page(context),
      transitionsBuilder: transitions,
    );
  }

  List<(String, Route<void> Function(WidgetBuilder))> _material() {
    return <(String, Route<void> Function(WidgetBuilder))>[
      ('Zoom', (p) => _builder(const m.ZoomPageTransitionsBuilder(), p)),
      (
        'Fade upwards',
        (p) => _builder(const FadeUpwardsPageTransitionsBuilder(), p),
      ),
      (
        'Fade forwards',
        (p) => _builder(const m.FadeForwardsPageTransitionsBuilder(), p),
      ),
      (
        'Open upwards',
        (p) => _builder(const OpenUpwardsPageTransitionsBuilder(), p),
      ),
      (
        'Cupertino',
        (p) => _builder(const c.CupertinoPageTransitionsBuilder(), p),
      ),
      (
        'Predictive back',
        (p) => _builder(const m.PredictiveBackPageTransitionsBuilder(), p),
      ),
      (
        'Full-screen dialog',
        (p) => m.MaterialPageRoute<void>(builder: p, fullscreenDialog: true),
      ),
      ('The app\'s own', (p) => _custom(p, _ownTransition)),
      (
        'Shared axis, horizontal',
        (p) => _custom(
          p,
          (context, animation, secondary, child) => SharedAxisTransition(
            animation: animation,
            secondaryAnimation: secondary,
            transitionType: SharedAxisTransitionType.horizontal,
            child: child,
          ),
        ),
      ),
      (
        'Shared axis, scaled',
        (p) => _custom(
          p,
          (context, animation, secondary, child) => SharedAxisTransition(
            animation: animation,
            secondaryAnimation: secondary,
            transitionType: SharedAxisTransitionType.scaled,
            child: child,
          ),
        ),
      ),
      (
        'Fade through',
        (p) => _custom(
          p,
          (context, animation, secondary, child) => FadeThroughTransition(
            animation: animation,
            secondaryAnimation: secondary,
            child: child,
          ),
        ),
      ),
    ];
  }

  List<(String, Route<void> Function(WidgetBuilder))> _cupertino() {
    return <(String, Route<void> Function(WidgetBuilder))>[
      (
        'CupertinoPageRoute, with the back swipe',
        (p) => c.CupertinoPageRoute<void>(builder: p),
      ),
      (
        'CupertinoPageRoute, full-screen dialog',
        (p) => c.CupertinoPageRoute<void>(builder: p, fullscreenDialog: true),
      ),
      (
        'CupertinoSheetRoute',
        (p) => c.CupertinoSheetRoute<void>(
          scrollableBuilder: (context, controller) => p(context),
        ),
      ),
      (
        'CupertinoPageTransition',
        (p) => _custom(
          p,
          (context, animation, secondary, child) => c.CupertinoPageTransition(
            primaryRouteAnimation: animation,
            secondaryRouteAnimation: secondary,
            linearTransition: false,
            child: child,
          ),
        ),
      ),
      (
        'CupertinoFullscreenDialogTransition',
        (p) => _custom(
          p,
          (context, animation, secondary, child) =>
              c.CupertinoFullscreenDialogTransition(
                primaryRouteAnimation: animation,
                secondaryRouteAnimation: secondary,
                linearTransition: false,
                child: child,
              ),
        ),
      ),
      (
        'CupertinoSheetTransition',
        (p) => _custom(
          p,
          (context, animation, secondary, child) => c.CupertinoSheetTransition(
            primaryRouteAnimation: animation,
            secondaryRouteAnimation: secondary,
            linearTransition: false,
            child: child,
          ),
        ),
      ),
      ('The app\'s own', (p) => _custom(p, _ownTransition)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final palette = Palette.of(context);
    final choices = switch (set) {
      CatalogSet.material => _material(),
      CatalogSet.cupertino => _cupertino(),
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Readout('Last opened: $_last', key: const Key('NAV-20-readout')),
        const SizedBox(height: 12),
        _buttons(<Widget>[
          for (final (name, route) in choices)
            SetButton(
              key: Key(
                'NAV-20-${name.toLowerCase().replaceAll(RegExp('[^a-z]+'), '-')}',
              ),
              label: name,
              onPressed: () => _open(name, route),
            ),
        ]),
        if (set == CatalogSet.material) ...<Widget>[
          const Caption('A container that opens, from the animations package'),
          OpenContainer<void>(
            key: const Key('NAV-20-container'),
            closedColor: palette.surfaceContainerHigh,
            openColor: palette.background,
            closedElevation: 0,
            closedShape: const m.RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.medium)),
            ),
            onClosed: (_) {},
            closedBuilder: (context, open) => m.ListTile(
              leading: const Icon(m.Icons.photo_album_outlined),
              title: const Text('Open the container'),
              subtitle: const Text('It grows to fill the screen'),
              onTap: () {
                setState(() => _last = 'A container that opens');
                open();
              },
            ),
            openBuilder: (context, close) => m.Scaffold(
              appBar: m.AppBar(
                leading: m.IconButton(
                  tooltip: 'Close',
                  icon: const Icon(m.Icons.close),
                  onPressed: close,
                ),
                title: const Text('Opened container'),
              ),
              body: const LongList(set: CatalogSet.material, count: 20),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-21: A screen Flutter does not own

/// The channel of the app's own native code that opens the native screen. Its method `open`
/// takes a `title` and completes when the screen closes, with how many times its button was
/// tapped.
const MethodChannel nativeScreenChannel = MethodChannel(
  'io.rrmobile.demo/native-screen',
);

/// A button that opens a screen of the app's native code in front of the Flutter screen: a
/// Compose activity on Android, a SwiftUI view controller on iOS and a SwiftUI sheet on macOS.
class Nav21 extends StatefulWidget {
  const Nav21({super.key});

  @override
  State<Nav21> createState() => _Nav21State();
}

class _Nav21State extends State<Nav21> {
  String _result = 'Not opened yet';
  bool _open = false;

  static bool get _here =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> _openScreen() async {
    setState(() {
      _open = true;
      _result = 'The native screen is open';
    });
    String result;
    try {
      final taps = await nativeScreenChannel.invokeMethod<int>(
        'open',
        <String, Object?>{'title': 'A screen Flutter does not own'},
      );
      final count = taps ?? 0;
      result = 'Closed after $count ${count == 1 ? 'tap' : 'taps'}';
    } on MissingPluginException {
      result = 'No native screen: the app has no native code for it here';
    } on PlatformException catch (error) {
      result = 'Could not open it: ${error.message ?? error.code}';
    }
    if (mounted) {
      setState(() {
        _open = false;
        _result = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_here) {
      return PlatformNote(
        key: const Key('NAV-21-note'),
        'There is no native screen of the app on $platformLabel. On Android, iOS and macOS '
        "this row opens an activity, a view controller or a sheet written in the app's "
        'native code, over the Flutter screen.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('NAV-21-open'),
          label: 'Open the native screen',
          onPressed: _open ? null : _openScreen,
        ),
        Readout(_result, key: const Key('NAV-21-result')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-F01: Routes kept under the top one

/// Tabs kept in an IndexedStack: each keeps its count while another is shown, and a button
/// to the screen with routes over routes.
class NavF01 extends StatefulWidget {
  const NavF01({super.key});

  @override
  State<NavF01> createState() => _NavF01State();
}

class _NavF01State extends State<NavF01> {
  int _tab = 0;

  static const List<String> _tabs = <String>['One', 'Two', 'Three'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DemoButton(id: 'NAV-F01-routes', label: 'Open the routes over routes'),
        const Caption(
          'IndexedStack: every tab stays mounted, only one is painted',
        ),
        SetChoice<int>(
          key: const Key('NAV-F01-tabs'),
          value: _tab,
          options: <int, String>{
            for (var i = 0; i < _tabs.length; i++) i: _tabs[i],
          },
          onChanged: (value) => setState(() => _tab = value),
        ),
        const SizedBox(height: 8),
        IndexedStack(
          key: const Key('NAV-F01-stack'),
          index: _tab,
          children: <Widget>[
            for (final tab in _tabs)
              _Counter(key: Key('NAV-F01-tab-${tab.toLowerCase()}'), name: tab),
          ],
        ),
      ],
    );
  }
}

/// A count that lives in its own state, so it shows whether its widget stayed mounted.
class _Counter extends StatefulWidget {
  const _Counter({super.key, required this.name});

  final String name;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Expanded(child: ScreenText('${widget.name}: $_count taps')),
            SetButton(label: 'Tap', onPressed: () => setState(() => _count++)),
          ],
        ),
      ),
    );
  }
}

/// NAV-F01-routes: a navigator of the screen's own, made of base widgets only. Its first page
/// keeps a count; the pages pushed over it are opaque, see-through, or do not keep their state.
class NavF01Routes extends StatefulWidget {
  const NavF01Routes({super.key});

  @override
  State<NavF01Routes> createState() => _NavF01RoutesState();
}

class _NavF01RoutesState extends State<NavF01Routes> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: HeroControllerScope.none(
        child: Navigator(
          key: _navigator,
          onGenerateRoute: (settings) =>
              _route((_) => const _UnderPage(), opaque: true),
        ),
      ),
    );
  }
}

/// A route of base widgets: a short fade, opaque or not, keeping its state or not.
PageRoute<void> _route(
  WidgetBuilder builder, {
  required bool opaque,
  bool maintainState = true,
}) {
  return PageRouteBuilder<void>(
    opaque: opaque,
    maintainState: maintainState,
    barrierColor: opaque ? null : const Color(0x00000000),
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondary) => builder(context),
    transitionsBuilder: (context, animation, secondary, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// The first page: its count shows that it stayed mounted under the pages over it.
class _UnderPage extends StatefulWidget {
  const _UnderPage();

  @override
  State<_UnderPage> createState() => _UnderPageState();
}

class _UnderPageState extends State<_UnderPage> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return _BasePage(
      key: const Key('NAV-F01-under'),
      color: Palette.of(context).background,
      children: <Widget>[
        const ScreenText('The page under', style: AppType.titleLarge),
        Readout('Taps on this page: $_count', key: const Key('NAV-F01-count')),
        const SizedBox(height: 8),
        _buttons(<Widget>[
          SetButton(
            label: 'Tap this page',
            onPressed: () => setState(() => _count++),
          ),
          SetButton(
            key: const Key('NAV-F01-push-opaque'),
            label: 'Push an opaque page',
            onPressed: () => navigator.push(
              _route((_) => const _OverPage(opaque: true), opaque: true),
            ),
          ),
          SetButton(
            key: const Key('NAV-F01-push-clear'),
            label: 'Push a see-through page',
            onPressed: () => navigator.push(
              _route((_) => const _OverPage(opaque: false), opaque: false),
            ),
          ),
          SetButton(
            key: const Key('NAV-F01-push-forgetful'),
            label: 'Push a page that does not keep its state',
            onPressed: () => navigator.push(
              _route(
                (_) => const _ForgetfulPage(),
                opaque: true,
                maintainState: false,
              ),
            ),
          ),
        ]),
      ],
    );
  }
}

/// A page pushed over the first one. An opaque page hides the page under it, which is then not
/// painted; a see-through page lets it show.
class _OverPage extends StatelessWidget {
  const _OverPage({required this.opaque});

  final bool opaque;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final content = <Widget>[
      ScreenText(
        opaque ? 'An opaque page' : 'A see-through page',
        style: AppType.titleLarge,
      ),
      ScreenText(
        opaque
            ? 'The page under this one is still mounted, but not painted.'
            : 'The page under this one is mounted and painted.',
      ),
      const SizedBox(height: 12),
      SetButton(
        key: const Key('NAV-F01-back'),
        label: 'Back',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ];
    if (opaque) {
      return _BasePage(
        key: const Key('NAV-F01-opaque'),
        color: palette.surfaceContainerHigh,
        children: content,
      );
    }
    return ColoredBox(
      key: const Key('NAV-F01-clear'),
      color: palette.scrim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page whose route has maintainState off: covered by another page, it is taken out of the
/// tree, and its count starts again when it is shown.
class _ForgetfulPage extends StatefulWidget {
  const _ForgetfulPage();

  @override
  State<_ForgetfulPage> createState() => _ForgetfulPageState();
}

class _ForgetfulPageState extends State<_ForgetfulPage> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return _BasePage(
      key: const Key('NAV-F01-forgetful'),
      color: Palette.of(context).surfaceContainerLow,
      children: <Widget>[
        const ScreenText(
          'A page that does not keep its state',
          style: AppType.titleLarge,
        ),
        Readout('Taps: $_count'),
        const SizedBox(height: 8),
        _buttons(<Widget>[
          SetButton(label: 'Tap', onPressed: () => setState(() => _count++)),
          SetButton(
            label: 'Cover it with an opaque page',
            onPressed: () => navigator.push(
              _route((_) => const _OverPage(opaque: true), opaque: true),
            ),
          ),
          SetButton(label: 'Back', onPressed: () => navigator.pop()),
        ]),
      ],
    );
  }
}

/// A full page of base widgets.
class _BasePage extends StatelessWidget {
  const _BasePage({super.key, required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: children),
      ),
    );
  }
}
