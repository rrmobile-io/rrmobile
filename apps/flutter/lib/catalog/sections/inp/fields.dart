import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// INP-01 to INP-05: the text field itself, its borders, formatters, a secure field and a field
// with a decoration of the app's own.

/// INP-01: a text field in each of its states.
class Inp01 extends StatefulWidget {
  const Inp01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp01> createState() => _Inp01State();
}

class _Inp01State extends State<Inp01> with OwnedNotifiers {
  late final TextEditingController _empty = textController();
  late final TextEditingController _filled = textController('Linen shirt');
  late final TextEditingController _focused = textController('Tap the button');
  late final FocusNode _focusNode = focusNode('INP-01-focused');
  late final TextEditingController _disabled = textController('Not editable');
  late final TextEditingController _readOnly = textController('Read only');
  late final TextEditingController _error = textController('ab');
  late final TextEditingController _decorated = textController();

  @override
  Widget build(BuildContext context) {
    final focusButton = Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SetButton(
        key: const Key('INP-01-focus'),
        label: 'Focus the field',
        onPressed: _focusNode.requestFocus,
      ),
    );
    return switch (widget.set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          m.TextField(
            key: const Key('INP-01-empty'),
            controller: _empty,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Empty',
              hintText: 'A hint',
            ),
          ),
          gap,
          m.TextField(
            key: const Key('INP-01-filled'),
            controller: _filled,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Filled',
            ),
          ),
          gap,
          m.TextField(
            key: const Key('INP-01-focused'),
            controller: _focused,
            focusNode: _focusNode,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Focused',
            ),
          ),
          focusButton,
          gap,
          m.TextField(
            key: const Key('INP-01-disabled'),
            controller: _disabled,
            enabled: false,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Disabled',
            ),
          ),
          gap,
          m.TextField(
            key: const Key('INP-01-read-only'),
            controller: _readOnly,
            readOnly: true,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Read-only',
            ),
          ),
          gap,
          m.TextField(
            key: const Key('INP-01-error'),
            controller: _error,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'With an error',
              errorText: 'At least three letters',
            ),
          ),
          gap,
          m.TextField(
            key: const Key('INP-01-decorated'),
            controller: _decorated,
            maxLength: 20,
            decoration: const m.InputDecoration(
              filled: true,
              labelText: 'Label',
              helperText: 'Helper text',
              prefixIcon: m.Icon(m.Icons.search),
              suffixText: 'kg',
            ),
          ),
        ],
      ),
      CatalogSet.cupertino => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          c.CupertinoTextField(
            key: const Key('INP-01-empty'),
            controller: _empty,
            placeholder: 'A placeholder',
          ),
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-filled'),
            controller: _filled,
          ),
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-focused'),
            controller: _focused,
            focusNode: _focusNode,
          ),
          focusButton,
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-disabled'),
            controller: _disabled,
            enabled: false,
          ),
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-read-only'),
            controller: _readOnly,
            readOnly: true,
          ),
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-error'),
            controller: _error,
            decoration: BoxDecoration(
              color: Palette.of(context).surfaceContainerLowest,
              border: Border.all(color: Palette.of(context).error),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const ErrorLine('At least three letters'),
          gap,
          c.CupertinoTextField(
            key: const Key('INP-01-decorated'),
            controller: _decorated,
            placeholder: 'Prefix, suffix and clear',
            prefix: const Padding(
              padding: EdgeInsetsDirectional.only(start: 8),
              child: c.Icon(c.CupertinoIcons.search),
            ),
            suffix: const Padding(
              padding: EdgeInsetsDirectional.only(end: 8),
              child: Text('kg'),
            ),
            clearButtonMode: c.OverlayVisibilityMode.always,
          ),
        ],
      ),
    };
  }
}

/// INP-02: the same states as INP-01, with each border.
class Inp02 extends StatefulWidget {
  const Inp02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp02> createState() => _Inp02State();
}

class _Inp02State extends State<Inp02> with OwnedNotifiers {
  // One set of fields per border: empty, filled, disabled, and with an error.
  late final List<List<TextEditingController>> _fields =
      <List<TextEditingController>>[
        for (var i = 0; i < 2; i++)
          <TextEditingController>[
            textController(),
            textController('Linen shirt'),
            textController('Not editable'),
            textController('ab'),
          ],
      ];

