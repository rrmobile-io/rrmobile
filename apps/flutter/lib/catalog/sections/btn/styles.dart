import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// BTN-51, BTN-52 and BTN-F01 to BTN-F04: button styles of the app's own, the system buttons,
// ink, the older Material buttons, a button made from base widgets, and the states of a
// button: hovered, focused and pressed.

/// BTN-51: buttons with a shape, colors and a text style of the app's own, which look
/// different when pressed, hovered, focused and disabled.
class Btn51 extends StatefulWidget {
  const Btn51({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn51> createState() => _Btn51State();
}

class _Btn51State extends State<Btn51> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(palette),
          CatalogSet.cupertino => _cupertino(palette),
        },
        Readout('Taps: $_taps'),
      ],
    );
  }

  List<Widget> _material(Palette palette) {
    // One color per state, so each state is told apart in a recording.
    final style = m.ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return palette.surfaceContainerHigh;
        }
        if (states.contains(WidgetState.pressed)) {
          return palette.onAccentContainer;
        }
        if (states.contains(WidgetState.hovered)) {
          return palette.accentOnInverse;
        }
        if (states.contains(WidgetState.focused)) {
          return palette.secondary;
        }
        return palette.accent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return palette.outline;
        }
        return palette.onAccent;
      }),
      overlayColor: const WidgetStatePropertyAll<Color>(Color(0x00000000)),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: palette.primary, width: 3);
        }
        return BorderSide.none;
      }),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    );
    return <Widget>[
      const Caption('ButtonStyle with WidgetStateProperty: a color per state'),
      SampleRow(
        children: <Widget>[
          m.TextButton(
            key: const Key('BTN-51-states'),
            style: style,
            onPressed: _tap,
            child: const Text('CHECK OUT'),
          ),
          m.TextButton(
            key: const Key('BTN-51-states-disabled'),
            style: style,
            onPressed: null,
            child: const Text('CHECK OUT'),
          ),
        ],
      ),
      const Caption('styleFrom: a stadium shape and colors of the app\'s own'),
      SampleRow(
        children: <Widget>[
          m.ElevatedButton(
            key: const Key('BTN-51-style-from'),
            style: m.ElevatedButton.styleFrom(
              backgroundColor: palette.accentContainer,
              foregroundColor: palette.onAccentContainer,
              disabledBackgroundColor: palette.surfaceContainer,
              shape: const StadiumBorder(),
              elevation: 0,
              textStyle: const TextStyle(fontStyle: FontStyle.italic),
            ),
            onPressed: _tap,
            child: const Text('Add to bag'),
          ),
        ],
      ),
      const Caption('A button theme for every outlined button below it'),
      m.OutlinedButtonTheme(
        data: m.OutlinedButtonThemeData(
          style: m.OutlinedButton.styleFrom(
            side: BorderSide(color: palette.accent, width: 2),
            foregroundColor: palette.accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        child: SampleRow(
          children: <Widget>[
            m.OutlinedButton(
              key: const Key('BTN-51-theme-a'),
              onPressed: _tap,
              child: const Text('Small'),
            ),
            m.OutlinedButton(
              key: const Key('BTN-51-theme-b'),
              onPressed: _tap,
              child: const Text('Large'),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _cupertino(Palette palette) {
    return <Widget>[
      const Caption('color, borderRadius and pressedOpacity of the app\'s own'),
      SampleRow(
        children: <Widget>[
          c.CupertinoButton(
            key: const Key('BTN-51-pressed'),
            color: palette.accent,
            foregroundColor: palette.onAccent,
            disabledColor: palette.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(4),
            pressedOpacity: 0.7,
            onPressed: _tap,
            child: const Text('Check out'),
          ),
          c.CupertinoButton(
            key: const Key('BTN-51-pressed-disabled'),
            color: palette.accent,
            foregroundColor: palette.onAccent,
            disabledColor: palette.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(4),
            pressedOpacity: 0.7,
            onPressed: null,
            child: const Text('Check out'),
          ),
        ],
      ),
      const Caption('pressedOpacity 0.1, and 1.0 (no change when pressed)'),
      SampleRow(
        children: <Widget>[
          c.CupertinoButton(
            key: const Key('BTN-51-faint'),
            color: palette.primary,
            borderRadius: BorderRadius.circular(22),
            pressedOpacity: 0.1,
            onPressed: _tap,
            child: Text('Faint', style: TextStyle(color: palette.onPrimary)),
          ),
          c.CupertinoButton(
            key: const Key('BTN-51-steady'),
            color: palette.primary,
            borderRadius: BorderRadius.zero,
            pressedOpacity: 1,
            onPressed: _tap,
            child: Text('Steady', style: TextStyle(color: palette.onPrimary)),
          ),
        ],
      ),
    ];
  }
}

/// BTN-52: the buttons the framework draws for bars, with a readout in place of their action.
class Btn52 extends StatefulWidget {
  const Btn52({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn52> createState() => _Btn52State();
}

class _Btn52State extends State<Btn52> {
  String _last = 'none';

  void _press(String name) => setState(() => _last = name);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Pressed: $_last'),
      ],
    );
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('BackButton, CloseButton, DrawerButton, EndDrawerButton'),
      SampleRow(
        children: <Widget>[
          m.BackButton(
            key: const Key('BTN-52-back'),
            onPressed: () => _press('Back'),
          ),
          m.CloseButton(
            key: const Key('BTN-52-close'),
            onPressed: () => _press('Close'),
          ),
          m.DrawerButton(
            key: const Key('BTN-52-drawer'),
            onPressed: () => _press('Drawer'),
          ),
          m.EndDrawerButton(
            key: const Key('BTN-52-end-drawer'),
            onPressed: () => _press('End drawer'),
          ),
        ],
      ),
      const Caption('Their icons alone'),
      const SampleRow(
        spacing: 24,
        children: <Widget>[
          m.BackButtonIcon(key: Key('BTN-52-back-icon')),
          m.CloseButtonIcon(key: Key('BTN-52-close-icon')),
          m.DrawerButtonIcon(key: Key('BTN-52-drawer-icon')),
          m.EndDrawerButtonIcon(key: Key('BTN-52-end-drawer-icon')),
        ],
      ),
    ];
  }

  List<Widget> _cupertino() {
    return <Widget>[
      const Caption(
        'CupertinoNavigationBarBackButton, with a title and without',
      ),
      SampleRow(
        children: <Widget>[
          c.CupertinoNavigationBarBackButton(
            key: const Key('BTN-52-back-titled'),
            previousPageTitle: 'Catalog',
            onPressed: () => _press('Back to Catalog'),
          ),
          c.CupertinoNavigationBarBackButton(
            key: const Key('BTN-52-back'),
            onPressed: () => _press('Back'),
          ),
        ],
      ),
    ];
  }
}

/// BTN-F01: ink, the splash Material paints on its surface when it is touched.
class BtnF01 extends StatefulWidget {
  const BtnF01({super.key});

  @override
  State<BtnF01> createState() => _BtnF01State();
}

class _BtnF01State extends State<BtnF01> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget splash(String name, m.InteractiveInkFeatureFactory factory) {
      return m.Material(
        color: palette.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.small),
        clipBehavior: Clip.antiAlias,
        child: m.InkWell(
          key: Key('BTN-F01-$name'),
          splashFactory: factory,
          onTap: _tap,
          child: SizedBox(
            width: 96,
            height: 64,
            child: Center(child: Text(name)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('InkWell with InkSplash, InkRipple and InkSparkle'),
        SampleRow(
          children: <Widget>[
            splash('splash', m.InkSplash.splashFactory),
            splash('ripple', m.InkRipple.splashFactory),
            splash('sparkle', m.InkSparkle.splashFactory),
          ],
        ),
        const Caption(
          'InkResponse: a round splash that is not clipped to the box',
        ),
        m.InkResponse(
          key: const Key('BTN-F01-response'),
          onTap: _tap,
          radius: 40,
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(m.Icons.touch_app),
          ),
        ),
        const Caption('Ink with a decoration, and Ink.image'),
        SampleRow(
          children: <Widget>[
            m.Ink(
              key: const Key('BTN-F01-ink-decoration'),
              width: 120,
              height: 72,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[palette.accent, palette.accentContainer],
                ),
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: m.InkWell(
                onTap: _tap,
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: const Center(child: Text('Ink')),
              ),
            ),
            m.Ink.image(
              key: const Key('BTN-F01-ink-image'),
              image: const AssetImage('assets/catalog/gfx/catalog_tile.png'),
              fit: BoxFit.cover,
              width: 120,
              height: 72,
              child: m.InkWell(onTap: _tap),
            ),
          ],
        ),
        const Caption(
          'A splash that does not show: an opaque box covers the Material',
        ),
        m.Material(
          color: palette.surfaceContainer,
          child: m.InkWell(
            key: const Key('BTN-F01-covered'),
            onTap: _tap,
            child: DecoratedBox(
              decoration: BoxDecoration(color: palette.surfaceContainerHighest),
              child: const SizedBox(
                width: 200,
                height: 56,
                child: Center(child: Text('Covered')),
              ),
            ),
          ),
        ),
        Readout('Taps: $_taps'),
      ],
    );
  }
}

/// BTN-F02: the older Material buttons, which old apps still use.
class BtnF02 extends StatefulWidget {
  const BtnF02({super.key});

  @override
  State<BtnF02> createState() => _BtnF02State();
}

class _BtnF02State extends State<BtnF02> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('MaterialButton'),
        SampleRow(
          children: <Widget>[
            m.MaterialButton(
              key: const Key('BTN-F02-material'),
              color: palette.primary,
              textColor: palette.onPrimary,
              onPressed: _tap,
              child: const Text('Material'),
            ),
            m.MaterialButton(
              key: const Key('BTN-F02-material-disabled'),
              color: palette.primary,
              disabledColor: palette.surfaceContainerHigh,
              onPressed: null,
              child: const Text('Material'),
            ),
          ],
        ),
        const Caption('RawMaterialButton'),
        SampleRow(
          children: <Widget>[
            m.RawMaterialButton(
              key: const Key('BTN-F02-raw'),
              fillColor: palette.accent,
              shape: const CircleBorder(),
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              onPressed: _tap,
              child: Icon(m.Icons.play_arrow, color: palette.onAccent),
            ),
            m.RawMaterialButton(
              key: const Key('BTN-F02-raw-disabled'),
              fillColor: palette.surfaceContainerHigh,
              shape: const CircleBorder(),
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              onPressed: null,
              child: Icon(m.Icons.play_arrow, color: palette.outline),
            ),
          ],
        ),
        const Caption(
          'ButtonTheme: a minimum width and height for the MaterialButtons below it',
        ),
        m.ButtonTheme(
          minWidth: 160,
          height: 52,
          child: SampleRow(
            children: <Widget>[
              m.MaterialButton(
                key: const Key('BTN-F02-themed'),
                color: palette.secondaryContainer,
                onPressed: _tap,
                child: const Text('Themed'),
              ),
              m.MaterialButton(
                key: const Key('BTN-F02-themed-disabled'),
                disabledColor: palette.surfaceContainer,
                onPressed: null,
                child: const Text('Themed'),
              ),
            ],
          ),
        ),
        Readout('Taps: $_taps'),
      ],
    );
  }
}

