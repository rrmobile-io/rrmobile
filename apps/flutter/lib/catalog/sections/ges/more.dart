import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../shell/page_frame.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The rows of the magnifier, the system's own gestures, gestures that compete, and hit
// testing.

const String _loupeText =
    'Drag a finger over this text. The loupe draws the part of the screen under it again, '
    'larger, as a field does while its cursor is dragged. Order 1042 ships on Friday.';

/// GES-10: a loupe the finger drags over a text, and the one a field shows while its cursor
/// is dragged.
class Ges10 extends StatefulWidget {
  const Ges10({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ges10> createState() => _Ges10State();
}

enum _Loupe { raw, set }

class _Ges10State extends State<Ges10> {
  final TextEditingController _field = TextEditingController(
    text: 'Drag the cursor in this field',
  );
  Offset? _finger;
  _Loupe _loupe = _Loupe.set;
  int _drags = 0;

  static const Size _size = Size(110, 56);
  static const double _lift = 56;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Widget _magnifier() {
    const focal = Offset(0, _lift);
    if (_loupe == _Loupe.raw) {
      return RawMagnifier(
        key: const Key('GES-10-loupe'),
        size: _size,
        magnificationScale: 1.6,
        focalPointOffset: focal,
        decoration: MagnifierDecoration(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Palette.of(context).outline, width: 2),
          ),
        ),
      );
    }
    return switch (widget.set) {
      CatalogSet.material => const m.Magnifier(
        key: Key('GES-10-loupe'),
        size: _size,
        additionalFocalPointOffset: focal,
      ),
      CatalogSet.cupertino => const c.CupertinoMagnifier(
        key: Key('GES-10-loupe'),
        size: _size,
        additionalFocalPointOffset: focal,
      ),
    };
  }

  /// The magnifier the field shows: the set's own, on every platform.
  TextMagnifierConfiguration get _fieldMagnifier => TextMagnifierConfiguration(
    magnifierBuilder: (context, controller, info) => switch (widget.set) {
      CatalogSet.material => m.TextMagnifier(magnifierInfo: info),
      CatalogSet.cupertino => c.CupertinoTextMagnifier(
        controller: controller,
        magnifierInfo: info,
      ),
    },
  );

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final finger = _finger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetChoice<_Loupe>(
          value: _loupe,
          options: <_Loupe, String>{
            _Loupe.raw: 'RawMagnifier',
            _Loupe.set: widget.set == CatalogSet.material
                ? 'Magnifier'
                : 'CupertinoMagnifier',
          },
          onChanged: (value) => setState(() => _loupe = value),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          key: const Key('GES-10-text'),
          onPanStart: (details) => setState(() {
            _finger = details.localPosition;
            _drags += 1;
          }),
          onPanUpdate: (details) =>
              setState(() => _finger = details.localPosition),
          onPanEnd: (_) => setState(() => _finger = null),
          onPanCancel: () => setState(() => _finger = null),
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                child: Text(
                  _loupeText,
                  style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                ),
              ),
              if (finger != null)
                Positioned(
                  left: finger.dx - _size.width / 2,
                  top: finger.dy - _lift - _size.height / 2,
                  child: _magnifier(),
                ),
            ],
          ),
        ),
        Readout(
          finger == null
              ? 'Loupe: hidden, drags: $_drags'
              : 'Loupe at ${point(finger)}, drags: $_drags',
          key: const Key('GES-10-result'),
        ),
        const Caption('The magnifier of a field'),
        switch (widget.set) {
          CatalogSet.material => m.TextField(
            key: const Key('GES-10-field'),
            controller: _field,
            magnifierConfiguration: _fieldMagnifier,
          ),
          CatalogSet.cupertino => c.CupertinoTextField(
            key: const Key('GES-10-field'),
            controller: _field,
            magnifierConfiguration: _fieldMagnifier,
          ),
        },
        const SizedBox(height: 8),
        const PlatformNote(
          'A field shows its magnifier while a finger drags its cursor or a handle: a touch screen is needed.',
        ),
      ],
    );
  }
}