  static const List<String> _states = <String>[
    'empty',
    'filled',
    'disabled',
    'error',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return switch (widget.set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (index, border) in <(String, m.InputBorder)>[
            ('outlined', const m.OutlineInputBorder()),
            ('underline', const m.UnderlineInputBorder()),
          ].indexed) ...<Widget>[
            Caption(index == 0 ? 'OutlineInputBorder' : 'UnderlineInputBorder'),
            for (final (s, state) in _states.indexed) ...<Widget>[
              smallGap,
              m.TextField(
                key: Key('INP-02-${border.$1}-$state'),
                controller: _fields[index][s],
                enabled: state != 'disabled',
                decoration: m.InputDecoration(
                  border: border.$2,
                  labelText: _label(state),
                  hintText: state == 'empty' ? 'A hint' : null,
                  errorText: state == 'error' ? 'At least three letters' : null,
                ),
              ),
            ],
            gap,
          ],
        ],
      ),
      CatalogSet.cupertino => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Caption('CupertinoTextField.borderless'),
          for (final (s, state) in _states.indexed) ...<Widget>[
            smallGap,
            c.CupertinoTextField.borderless(
              key: Key('INP-02-borderless-$state'),
              controller: _fields[0][s],
              enabled: state != 'disabled',
              placeholder: _label(state),
            ),
            if (state == 'error') const ErrorLine('At least three letters'),
          ],
          gap,
          const Caption('A BoxDecoration of the app\'s own'),
          for (final (s, state) in _states.indexed) ...<Widget>[
            smallGap,
            c.CupertinoTextField(
              key: Key('INP-02-own-$state'),
              controller: _fields[1][s],
              enabled: state != 'disabled',
              placeholder: _label(state),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: state == 'disabled'
                    ? palette.surfaceContainerHigh
                    : palette.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.small),
                border: Border(
                  bottom: BorderSide(
                    color: state == 'error' ? palette.error : palette.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            if (state == 'error') const ErrorLine('At least three letters'),
          ],
        ],
      ),
    };
  }

  String _label(String state) => switch (state) {
    'empty' => 'Empty',
    'filled' => 'Filled',
    'disabled' => 'Disabled',
    _ => 'With an error',
  };
}

