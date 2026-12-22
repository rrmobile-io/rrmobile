import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// SEL-01 to SEL-03: checkboxes, radio buttons and switches.

/// A control with a label beside it, made of base widgets.
class Labelled extends StatelessWidget {
  const Labelled({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        child,
        const SizedBox(width: 6),
        Text(
          label,
          style: AppType.bodyMedium.copyWith(
            color: Palette.of(context).onSurface,
          ),
        ),
      ],
    );
  }
}

/// SEL-01: a checkbox off, on, mixed, disabled and with an error; a parent box over three.
class Sel01 extends StatefulWidget {
  const Sel01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel01> createState() => _Sel01State();
}

class _Sel01State extends State<Sel01> {
  bool _off = false;
  bool _on = true;
  bool? _mixed;
  bool _error = false;
  final List<bool> _children = <bool>[true, false, false];
  static const List<String> _names = <String>['Shirts', 'Scarves', 'Totes'];

  /// The parent's value: on when all are on, off when none are, mixed otherwise.
  bool? get _parent {
    if (_children.every((v) => v)) {
      return true;
    }
    if (_children.every((v) => !v)) {
      return false;
    }
    return null;
  }

  void _setParent(bool? value) {
    // From mixed, a tap turns every child on.
    final next = _parent != true;
    setState(() {
      for (var i = 0; i < _children.length; i++) {
        _children[i] = next;
      }
    });
  }

  Widget _box(
    String part,
    bool? value,
    ValueChanged<bool?>? onChanged, {
    bool tristate = false,
    bool isError = false,
  }) {
    return switch (widget.set) {
      CatalogSet.material => m.Checkbox(
        key: Key('SEL-01-$part'),
        value: value,
        tristate: tristate,
        isError: isError,
        onChanged: onChanged,
      ),
      CatalogSet.cupertino => c.CupertinoCheckbox(
        key: Key('SEL-01-$part'),
        value: value,
        tristate: tristate,
        onChanged: onChanged,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final states = SampleRow(
      children: <Widget>[
        Labelled(
          label: 'Off',
          child: _box('off', _off, (v) => setState(() => _off = v!)),
        ),
        Labelled(
          label: 'On',
          child: _box('on', _on, (v) => setState(() => _on = v!)),
        ),
        Labelled(
          label: 'Mixed',
          child: _box(
            'mixed',
            _mixed,
            (v) => setState(() => _mixed = v),
            tristate: true,
          ),
        ),
        Labelled(
          label: 'Disabled off',
          child: _box('disabled-off', false, null),
        ),
        Labelled(label: 'Disabled on', child: _box('disabled-on', true, null)),
        if (widget.set == CatalogSet.material)
          Labelled(
            label: 'Error',
            child: _box(
              'error',
              _error,
              (v) => setState(() => _error = v!),
              isError: true,
            ),
          ),
      ],
    );

    final Widget tree = switch (widget.set) {
      CatalogSet.material => Column(
        children: <Widget>[
          m.CheckboxListTile(
            key: const Key('SEL-01-parent'),
            tristate: true,
            value: _parent,
            onChanged: _setParent,
            title: const Text('All kinds'),
            controlAffinity: m.ListTileControlAffinity.leading,
          ),
          for (final (i, name) in _names.indexed)
            m.CheckboxListTile(
              key: Key('SEL-01-child-$i'),
              value: _children[i],
              onChanged: (v) => setState(() => _children[i] = v!),
              title: Text(name),
              controlAffinity: m.ListTileControlAffinity.leading,
              contentPadding: const EdgeInsetsDirectional.only(start: 40),
            ),
        ],
      ),
      CatalogSet.cupertino => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Labelled(
            label: 'All kinds',
            child: _box('parent', _parent, _setParent, tristate: true),
          ),
          for (final (i, name) in _names.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 28),
              child: Labelled(
                label: name,
                child: _box(
                  'child-$i',
                  _children[i],
                  (v) => setState(() => _children[i] = v!),
                ),
              ),
            ),
        ],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        states,
        if (widget.set == CatalogSet.cupertino)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'CupertinoCheckbox has no error state.',
              style: AppType.bodySmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 12),
        Caption(
          widget.set == CatalogSet.material
              ? 'CheckboxListTile: a parent over three children'
              : 'A parent box over three children',
        ),
        tree,
        Readout(
          key: const Key('SEL-01-readout'),
          'Parent: ${switch (_parent) {
            true => 'on',
            false => 'off',
            null => 'mixed',
          }} · mixed box: ${_mixed == null ? 'mixed' : (_mixed! ? 'on' : 'off')}',
        ),
      ],
    );
  }
}

