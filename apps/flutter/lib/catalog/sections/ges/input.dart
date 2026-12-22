import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The rows of input that is not a finger: the focus and the keyboard, the mouse, the
// trackpad and the stylus.

/// The intent of GES-09's shortcut: add one to a count.
class _AddIntent extends Intent {
  const _AddIntent();
}

/// GES-09: boxes that take the focus in an order the app sets, a box the focus skips, a
/// shortcut, the key pressed, and a box that changes under the mouse, with each cursor.
class Ges09 extends StatefulWidget {
  const Ges09({super.key});

  @override
  State<Ges09> createState() => _Ges09State();
}

class _Ges09State extends State<Ges09> {
  final FocusNode _keys = FocusNode(debugLabel: 'GES-09-keys');
  final FocusNode _legacyKeys = FocusNode(debugLabel: 'GES-09-legacy');
  String _focused = 'none';
  String _key = 'none';
  String _legacyKey = 'none';
  int _added = 0;
  int _resets = 0;
  String? _hovered;
  bool _actionHover = false;
  bool _actionFocus = false;

  static const Map<String, MouseCursor> _cursors = <String, MouseCursor>{
    'click': SystemMouseCursors.click,
    'text': SystemMouseCursors.text,
    'grab': SystemMouseCursors.grab,
    'forbidden': SystemMouseCursors.forbidden,
    'precise': SystemMouseCursors.precise,
  };

  @override
  void dispose() {
    _keys.dispose();
    _legacyKeys.dispose();
    super.dispose();
  }

  Widget _focusBox(String label, double order) {
    return FocusTraversalOrder(
      order: NumericFocusOrder(order),
      child: _FocusBox(
        key: Key('GES-09-focus-${label.toLowerCase()}'),
        label: '$label (order ${order.round()})',
        onFocus: () => setState(() => _focused = label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PlatformNote(
          'The focus order and the keys need a keyboard: macOS, Windows, Linux, the web, or a '
          'keyboard on Android and iOS. The cursors and hover need a mouse or a trackpad.',
        ),
        const Caption(
          'FocusTraversalGroup, in the order the app sets. Press Tab.',
        ),
        FocusScope(
          child: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _focusBox('First', 2),
                _focusBox('Second', 3),
                _focusBox('Third', 1),
                ExcludeFocus(
                  child: _FocusBox(
                    key: const Key('GES-09-excluded'),
                    label: 'Skipped',
                    onFocus: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
        Readout('Focused: $_focused', key: const Key('GES-09-focused')),
        const Caption(
          'Shortcuts, Actions and CallbackShortcuts: Ctrl+K adds one, R resets',
        ),
        CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.keyR): () => setState(() {
              _added = 0;
              _resets += 1;
            }),
          },
          child: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.keyK, control: true):
                  _AddIntent(),
              SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                  _AddIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _AddIntent: CallbackAction<_AddIntent>(
                  onInvoke: (_) {
                    setState(() => _added += 1);
                    return null;
                  },
                ),
              },
              child: KeyboardListener(
                focusNode: _keys,
                onKeyEvent: (event) {
                  if (event is KeyDownEvent) {
                    setState(
                      () => _key = event.logicalKey.keyLabel.isEmpty
                          ? event.logicalKey.debugName ?? '?'
                          : event.logicalKey.keyLabel,
                    );
                  }
                },
                child: GestureDetector(
                  key: const Key('GES-09-shortcut'),
                  onTap: _keys.requestFocus,
                  child: ListenableBuilder(
                    listenable: _keys,
                    builder: (context, _) => GestureBox(
                      label: _keys.hasFocus
                          ? 'Listening: type a key'
                          : 'Tap here, then type',
                      height: 56,
                      color: _keys.hasFocus ? palette.accentContainer : null,
                      textColor: _keys.hasFocus
                          ? palette.onAccentContainer
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Readout(
          'Key: $_key, added: $_added, resets: $_resets',
          key: const Key('GES-09-key'),
        ),
        const Caption('RawKeyboardListener (deprecated)'),
        // ignore: deprecated_member_use
        RawKeyboardListener(
          focusNode: _legacyKeys,
          onKey: (event) {
            // ignore: deprecated_member_use
            if (event is RawKeyDownEvent) {
              setState(() => _legacyKey = event.logicalKey.keyLabel);
            }
          },
          child: GestureDetector(
            key: const Key('GES-09-legacy'),
            onTap: _legacyKeys.requestFocus,
            child: const GestureBox(label: 'Tap here, then type', height: 48),
          ),
        ),
        Readout(
          'Key, the old way: $_legacyKey',
          key: const Key('GES-09-legacy-key'),
        ),
        const Caption(
          'FocusableActionDetector: focus and hover highlights, Enter activates',
        ),
        FocusableActionDetector(
          key: const Key('GES-09-detector'),
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (value) => setState(() => _actionHover = value),
          onShowFocusHighlight: (value) => setState(() => _actionFocus = value),
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                setState(() => _added += 1);
                return null;
              },
            ),
          },
          child: GestureDetector(
            onTap: () => setState(() => _added += 1),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _actionHover
                    ? palette.secondaryContainer
                    : palette.surfaceContainerLow,
                border: Border.all(
                  color: _actionFocus ? palette.accent : palette.outlineVariant,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              child: Text(
                'Hover: ${_actionHover ? 'yes' : 'no'}, focus: ${_actionFocus ? 'yes' : 'no'}',
                style: AppType.bodySmall.copyWith(color: palette.onSurface),
              ),
            ),
          ),
        ),
        const Caption('MouseRegion: a box for each cursor'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final entry in _cursors.entries)
              MouseRegion(
                key: Key('GES-09-hover-${entry.key}'),
                cursor: entry.value,
                onEnter: (_) => setState(() => _hovered = entry.key),
                onExit: (_) => setState(() {
                  if (_hovered == entry.key) {
                    _hovered = null;
                  }
                }),
                child: GestureBox(
                  label: entry.key,
                  width: 92,
                  height: 48,
                  color: _hovered == entry.key ? palette.primary : null,
                  textColor: _hovered == entry.key ? palette.onPrimary : null,
                ),
              ),
          ],
        ),
        Readout(
          'Under the mouse: ${_hovered ?? 'nothing'}',
          key: const Key('GES-09-result'),
        ),
      ],
    );
  }
}