/// Shapes a phone number as it is typed: digits only, as 555 012 3456.
class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 3 || i == 6) {
        buffer.write(' ');
      }
      buffer.write(limited[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// INP-03: fields whose input is shaped by formatters.
class Inp03 extends StatefulWidget {
  const Inp03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp03> createState() => _Inp03State();
}

class _Inp03State extends State<Inp03> with OwnedNotifiers {
  late final TextEditingController _digits = textController();
  late final TextEditingController _limited = textController();
  late final TextEditingController _capitals = textController();
  late final TextEditingController _phone = textController();

  @override
  Widget build(BuildContext context) {
    Widget field(
      String part,
      String label,
      TextEditingController controller, {
      List<TextInputFormatter>? formatters,
      int? maxLength,
      TextCapitalization capitalization = TextCapitalization.none,
      TextInputType? keyboardType,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SetField(
            key: Key('INP-03-$part'),
            set: widget.set,
            controller: controller,
            label: label,
            inputFormatters: formatters,
            maxLength: maxLength,
            textCapitalization: capitalization,
            keyboardType: keyboardType,
            onChanged: (_) => setState(() {}),
          ),
          Readout(
            key: Key('INP-03-$part-value'),
            'Value: "${controller.text}"',
          ),
          gap,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        field(
          'digits',
          'Digits only',
          _digits,
          formatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          keyboardType: TextInputType.number,
        ),
        field(
          'length',
          'At most 8 letters',
          _limited,
          formatters: <TextInputFormatter>[LengthLimitingTextInputFormatter(8)],
          maxLength: 8,
        ),
        field(
          'capitals',
          'All capitals',
          _capitals,
          capitalization: TextCapitalization.characters,
          formatters: <TextInputFormatter>[_UpperCaseFormatter()],
        ),
        field(
          'phone',
          'Phone number',
          _phone,
          formatters: <TextInputFormatter>[PhoneNumberFormatter()],
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }
}

/// Turns letters into capitals, for keyboards that do not follow `TextCapitalization`.
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

/// INP-04: a password field, empty and filled, and one with another obscuring character.
class Inp04 extends StatefulWidget {
  const Inp04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp04> createState() => _Inp04State();
}

class _Inp04State extends State<Inp04> with OwnedNotifiers {
  late final TextEditingController _empty = textController();
  late final TextEditingController _filled = textController('demo-pass-4');
  late final TextEditingController _star = textController('demo-pass-4');

  @override
  Widget build(BuildContext context) {
    Widget field(
      String part,
      String label,
      TextEditingController controller, {
      String character = '•',
    }) {
      final Widget input = switch (widget.set) {
        CatalogSet.material => m.TextField(
          key: Key('INP-04-$part'),
          controller: controller,
          obscureText: true,
          obscuringCharacter: character,
          onChanged: (_) => setState(() {}),
          decoration: m.InputDecoration(
            labelText: label,
            border: const m.OutlineInputBorder(),
          ),
        ),
        CatalogSet.cupertino => c.CupertinoTextField(
          key: Key('INP-04-$part'),
          controller: controller,
          obscureText: true,
          obscuringCharacter: character,
          placeholder: label,
          onChanged: (_) => setState(() {}),
        ),
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          input,
          // A private field shows its length only, never its text.
          Readout(
            key: Key('INP-04-$part-length'),
            'Length: ${controller.text.length}',
          ),
          gap,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        field('empty', 'Password', _empty),
        field('filled', 'Password', _filled),
        field('star', 'Password, shown as *', _star, character: '*'),
      ],
    );
  }
}

/// INP-05: an `EditableText` inside a frame of the app's own, as the shop's fields are; under
/// Material also an `InputDecorator` and a field with a collapsed decoration.
class Inp05 extends StatefulWidget {
  const Inp05({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp05> createState() => _Inp05State();
}

class _Inp05State extends State<Inp05> with OwnedNotifiers {
  late final TextEditingController _framed = textController();
  late final FocusNode _framedFocus = focusNode('INP-05-framed');
  late final TextEditingController _collapsed = textController();

  @override
  void initState() {
    super.initState();
    _framedFocus.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final framed = GestureDetector(
      key: const Key('INP-05-frame'),
      onTap: _framedFocus.requestFocus,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.large),
          border: Border.all(
            color: _framedFocus.hasFocus ? palette.primary : palette.outline,
            width: _framedFocus.hasFocus ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Text(
                '✉',
                style: AppType.titleMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Stack(
                  children: <Widget>[
                    if (_framed.text.isEmpty)
                      IgnorePointer(
                        child: Text(
                          'Your email',
                          style: AppType.bodyLarge.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    EditableText(
                      key: const Key('INP-05-framed'),
                      controller: _framed,
                      focusNode: _framedFocus,
                      style: AppType.bodyLarge.copyWith(
                        color: palette.onSurface,
                      ),
                      cursorColor: palette.accent,
                      backgroundCursorColor: palette.outline,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('EditableText in a frame of the app\'s own'),
        smallGap,
        framed,
        Readout(
          key: const Key('INP-05-framed-length'),
          'Length: ${_framed.text.length}',
        ),
        if (widget.set == CatalogSet.material) ...<Widget>[
          gap,
          const Caption('InputDecorator around a value'),
          smallGap,
          const m.InputDecorator(
            key: Key('INP-05-decorator'),
            decoration: m.InputDecoration(
              labelText: 'Size',
              border: m.OutlineInputBorder(),
            ),
            child: Text('Medium'),
          ),
          gap,
          const Caption('InputDecoration.collapsed'),
          smallGap,
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: m.TextField(
                key: const Key('INP-05-collapsed'),
                controller: _collapsed,
                decoration: const m.InputDecoration.collapsed(
                  hintText: 'No border, no label, no padding',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