/// SEL-02: a group of three radio buttons, one disabled, and a group that can be cleared.
class Sel02 extends StatefulWidget {
  const Sel02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel02> createState() => _Sel02State();
}

class _Sel02State extends State<Sel02> {
  static const List<String> _sizes = <String>['Small', 'Medium', 'Large'];
  String? _size = 'Medium';
  String? _tile = 'Small';
  String? _toggleable = 'Large';
  String? _raw = 'Small';

  Widget _radio(String value, {bool enabled = true, bool toggleable = false}) {
    return switch (widget.set) {
      CatalogSet.material => m.Radio<String>(
        value: value,
        enabled: enabled,
        toggleable: toggleable,
      ),
      CatalogSet.cupertino => c.CupertinoRadio<String>(
        value: value,
        enabled: enabled,
        toggleable: toggleable,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('RadioGroup of three; Large is disabled'),
        RadioGroup<String>(
          groupValue: _size,
          onChanged: (v) => setState(() => _size = v),
          child: SampleRow(
            key: const Key('SEL-02-group'),
            children: <Widget>[
              for (final size in _sizes)
                Labelled(
                  key: Key('SEL-02-${size.toLowerCase()}'),
                  label: size,
                  child: _radio(size, enabled: size != 'Large'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Caption('toggleable: a second tap clears the choice'),
        RadioGroup<String>(
          groupValue: _toggleable,
          onChanged: (v) => setState(() => _toggleable = v),
          child: SampleRow(
            key: const Key('SEL-02-toggleable'),
            children: <Widget>[
              for (final size in _sizes)
                Labelled(label: size, child: _radio(size, toggleable: true)),
            ],
          ),
        ),
        if (widget.set == CatalogSet.material) ...<Widget>[
          const SizedBox(height: 12),
          const Caption('RadioListTile'),
          RadioGroup<String>(
            groupValue: _tile,
            onChanged: (v) => setState(() => _tile = v),
            child: Column(
              key: const Key('SEL-02-tiles'),
              children: <Widget>[
                for (final size in _sizes)
                  m.RadioListTile<String>(
                    value: size,
                    title: Text(size),
                    enabled: size != 'Large',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Caption('RawRadio with a look of the app\'s own'),
          RadioGroup<String>(
            groupValue: _raw,
            onChanged: (v) => setState(() => _raw = v),
            child: Builder(
              builder: (context) {
                final registry = RadioGroup.maybeOf<String>(context);
                return SampleRow(
                  key: const Key('SEL-02-raw'),
                  children: <Widget>[
                    for (final size in _sizes)
                      _OwnRadio(
                        value: size,
                        registry: registry,
                        palette: palette,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
        Readout(
          key: const Key('SEL-02-readout'),
          'Size: ${_size ?? '-'} · toggleable: ${_toggleable ?? 'none'}'
          '${widget.set == CatalogSet.material ? ' · tile: ${_tile ?? '-'} · raw: ${_raw ?? '-'}' : ''}',
        ),
      ],
    );
  }
}

/// A `RawRadio` drawn as a pill with its label, as an app that wants its own radio look does.
class _OwnRadio extends StatefulWidget {
  const _OwnRadio({
    required this.value,
    required this.registry,
    required this.palette,
  });

  final String value;
  final RadioGroupRegistry<String>? registry;
  final Palette palette;

  @override
  State<_OwnRadio> createState() => _OwnRadioState();
}

class _OwnRadioState extends State<_OwnRadio> {
  final FocusNode _focus = FocusNode(debugLabel: 'SEL-02-raw');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return RawRadio<String>(
      value: widget.value,
      mouseCursor: WidgetStateProperty.all<MouseCursor>(
        SystemMouseCursors.click,
      ),
      toggleable: false,
      focusNode: _focus,
      autofocus: false,
      groupRegistry: widget.registry,
      enabled: true,
      builder: (context, state) {
        final selected = state.value ?? false;
        return state.buildToggleableWithChild(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? palette.primary : palette.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.large),
              border: Border.all(color: palette.outline),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                widget.value,
                style: AppType.labelLarge.copyWith(
                  color: selected ? palette.onPrimary : palette.onSurface,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// SEL-03: a switch off, on, disabled, and with colors of the app's own.
class Sel03 extends StatefulWidget {
  const Sel03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel03> createState() => _Sel03State();
}

class _Sel03State extends State<Sel03> {
  bool _off = false;
  bool _on = true;
  bool _colored = true;
  bool _icon = true;
  bool _tile = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final Widget samples = switch (widget.set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SampleRow(
            children: <Widget>[
              Labelled(
                label: 'Off',
                child: m.Switch(
                  key: const Key('SEL-03-off'),
                  value: _off,
                  onChanged: (v) => setState(() => _off = v),
                ),
              ),
              Labelled(
                label: 'On',
                child: m.Switch(
                  key: const Key('SEL-03-on'),
                  value: _on,
                  onChanged: (v) => setState(() => _on = v),
                ),
              ),
              const Labelled(
                label: 'Disabled',
                child: m.Switch(
                  key: Key('SEL-03-disabled'),
                  value: true,
                  onChanged: null,
                ),
              ),
              Labelled(
                label: 'thumbIcon',
                child: m.Switch(
                  key: const Key('SEL-03-thumb-icon'),
                  value: _icon,
                  thumbIcon: WidgetStateProperty.resolveWith<m.Icon?>(
                    (states) => states.contains(WidgetState.selected)
                        ? const m.Icon(m.Icons.check)
                        : const m.Icon(m.Icons.close),
                  ),
                  onChanged: (v) => setState(() => _icon = v),
                ),
              ),
              Labelled(
                label: 'Own colors',
                child: m.Switch(
                  key: const Key('SEL-03-colored'),
                  value: _colored,
                  activeThumbColor: palette.onAccent,
                  activeTrackColor: palette.accent,
                  inactiveThumbColor: palette.accent,
                  inactiveTrackColor: palette.accentContainer,
                  onChanged: (v) => setState(() => _colored = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          m.SwitchListTile(
            key: const Key('SEL-03-tile'),
            value: _tile,
            title: const Text('SwitchListTile'),
            subtitle: const Text('The whole row toggles'),
            onChanged: (v) => setState(() => _tile = v),
          ),
        ],
      ),
      CatalogSet.cupertino => SampleRow(
        children: <Widget>[
          Labelled(
            label: 'Off',
            child: c.CupertinoSwitch(
              key: const Key('SEL-03-off'),
              value: _off,
              onChanged: (v) => setState(() => _off = v),
            ),
          ),
          Labelled(
            label: 'On',
            child: c.CupertinoSwitch(
              key: const Key('SEL-03-on'),
              value: _on,
              onChanged: (v) => setState(() => _on = v),
            ),
          ),
          const Labelled(
            label: 'Disabled',
            child: c.CupertinoSwitch(
              key: Key('SEL-03-disabled'),
              value: true,
              onChanged: null,
            ),
          ),
          Labelled(
            label: 'Own colors',
            child: c.CupertinoSwitch(
              key: const Key('SEL-03-colored'),
              value: _colored,
              activeTrackColor: palette.accent,
              inactiveTrackColor: palette.accentContainer,
              thumbColor: palette.surfaceContainerLowest,
              onChanged: (v) => setState(() => _colored = v),
            ),
          ),
        ],
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        samples,
        Readout(
          key: const Key('SEL-03-readout'),
          'Off: $_off · on: $_on · own colors: $_colored',
        ),
      ],
    );
  }
}