/// BTN-F03: a button made by the app from a gesture detector and a box, as the shop's
/// buttons are. The same in both catalogs.
class BtnF03 extends StatefulWidget {
  const BtnF03({super.key});

  @override
  State<BtnF03> createState() => _BtnF03State();
}

class _BtnF03State extends State<BtnF03> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            _AppButton(
              key: const Key('BTN-F03-button'),
              label: 'Add to bag',
              onTap: () => setState(() => _taps++),
            ),
            const _AppButton(
              key: Key('BTN-F03-button-disabled'),
              label: 'Sold out',
              onTap: null,
            ),
          ],
        ),
        Readout('Taps: $_taps'),
      ],
    );
  }
}

/// A box that darkens while a finger is on it.
class _AppButton extends StatefulWidget {
  const _AppButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  State<_AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<_AppButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap != null && _pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final enabled = widget.onTap != null;
    final color = !enabled
        ? palette.surfaceContainerHigh
        : _pressed
        ? palette.secondary
        : palette.primary;
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.extraLarge),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Text(
            widget.label,
            style: AppType.labelLarge.copyWith(
              color: enabled ? palette.onPrimary : palette.outline,
            ),
          ),
        ),
      ),
    );
  }
}

/// BTN-F04: the states of a button, hovered, focused and pressed, shown in a readout. Hover
/// needs a mouse and the focus ring the Tab key.
class BtnF04 extends StatefulWidget {
  const BtnF04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<BtnF04> createState() => _BtnF04State();
}

