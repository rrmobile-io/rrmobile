import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog_set.dart';
import '../../row.dart';

// BTN-01 to BTN-03: the plain buttons, the icon buttons and the icon buttons that toggle.

/// BTN-01: every kind of text button, enabled and disabled, with a count of the taps.
class Btn01 extends StatefulWidget {
  const Btn01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn01> createState() => _Btn01State();
}

class _Btn01State extends State<Btn01> {
  int _taps = 0;
  bool _selected = false;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Taps: $_taps'),
      ],
    );
  }

  /// One enabled and one disabled copy of a button, side by side.
  Widget _pair(
    String name,
    Widget Function(Key key, VoidCallback? onPressed) build,
  ) {
    return SampleRow(
      children: <Widget>[
        build(Key('BTN-01-$name'), _tap),
        build(Key('BTN-01-$name-disabled'), null),
      ],
    );
  }

  List<Widget> _material() {
    const add = Icon(m.Icons.add);
    return <Widget>[
      const Caption('FilledButton'),
      _pair(
        'filled',
        (k, on) =>
            m.FilledButton(key: k, onPressed: on, child: const Text('Filled')),
      ),
      _pair(
        'filled-icon',
        (k, on) => m.FilledButton.icon(
          key: k,
          onPressed: on,
          icon: add,
          label: const Text('Filled'),
        ),
      ),
      const Caption('FilledButton.tonal'),
      _pair(
        'tonal',
        (k, on) => m.FilledButton.tonal(
          key: k,
          onPressed: on,
          child: const Text('Tonal'),
        ),
      ),
      _pair(
        'tonal-icon',
        (k, on) => m.FilledButton.tonalIcon(
          key: k,
          onPressed: on,
          icon: add,
          label: const Text('Tonal'),
        ),
      ),
      const Caption('ElevatedButton'),
      _pair(
        'elevated',
        (k, on) => m.ElevatedButton(
          key: k,
          onPressed: on,
          child: const Text('Elevated'),
        ),
      ),
      _pair(
        'elevated-icon',
        (k, on) => m.ElevatedButton.icon(
          key: k,
          onPressed: on,
          icon: add,
          label: const Text('Elevated'),
        ),
      ),
      const Caption('OutlinedButton'),
      _pair(
        'outlined',
        (k, on) => m.OutlinedButton(
          key: k,
          onPressed: on,
          child: const Text('Outlined'),
        ),
      ),
      _pair(
        'outlined-icon',
        (k, on) => m.OutlinedButton.icon(
          key: k,
          onPressed: on,
          icon: add,
          label: const Text('Outlined'),
        ),
      ),
      const Caption('TextButton'),
      _pair(
        'text',
        (k, on) =>
            m.TextButton(key: k, onPressed: on, child: const Text('Text')),
      ),
      _pair(
        'text-icon',
        (k, on) => m.TextButton.icon(
          key: k,
          onPressed: on,
          icon: add,
          label: const Text('Text'),
        ),
      ),
      // The Material 3 Expressive look is turned on for this part only, by a button theme.
      m.FilledButtonTheme(
        data: const m.FilledButtonThemeData(
          variant: m.StyleVariant.material3Expressive,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Caption('Material 3 Expressive: each size'),
            SampleRow(
              children: <Widget>[
                for (final size in m.ButtonSizeVariant.values)
                  m.FilledButton(
                    key: Key('BTN-01-expressive-${size.name}'),
                    style: m.FilledButton.styleFrom(sizeVariant: size),
                    onPressed: _tap,
                    child: Text(_sizeLabel(size)),
                  ),
              ],
            ),
            const Caption('Material 3 Expressive: round, square, a toggle'),
            SampleRow(
              children: <Widget>[
                m.FilledButton(
                  key: const Key('BTN-01-round'),
                  style: m.FilledButton.styleFrom(
                    shapeVariant: m.ButtonShapeVariant.round,
                  ),
                  onPressed: _tap,
                  child: const Text('Round'),
                ),
                m.FilledButton(
                  key: const Key('BTN-01-square'),
                  style: m.FilledButton.styleFrom(
                    shapeVariant: m.ButtonShapeVariant.square,
                  ),
                  onPressed: _tap,
                  child: const Text('Square'),
                ),
                m.FilledButton.tonal(
                  key: const Key('BTN-01-toggle'),
                  isSelected: _selected,
                  onPressed: () => setState(() {
                    _selected = !_selected;
                    _taps++;
                  }),
                  child: Text(_selected ? 'On' : 'Off'),
                ),
                m.FilledButton(
                  key: const Key('BTN-01-expressive-disabled'),
                  onPressed: null,
                  child: const Text('Disabled'),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  String _sizeLabel(m.ButtonSizeVariant size) {
    return switch (size) {
      m.ButtonSizeVariant.xSmall => 'XS',
      m.ButtonSizeVariant.small => 'S',
      m.ButtonSizeVariant.medium => 'M',
      m.ButtonSizeVariant.large => 'L',
      m.ButtonSizeVariant.xLarge => 'XL',
    };
  }

  List<Widget> _cupertino() {
    Widget kind(
      String name,
      Widget Function(
        Key key,
        c.CupertinoButtonSize size,
        VoidCallback? onPressed,
      )
      build,
    ) {
      return SampleRow(
        children: <Widget>[
          for (final size in c.CupertinoButtonSize.values) ...<Widget>[
            build(Key('BTN-01-$name-${size.name}'), size, _tap),
            build(Key('BTN-01-$name-${size.name}-disabled'), size, null),
          ],
        ],
      );
    }

    return <Widget>[
      const Caption(
        'CupertinoButton: small, medium, large; each enabled and disabled',
      ),
      kind(
        'plain',
        (k, size, on) => c.CupertinoButton(
          key: k,
          sizeStyle: size,
          onPressed: on,
          child: const Text('Plain'),
        ),
      ),
      const Caption('CupertinoButton.tinted'),
      kind(
        'tinted',
        (k, size, on) => c.CupertinoButton.tinted(
          key: k,
          sizeStyle: size,
          onPressed: on,
          child: const Text('Tinted'),
        ),
      ),
      const Caption('CupertinoButton.filled'),
      kind(
        'filled',
        (k, size, on) => c.CupertinoButton.filled(
          key: k,
          sizeStyle: size,
          onPressed: on,
          child: const Text('Filled'),
        ),
      ),
    ];
  }
}

/// BTN-02: the icon buttons, enabled and disabled.
class Btn02 extends StatefulWidget {
  const Btn02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn02> createState() => _Btn02State();
}

class _Btn02State extends State<Btn02> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Taps: $_taps'),
      ],
    );
  }

  List<Widget> _material() {
    const icon = Icon(m.Icons.favorite_border);
    Widget pair(
      String name,
      Widget Function(Key key, VoidCallback? onPressed) build,
    ) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Caption(name),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              build(Key('BTN-02-$name'), _tap),
              build(Key('BTN-02-$name-disabled'), null),
            ],
          ),
        ],
      );
    }

    return <Widget>[
      SampleRow(
        children: <Widget>[
          pair(
            'standard',
            (k, on) => m.IconButton(key: k, onPressed: on, icon: icon),
          ),
          pair(
            'filled',
            (k, on) => m.IconButton.filled(key: k, onPressed: on, icon: icon),
          ),
          pair(
            'tonal',
            (k, on) =>
                m.IconButton.filledTonal(key: k, onPressed: on, icon: icon),
          ),
          pair(
            'outlined',
            (k, on) => m.IconButton.outlined(key: k, onPressed: on, icon: icon),
          ),
        ],
      ),
      // The Material 3 Expressive look, for this part only.
      m.IconButtonTheme(
        data: const m.IconButtonThemeData(
          variant: m.StyleVariant.material3Expressive,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Caption('Material 3 Expressive: each size'),
            SampleRow(
              children: <Widget>[
                for (final size in m.ButtonSizeVariant.values)
                  m.IconButton.filled(
                    key: Key('BTN-02-expressive-${size.name}'),
                    style: m.IconButton.styleFrom(sizeVariant: size),
                    onPressed: _tap,
                    icon: icon,
                  ),
              ],
            ),
            const Caption(
              'Material 3 Expressive: narrow, standard, wide; square',
            ),
            SampleRow(
              children: <Widget>[
                for (final width in m.IconButtonWidthVariant.values)
                  m.IconButton.filledTonal(
                    key: Key('BTN-02-expressive-${width.name}'),
                    style: m.IconButton.styleFrom(iconButtonWidth: width),
                    onPressed: _tap,
                    icon: icon,
                  ),
                m.IconButton.outlined(
                  key: const Key('BTN-02-expressive-square'),
                  style: m.IconButton.styleFrom(
                    shapeVariant: m.ButtonShapeVariant.square,
                  ),
                  onPressed: _tap,
                  icon: icon,
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _cupertino() {
    Widget button(
      String name,
      IconData icon,
      VoidCallback? onPressed, {
      bool filled = false,
    }) {
      final child = Icon(icon);
      return filled
          ? c.CupertinoButton.filled(
              key: Key('BTN-02-$name'),
              padding: const EdgeInsets.all(10),
              minimumSize: const Size.square(44),
              onPressed: onPressed,
              child: child,
            )
          : c.CupertinoButton(
              key: Key('BTN-02-$name'),
              padding: const EdgeInsets.all(10),
              minimumSize: const Size.square(44),
              onPressed: onPressed,
              child: child,
            );
    }

    return <Widget>[
      const Caption('CupertinoButton with an Icon; enabled and disabled'),
      SampleRow(
        children: <Widget>[
          button('heart', c.CupertinoIcons.heart, _tap),
          button('heart-disabled', c.CupertinoIcons.heart, null),
          button('share', c.CupertinoIcons.share, _tap),
          button('share-disabled', c.CupertinoIcons.share, null),
          button('add', c.CupertinoIcons.add, _tap, filled: true),
          button('add-disabled', c.CupertinoIcons.add, null, filled: true),
        ],
      ),
    ];
  }
}

/// BTN-03: icon buttons that toggle between two icons.
class Btn03 extends StatefulWidget {
  const Btn03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn03> createState() => _Btn03State();
}

class _Btn03State extends State<Btn03> {
  // One flag per look, so each toggles on its own.
  final Map<String, bool> _on = <String, bool>{
    'standard': false,
    'filled': true,
    'tonal': false,
    'outlined': true,
  };

  void _toggle(String name) => setState(() => _on[name] = !_on[name]!);

  String get _summary =>
      _on.entries.map((e) => '${e.key} ${e.value ? 'on' : 'off'}').join(', ');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout(_summary),
      ],
    );
  }

  List<Widget> _material() {
    const off = Icon(m.Icons.bookmark_border);
    const on = Icon(m.Icons.bookmark);
    return <Widget>[
      const Caption(
        'IconButton with isSelected and selectedIcon: standard, filled, tonal, outlined',
      ),
      SampleRow(
        children: <Widget>[
          m.IconButton(
            key: const Key('BTN-03-standard'),
            isSelected: _on['standard'],
            selectedIcon: on,
            icon: off,
            onPressed: () => _toggle('standard'),
          ),
          m.IconButton.filled(
            key: const Key('BTN-03-filled'),
            isSelected: _on['filled'],
            selectedIcon: on,
            icon: off,
            onPressed: () => _toggle('filled'),
          ),
          m.IconButton.filledTonal(
            key: const Key('BTN-03-tonal'),
            isSelected: _on['tonal'],
            selectedIcon: on,
            icon: off,
            onPressed: () => _toggle('tonal'),
          ),
          m.IconButton.outlined(
            key: const Key('BTN-03-outlined'),
            isSelected: _on['outlined'],
            selectedIcon: on,
            icon: off,
            onPressed: () => _toggle('outlined'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _cupertino() {
    Widget toggle(String name, IconData off, IconData on) {
      final selected = _on[name]!;
      return c.CupertinoButton(
        key: Key('BTN-03-$name'),
        padding: const EdgeInsets.all(10),
        minimumSize: const Size.square(44),
        onPressed: () => _toggle(name),
        child: Icon(selected ? on : off),
      );
    }

    return <Widget>[
      const Caption('CupertinoButton that swaps its icon'),
      SampleRow(
        children: <Widget>[
          toggle(
            'standard',
            c.CupertinoIcons.bookmark,
            c.CupertinoIcons.bookmark_fill,
          ),
          toggle('filled', c.CupertinoIcons.heart, c.CupertinoIcons.heart_fill),
          toggle('tonal', c.CupertinoIcons.star, c.CupertinoIcons.star_fill),
          toggle('outlined', c.CupertinoIcons.bell, c.CupertinoIcons.bell_fill),
        ],
      ),
    ];
  }
}