/// A box that takes the focus, shows it with a border, and takes it on a tap.
class _FocusBox extends StatefulWidget {
  const _FocusBox({super.key, required this.label, required this.onFocus});

  final String label;
  final VoidCallback onFocus;

  @override
  State<_FocusBox> createState() => _FocusBoxState();
}

class _FocusBoxState extends State<_FocusBox> {
  final FocusNode _node = FocusNode();

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Focus(
      focusNode: _node,
      onFocusChange: (focused) {
        if (focused) {
          widget.onFocus();
        }
        setState(() {});
      },
      child: GestureDetector(
        onTap: _node.requestFocus,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            border: Border.all(
              color: _node.hasFocus ? palette.accent : palette.outlineVariant,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Text(
            widget.label,
            style: AppType.bodySmall.copyWith(color: palette.onSurface),
          ),
        ),
      ),
    );
  }
}

/// GES-F01: what a Listener gets from a mouse, a trackpad and a stylus: the wheel, a
/// trackpad's scroll and pinch, a right click, which opens a menu of the app's own, and a
/// pen's pressure and tilt.
class GesF01 extends StatefulWidget {
  const GesF01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<GesF01> createState() => _GesF01State();
}

class _GesF01State extends State<GesF01> {
  final ContextMenuController _menu = ContextMenuController();
  String _wheel = 'none';
  String _trackpad = 'none';
  String _rightClick = 'none';
  String _stylus = 'none';
  String _picked = 'none';

  @override
  void dispose() {
    _menu.remove();
    super.dispose();
  }