/// GES-11: a page the system's back gesture closes, the gesture insets of the screen, and a
/// slider at the screen's edge, where the back gesture competes with it.
class Ges11 extends StatefulWidget {
  const Ges11({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ges11> createState() => _Ges11State();
}

class _Ges11State extends State<Ges11> {
  String _result = 'Page: not opened yet';
  double _edge = 0.5;

  Future<void> _openPage() async {
    final Route<String> route = switch (widget.set) {
      CatalogSet.material => PageRouteBuilder<String>(
        pageBuilder: (context, _, _) => const _BackPage(),
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondary, child) =>
            const m.PredictiveBackPageTransitionsBuilder()
                .buildTransitions<String>(
                  ModalRoute.of(context)! as PageRoute<String>,
                  context,
                  animation,
                  secondary,
                  child,
                ),
      ),
      CatalogSet.cupertino => c.CupertinoPageRoute<String>(
        builder: (_) => const _BackPage(),
      ),
    };
    final result = await Navigator.of(context).push(route);
    if (mounted) {
      setState(
        () => _result =
            'Page closed with: ${result ?? 'the back gesture or the back button'}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final insets = MediaQuery.systemGestureInsetsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (!mobile) ...<Widget>[
          PlatformNote(
            'The system\'s back gesture and gesture insets are on Android and iOS. $platformLabel has neither; the page still opens.',
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('GES-11-open'),
            label: widget.set == CatalogSet.material
                ? 'Open a page with predictive back'
                : 'Open a page, swipe back',
            onPressed: _openPage,
          ),
        ),
        Readout(_result, key: const Key('GES-11-result')),
        Readout(
          'Gesture insets: left ${insets.left.round()}, top ${insets.top.round()}, '
          'right ${insets.right.round()}, bottom ${insets.bottom.round()}',
          key: const Key('GES-11-insets'),
        ),
        const Caption('A slider that reaches the screen\'s edges'),
        // The row has padding of 20 on each side; the slider grows by as much to reach the edges.
        LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: 48,
            child: OverflowBox(
              maxWidth: constraints.maxWidth + 40,
              minWidth: constraints.maxWidth + 40,
              child: SetSlider(
                key: const Key('GES-11-edge'),
                value: _edge,
                onChanged: (value) => setState(() => _edge = value),
              ),
            ),
          ),
        ),
        Readout(
          'Slider: ${(_edge * 100).round()}%',
          key: const Key('GES-11-edge-result'),
        ),
      ],
    );
  }
}

/// The page GES-11 opens. A PopScope can stop the back gesture, and counts what it stopped.
class _BackPage extends StatefulWidget {
  const _BackPage();

  @override
  State<_BackPage> createState() => _BackPageState();
}