class _BtnF04State extends State<BtnF04> {
  final WidgetStatesController _states = WidgetStatesController();
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;
  int _activations = 0;

  @override
  void initState() {
    super.initState();
    _states.addListener(_statesChanged);
  }

  void _statesChanged() => setState(() {});

  @override
  void dispose() {
    _states.removeListener(_statesChanged);
    _states.dispose();
    super.dispose();
  }

  String _names(Iterable<String> names) =>
      names.isEmpty ? 'none' : names.join(', ');

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final detectorStates = <String>[
      if (_hovered) 'hovered',
      if (_focused) 'focused',
      if (_pressed) 'pressed',
    ];
    final box = _detector(palette);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.set == CatalogSet.material) ...<Widget>[
          const Caption('FilledButton with a WidgetStatesController'),
          m.FilledButton(
            key: const Key('BTN-F04-button'),
            statesController: _states,
            onPressed: () => setState(() => _activations++),
            child: const Text('Watch my states'),
          ),
          Readout('Button: ${_names(_states.value.map((s) => s.name))}'),
        ],
        Caption(
          widget.set == CatalogSet.material
              ? 'FocusableActionDetector around a box'
              : 'CupertinoFocusHalo and FocusableActionDetector around a box',
        ),
        switch (widget.set) {
          CatalogSet.material => box,
          CatalogSet.cupertino => c.CupertinoFocusHalo.withRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: box,
          ),
        },
        Readout('Box: ${_names(detectorStates)}'),
        Readout('Activations: $_activations'),
      ],
    );
  }

  Widget _detector(Palette palette) {
    final color = _pressed
        ? palette.secondary
        : _hovered
        ? palette.surfaceContainerHighest
        : palette.surfaceContainer;
    return FocusableActionDetector(
      key: const Key('BTN-F04-detector'),
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => setState(() => _activations++),
        ),
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () => setState(() => _activations++),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.small),
            border: Border.all(
              color: _focused && widget.set == CatalogSet.material
                  ? palette.primary
                  : palette.outlineVariant,
              width: _focused && widget.set == CatalogSet.material ? 3 : 1,
            ),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Text('Hover, focus or press me'),
          ),
        ),
      ),
    );
  }
}