  void _signal(PointerSignalEvent event) {
    // Takes the wheel for the pad, so the page does not scroll under it.
    GestureBinding.instance.pointerSignalResolver.register(event, (resolved) {
      if (resolved is PointerScrollEvent) {
        setState(
          () => _wheel =
              'scrolled ${point(resolved.scrollDelta)} at ${point(resolved.localPosition)}',
        );
      } else if (resolved is PointerScaleEvent) {
        setState(
          () => _trackpad = 'pinch ×${resolved.scale.toStringAsFixed(2)} (web)',
        );
      }
    });
  }

  void _down(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus) {
      _pen(event);
    }
    if (event.buttons & kSecondaryMouseButton != 0) {
      setState(() => _rightClick = 'at ${point(event.localPosition)}');
      _showMenu(event.position);
    }
  }

  void _pen(PointerEvent event) {
    final end = event.kind == PointerDeviceKind.invertedStylus
        ? 'eraser'
        : 'tip';
    setState(() {
      _stylus =
          '$end, pressure ${event.pressure.toStringAsFixed(2)}, '
          'tilt ${event.tilt.toStringAsFixed(2)}, orientation ${event.orientation.toStringAsFixed(2)}';
    });
  }

  void _showMenu(Offset position) {
    void pick(String item) {
      ContextMenuController.removeAny();
      setState(() => _picked = item);
    }

    final items = <ContextMenuButtonItem>[
      ContextMenuButtonItem(
        label: 'Copy the position',
        onPressed: () => pick('Copy the position'),
      ),
      ContextMenuButtonItem(label: 'Clear', onPressed: () => pick('Clear')),
    ];
    final anchors = TextSelectionToolbarAnchors(primaryAnchor: position);
    _menu.show(
      context: context,
      contextMenuBuilder: (menuContext) => KeyedSubtree(
        key: const Key('GES-F01-menu'),
        child: switch (widget.set) {
          CatalogSet.material => m.AdaptiveTextSelectionToolbar.buttonItems(
            anchors: anchors,
            buttonItems: items,
          ),
          CatalogSet.cupertino =>
            c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(
              anchors: anchors,
              buttonItems: items,
            ),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const PlatformNote(
          'Each needs its own device. A wheel and a right click need a mouse; a trackpad\'s '
          'scroll and pinch need a trackpad on macOS, Windows, Linux or the web; pressure and '
          'tilt need a pen on Android, iOS (Apple Pencil), Windows or the web.',
        ),
        const SizedBox(height: 8),
        Pad(
          key: const Key('GES-F01-pad'),
          height: 160,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerSignal: _signal,
            onPointerDown: _down,
            onPointerMove: (event) {
              if (event.kind == PointerDeviceKind.stylus ||
                  event.kind == PointerDeviceKind.invertedStylus) {
                _pen(event);
              }
            },
            onPointerHover: (event) {
              if (event.kind == PointerDeviceKind.stylus) {
                setState(
                  () => _stylus = 'hovering at ${point(event.localPosition)}',
                );
              }
            },
            onPointerPanZoomUpdate: (event) => setState(() {
              _trackpad =
                  'pan ${point(event.pan)}, scale ×${event.scale.toStringAsFixed(2)}, '
                  'rotation ${event.rotation.toStringAsFixed(2)}';
            }),
            onPointerPanZoomEnd: (_) =>
                setState(() => _trackpad = '$_trackpad (ended)'),
            child: const Center(
              child: Text('Scroll, pinch, right click or draw with a pen here'),
            ),
          ),
        ),
        Readout('Wheel: $_wheel', key: const Key('GES-F01-wheel')),
        Readout('Trackpad: $_trackpad', key: const Key('GES-F01-trackpad')),
        Readout(
          'Right click: $_rightClick, menu: $_picked',
          key: const Key('GES-F01-right'),
        ),
        Readout('Stylus: $_stylus', key: const Key('GES-F01-stylus')),
      ],
    );
  }
}