class _BackPageState extends State<_BackPage> {
  bool _canPop = true;
  int _stopped = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope<String>(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() => _stopped += 1);
        }
      },
      child: PageFrame(
        title: 'Swipe back',
        child: Padding(
          key: const Key('GES-11-page'),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Swipe from the edge, or use the system\'s back gesture, to close this page.',
              ),
              const SizedBox(height: 12),
              RowSwitch(
                label: 'The page may close',
                value: _canPop,
                onChanged: (value) => setState(() => _canPop = value),
              ),
              Readout(
                'Back gestures stopped: $_stopped',
                key: const Key('GES-11-stopped'),
              ),
              const SizedBox(height: 12),
              SetButton(
                key: const Key('GES-11-close'),
                label: 'Close with a button',
                onPressed: () => Navigator.of(context).pop('the Close button'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// GES-51: a box that takes a tap, a long press and a drag, on one RawGestureDetector, with a
/// readout of which one won the gesture arena; and a horizontal pager inside a vertical list.
class Ges51 extends StatefulWidget {
  const Ges51({super.key});

  @override
  State<Ges51> createState() => _Ges51State();
}

class _Ges51State extends State<Ges51> {
  final PageController _pages = PageController();
  String _winner = 'none';
  int _rounds = 0;
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _won(String gesture) => setState(() {
    _winner = gesture;
    _rounds += 1;
  });

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RawGestureDetector(
          key: const Key('GES-51-arena'),
          gestures: <Type, GestureRecognizerFactory>{
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new,
                  (recognizer) => recognizer.onTap = () => _won('tap'),
                ),
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  LongPressGestureRecognizer.new,
                  (recognizer) =>
                      recognizer.onLongPress = () => _won('long press'),
                ),
            PanGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
                  PanGestureRecognizer.new,
                  (recognizer) => recognizer.onStart = (_) => _won('drag'),
                ),
          },
          child: const GestureBox(label: 'Tap, long press or drag', height: 72),
        ),
        Readout(
          'Won: $_winner, rounds: $_rounds',
          key: const Key('GES-51-result'),
        ),
        const Caption('A horizontal pager inside a vertical list'),
        Pad(
          height: 240,
          child: ListView(
            key: const Key('GES-51-outer'),
            padding: const EdgeInsets.all(10),
            children: <Widget>[
              for (var i = 1; i <= 2; i++)
                _ListLine(text: 'Above the pager, line $i'),
              SizedBox(
                height: 110,
                child: PageView(
                  key: const Key('GES-51-inner'),
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: <Widget>[
                    for (var i = 1; i <= 3; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureBox(
                          label: 'Page $i of 3: swipe sideways',
                          color: i.isOdd
                              ? palette.secondaryContainer
                              : palette.accentContainer,
                          textColor: i.isOdd
                              ? palette.onSecondaryContainer
                              : palette.onAccentContainer,
                        ),
                      ),
                  ],
                ),
              ),
              for (var i = 1; i <= 6; i++)
                _ListLine(text: 'Below the pager, line $i'),
            ],
          ),
        ),
        Readout('Page: ${_page + 1} of 3', key: const Key('GES-51-page')),
      ],
    );
  }
}

class _ListLine extends StatelessWidget {
  const _ListLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        text,
        style: AppType.bodyMedium.copyWith(
          color: Palette.of(context).onSurface,
        ),
      ),
    );
  }
}

/// GES-52: who gets a tap. Boxes that overlap, with each HitTestBehavior; IgnorePointer and
/// AbsorbPointer; MetaData read back by a hit test; a TapRegion and a TextFieldTapRegion; a
/// Transform that moves its hit test or not; and a child drawn outside its parent.
class Ges52 extends StatefulWidget {
  const Ges52({super.key});

  @override
  State<Ges52> createState() => _Ges52State();
}

enum _Blocker { none, ignore, absorb }

class _Ges52State extends State<Ges52> {
  final TextEditingController _text = TextEditingController(text: 'A field');
  final FocusNode _focus = FocusNode();
  HitTestBehavior _behavior = HitTestBehavior.deferToChild;
  _Blocker _blocker = _Blocker.none;
  bool _transformHits = true;
  final List<String> _got = <String>[];
  String _region = 'no tap yet';

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  int? _pointer;

  /// Adds who got the pointer. A new pointer starts the list again: the listeners deepest in
  /// the tree get it first.
  void _hit(PointerEvent event, String who) => setState(() {
    if (event.pointer != _pointer) {
      _pointer = event.pointer;
      _got.clear();
    }
    if (!_got.contains(who)) {
      _got.add(who);
    }
  });

  /// Runs a hit test at the pointer and reads every MetaData under it.
  void _readMetaData(PointerDownEvent event) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      event.position,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderMetaData && target.metaData is String) {
        _hit(event, 'MetaData "${target.metaData}"');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final got = _got.isEmpty ? 'nothing' : _got.join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption(
          'Two overlapping boxes: the front one has the behavior you pick',
        ),
        SetChoice<HitTestBehavior>(
          value: _behavior,
          options: const <HitTestBehavior, String>{
            HitTestBehavior.deferToChild: 'defer',
            HitTestBehavior.opaque: 'opaque',
            HitTestBehavior.translucent: 'translucent',
          },
          onChanged: (value) => setState(() => _behavior = value),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Listener(
                  key: const Key('GES-52-back'),
                  onPointerDown: (event) => _hit(event, 'back box'),
                  child: GestureBox(
                    label: '',
                    color: palette.secondaryContainer,
                  ),
                ),
              ),
              Positioned.fill(
                child: Listener(
                  key: const Key('GES-52-front'),
                  behavior: _behavior,
                  onPointerDown: (event) => _hit(event, 'front box'),
                  child: Center(
                    child: Container(
                      key: const Key('GES-52-front-child'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: palette.primary,
                      child: Text(
                        'The front box\'s child',
                        style: AppType.bodySmall.copyWith(
                          color: palette.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Caption(
          'A button under IgnorePointer or AbsorbPointer, over a box',
        ),
        SetChoice<_Blocker>(
          value: _blocker,
          options: const <_Blocker, String>{
            _Blocker.none: 'none',
            _Blocker.ignore: 'IgnorePointer',
            _Blocker.absorb: 'AbsorbPointer',
          },
          onChanged: (value) => setState(() => _blocker = value),
        ),
        const SizedBox(height: 8),
        Listener(
          key: const Key('GES-52-under'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _hit(event, 'the box under the button'),
          child: Container(
            height: 72,
            alignment: Alignment.center,
            color: palette.surfaceContainerLow,
            child: IgnorePointer(
              ignoring: _blocker == _Blocker.ignore,
              child: AbsorbPointer(
                absorbing: _blocker == _Blocker.absorb,
                child: Listener(
                  key: const Key('GES-52-button'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) => _hit(event, 'the button'),
                  child: const GestureBox(
                    label: 'The button',
                    width: 140,
                    height: 44,
                  ),
                ),
              ),
            ),
          ),
        ),
        const Caption('MetaData, read back by a hit test'),
        Listener(
          onPointerDown: _readMetaData,
          child: MetaData(
            key: const Key('GES-52-metadata'),
            metaData: 'gift card',
            behavior: HitTestBehavior.opaque,
            child: const GestureBox(
              label: 'A box with MetaData "gift card"',
              height: 56,
            ),
          ),
        ),
        const Caption('A child drawn outside its parent, and a Transform'),
        RowSwitch(
          label: 'The Transform moves its hit test too (transformHitTests)',
          value: _transformHits,
          onChanged: (value) => setState(() => _transformHits = value),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 110,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 120,
                height: 50,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: GestureBox(
                        label: 'Parent',
                        height: 50,
                        color: palette.surfaceContainerHigh,
                      ),
                    ),
                    Positioned(
                      left: 20,
                      top: 30,
                      child: Listener(
                        key: const Key('GES-52-outside'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) =>
                            _hit(event, 'the child, inside its parent'),
                        child: GestureBox(
                          label: 'Child: only its top gets taps',
                          width: 90,
                          height: 70,
                          color: palette.accentContainer,
                          textColor: palette.onAccentContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(0, 30),
                  transformHitTests: _transformHits,
                  child: Listener(
                    key: const Key('GES-52-moved'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) => _hit(event, 'the moved box'),
                    child: const GestureBox(
                      label: 'Moved down by 30',
                      height: 60,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Readout('Got the pointer: $got', key: const Key('GES-52-result')),
        const Caption(
          'TapRegion, and a TextFieldTapRegion that keeps the field focused',
        ),
        TapRegion(
          key: const Key('GES-52-region'),
          onTapInside: (_) => setState(() => _region = 'inside the region'),
          onTapOutside: (_) => setState(() => _region = 'outside the region'),
          child: const GestureBox(
            label: 'A TapRegion: tap in and out of it',
            height: 56,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.outline),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: EditableText(
                  key: const Key('GES-52-field'),
                  controller: _text,
                  focusNode: _focus,
                  style: AppType.bodyMedium.copyWith(color: palette.onSurface),
                  cursorColor: palette.accent,
                  backgroundCursorColor: palette.outline,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextFieldTapRegion(
              child: SetButton(
                key: const Key('GES-52-add'),
                label: 'Add !',
                onPressed: () {
                  _text.text = '${_text.text}!';
                  setState(
                    () => _region =
                        'the button by the field, which keeps its focus',
                  );
                },
              ),
            ),
          ],
        ),
        Readout('Last tap: $_region', key: const Key('GES-52-region-result')),
      ],
    );
  }
}
