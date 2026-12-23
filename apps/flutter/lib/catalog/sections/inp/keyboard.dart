import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../sdk/markers.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// INP-06 to INP-11: keyboards, lines, a password that shows, autofill, masking keywords, and
// focus, cursor and selection.

/// The name of a keyboard type, such as `emailAddress`.
String _typeName(TextInputType type) {
  final json = type.toJson();
  final name = (json['name'] as String).replaceFirst('TextInputType.', '');
  if (json['signed'] == true || json['decimal'] == true) {
    return '$name (signed: ${json['signed']}, decimal: ${json['decimal']})';
  }
  return name;
}

/// The keyboard actions this platform accepts. Android and iOS each refuse some.
List<TextInputAction> get _actions {
  const common = <TextInputAction>[
    TextInputAction.unspecified,
    TextInputAction.done,
    TextInputAction.go,
    TextInputAction.search,
    TextInputAction.send,
    TextInputAction.next,
  ];
  if (kIsWeb) {
    return common;
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => <TextInputAction>[
      ...common,
      TextInputAction.previous,
      TextInputAction.none,
    ],
    TargetPlatform.iOS => <TextInputAction>[
      ...common,
      TextInputAction.continueAction,
      TextInputAction.join,
      TextInputAction.route,
      TextInputAction.emergencyCall,
    ],
    _ => common,
  };
}

/// INP-06: one field per keyboard type and one per keyboard action.
class Inp06 extends StatefulWidget {
  const Inp06({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp06> createState() => _Inp06State();
}

class _Inp06State extends State<Inp06> with OwnedNotifiers {
  static const List<TextInputType> _types = <TextInputType>[
    TextInputType.text,
    TextInputType.multiline,
    TextInputType.number,
    TextInputType.numberWithOptions(signed: true, decimal: true),
    TextInputType.phone,
    TextInputType.datetime,
    TextInputType.emailAddress,
    TextInputType.url,
    TextInputType.visiblePassword,
    TextInputType.name,
    TextInputType.streetAddress,
    TextInputType.webSearch,
    TextInputType.twitter,
    TextInputType.none,
  ];

  late final List<TextInputAction> _actionList = _actions;
  late final List<TextEditingController> _typeFields = <TextEditingController>[
    for (final _ in _types) textController(),
  ];
  late final List<TextEditingController> _actionFields =
      <TextEditingController>[for (final _ in _actionList) textController()];
  late final List<FocusNode> _actionFocus = <FocusNode>[
    for (final action in _actionList) focusNode(action.name),
  ];
  String _last = 'none yet';

  void _submitted(int index) {
    setState(() => _last = _actionList[index].name);
    // Submitting moves the focus to the next field, as a form does.
    if (index + 1 < _actionFocus.length) {
      _actionFocus[index + 1].requestFocus();
    } else {
      _actionFocus[index].unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('One field per keyboard type'),
        for (final (i, type) in _types.indexed) ...<Widget>[
          smallGap,
          SetField(
            key: Key('INP-06-type-${type.index}-$i'),
            set: widget.set,
            controller: _typeFields[i],
            label: _typeName(type),
            keyboardType: type,
          ),
        ],
        gap,
        const Caption('One field per submit key; submitting moves on'),
        for (final (i, action) in _actionList.indexed) ...<Widget>[
          smallGap,
          SetField(
            key: Key('INP-06-action-${action.name}'),
            set: widget.set,
            controller: _actionFields[i],
            focusNode: _actionFocus[i],
            label: action.name,
            textInputAction: action,
            onSubmitted: (_) => _submitted(i),
          ),
        ],
        Readout(key: const Key('INP-06-readout'), 'Last submitted: $_last'),
      ],
    );
  }
}

/// INP-07: fields of several lines.
class Inp07 extends StatefulWidget {
  const Inp07({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp07> createState() => _Inp07State();
}

class _Inp07State extends State<Inp07> with OwnedNotifiers {
  static final String _long = List<String>.generate(
    12,
    (i) => 'Line ${i + 1} of a long note that scrolls inside the field.',
  ).join('\n');

  late final TextEditingController _fixed = textController(
    'Three fixed lines.\nThe second.\nThe third.',
  );
  late final TextEditingController _growing = textController(
    'Grows from one line to five',
  );
  late final TextEditingController _filling = textController(
    'Fills a box of 120 points',
  );
  late final TextEditingController _scrolling = textController(_long);

  @override
  Widget build(BuildContext context) {
    Widget field(
      String part,
      String label,
      TextEditingController controller, {
      int? maxLines,
      int? minLines,
      bool expands = false,
    }) {
      return switch (widget.set) {
        CatalogSet.material => m.TextField(
          key: Key('INP-07-$part'),
          controller: controller,
          maxLines: maxLines,
          minLines: minLines,
          expands: expands,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          decoration: m.InputDecoration(
            labelText: label,
            alignLabelWithHint: true,
            border: const m.OutlineInputBorder(),
          ),
        ),
        CatalogSet.cupertino => c.CupertinoTextField(
          key: Key('INP-07-$part'),
          controller: controller,
          maxLines: maxLines,
          minLines: minLines,
          expands: expands,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          placeholder: label,
        ),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('maxLines: 3, minLines: 3'),
        smallGap,
        field('fixed', 'Three lines', _fixed, maxLines: 3, minLines: 3),
        gap,
        const Caption('minLines: 1, maxLines: 5'),
        smallGap,
        field('growing', 'Growing', _growing, maxLines: 5, minLines: 1),
        gap,
        const Caption('expands: true in a box'),
        smallGap,
        SizedBox(
          height: 120,
          child: field('expands', 'Fills the box', _filling, expands: true),
        ),
        gap,
        const Caption('Long text that scrolls inside'),
        smallGap,
        field('scrolling', 'Scrolls', _scrolling, maxLines: 4, minLines: 4),
      ],
    );
  }
}

/// INP-08: a password with a button that shows and hides it.
class Inp08 extends StatefulWidget {
  const Inp08({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp08> createState() => _Inp08State();
}

class _Inp08State extends State<Inp08> with OwnedNotifiers {
  late final TextEditingController _password = textController('demo-pass-4');
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    void toggle() => setState(() => _shown = !_shown);
    final Widget field = switch (widget.set) {
      CatalogSet.material => m.TextField(
        key: const Key('INP-08-field'),
        controller: _password,
        obscureText: !_shown,
        onChanged: (_) => setState(() {}),
        decoration: m.InputDecoration(
          labelText: 'Password',
          border: const m.OutlineInputBorder(),
          suffixIcon: m.IconButton(
            key: const Key('INP-08-toggle'),
            tooltip: _shown ? 'Hide the password' : 'Show the password',
            icon: m.Icon(_shown ? m.Icons.visibility_off : m.Icons.visibility),
            onPressed: toggle,
          ),
        ),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: const Key('INP-08-field'),
        controller: _password,
        obscureText: !_shown,
        placeholder: 'Password',
        onChanged: (_) => setState(() {}),
        suffix: c.CupertinoButton(
          key: const Key('INP-08-toggle'),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(36, 36),
          onPressed: toggle,
          child: c.Icon(
            _shown ? c.CupertinoIcons.eye_slash : c.CupertinoIcons.eye,
          ),
        ),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        field,
        // Only the length, never the password itself.
        Readout(
          key: const Key('INP-08-readout'),
          '${_shown ? 'Shown' : 'Hidden'} · length ${_password.text.length}',
        ),
      ],
    );
  }
}

/// INP-09: fields with autofill hints, in one group.
class Inp09 extends StatefulWidget {
  const Inp09({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp09> createState() => _Inp09State();
}

class _Inp09State extends State<Inp09> with OwnedNotifiers {
  static const List<(String, String, String, TextInputType)> _fields =
      <(String, String, String, TextInputType)>[
        ('email', 'Email', AutofillHints.email, TextInputType.emailAddress),
        ('username', 'User name', AutofillHints.username, TextInputType.text),
        (
          'password',
          'Password',
          AutofillHints.password,
          TextInputType.visiblePassword,
        ),
        (
          'new-password',
          'New password',
          AutofillHints.newPassword,
          TextInputType.visiblePassword,
        ),
        (
          'one-time-code',
          'One-time code',
          AutofillHints.oneTimeCode,
          TextInputType.number,
        ),
        ('name', 'Name', AutofillHints.name, TextInputType.name),
        (
          'address',
          'Address',
          AutofillHints.fullStreetAddress,
          TextInputType.streetAddress,
        ),
        (
          'telephone',
          'Telephone',
          AutofillHints.telephoneNumber,
          TextInputType.phone,
        ),
        (
          'card-number',
          'Card number',
          AutofillHints.creditCardNumber,
          TextInputType.number,
        ),
      ];

  late final List<TextEditingController> _controllers = <TextEditingController>[
    for (final _ in _fields) textController(),
  ];

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (i, field) in _fields.indexed) ...<Widget>[
            if (i > 0) smallGap,
            SetField(
              key: Key('INP-09-${field.$1}'),
              set: widget.set,
              controller: _controllers[i],
              label: field.$2,
              autofillHints: <String>[field.$3],
              keyboardType: field.$4,
              obscureText: field.$1.contains('password'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The fake values of INP-10, the same as the other apps'.
const List<(String, String)> _keywordValues = <(String, String)>[
  ('Password', 'demo-pass-4'),
  ('Card number', '4242 4242 4242 4242'),
  ('CVV', '123'),
  ('SSN', '000-12-3456'),
];

String _slug(String keyword) => keyword.toLowerCase().replaceAll(' ', '-');

/// INP-10: fields and texts whose labels or identifiers hold the mask keywords, and ones that
/// do not. Nothing here is a secure field.
class Inp10 extends StatefulWidget {
  const Inp10({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp10> createState() => _Inp10State();
}

class _Inp10State extends State<Inp10> with OwnedNotifiers {
  late final List<TextEditingController> _labelled = <TextEditingController>[
    for (final (_, value) in _keywordValues) textController(value),
  ];

  // The identifier given in each of the three ways, with a keyword and without one.
  late final TextEditingController _keyKeyword = textController('demo-pass-4');
  late final TextEditingController _semanticsKeyword = textController('123');
  late final TextEditingController _sdkKeyword = textController('000-12-3456');
  late final TextEditingController _keyPlain = textController('Fern');
  late final TextEditingController _semanticsPlain = textController('Harbor');
  late final TextEditingController _sdkPlain = textController('Teal');

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget field(String label, TextEditingController controller, {Key? key}) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SetField(
          key: key,
          set: widget.set,
          controller: controller,
          label: label,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Plain fields with a keyword in the label'),
        for (final (i, (keyword, _)) in _keywordValues.indexed)
          field(
            keyword,
            _labelled[i],
            key: Key('INP-10-field-${_slug(keyword)}'),
          ),
        gap,
        const Caption(
          'A keyword in the identifier: Key, Semantics, RRIdentifier',
        ),
        field(
          'Given by a Key',
          _keyKeyword,
          key: const Key('INP-10-password-key'),
        ),
        Semantics(
          identifier: 'INP-10-cvv-semantics',
          child: field('Given by a Semantics identifier', _semanticsKeyword),
        ),
        RRIdentifier(
          identifier: 'INP-10-ssn-identifier',
          child: field('Given by RRIdentifier', _sdkKeyword),
        ),
        gap,
        const Caption('No keyword in the identifier'),
        field(
          'Nickname, by a Key',
          _keyPlain,
          key: const Key('INP-10-nickname-key'),
        ),
        Semantics(
          identifier: 'INP-10-city-semantics',
          child: field('City, by a Semantics identifier', _semanticsPlain),
        ),
        RRIdentifier(
          identifier: 'INP-10-color-identifier',
          child: field('Color, by RRIdentifier', _sdkPlain),
        ),
        gap,
        const Caption('One text holding the keyword and the value'),
        for (final (keyword, value) in _keywordValues)
          Text('$keyword: $value', key: Key('INP-10-text-${_slug(keyword)}')),
        gap,
        const Caption('The keyword and the value in two texts'),
        for (final (keyword, value) in _keywordValues)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 120,
                  child: Text(
                    keyword,
                    style: TextStyle(color: palette.onSurfaceVariant),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    key: Key('INP-10-value-${_slug(keyword)}'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// INP-11: focus, the cursor and the selection, set by buttons.
class Inp11 extends StatefulWidget {
  const Inp11({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp11> createState() => _Inp11State();
}

class _Inp11State extends State<Inp11> with OwnedNotifiers {
  late final TextEditingController _field = textController(
    'Select part of this text',
  );
  late final FocusNode _focus = focusNode('INP-11-field');
  late final TextEditingController _cursor = textController(
    'A wide, round cursor',
  );
  late final TextEditingController _noCursor = textController(
    'No cursor shown',
  );

  @override
  void initState() {
    super.initState();
    _field.addListener(_changed);
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final selection = _field.selection;
    final String where;
    if (!selection.isValid) {
      where = 'no selection';
    } else if (selection.isCollapsed) {
      where = 'cursor at ${selection.baseOffset}';
    } else {
      where = 'selected ${selection.start} to ${selection.end}';
    }
    Widget field(
      String part,
      TextEditingController controller, {
      FocusNode? focusNode,
      Color? cursorColor,
      double cursorWidth = 2,
      Radius? cursorRadius,
      bool? showCursor,
    }) {
      return switch (widget.set) {
        CatalogSet.material => m.TextField(
          key: Key('INP-11-$part'),
          controller: controller,
          focusNode: focusNode,
          cursorColor: cursorColor,
          cursorWidth: cursorWidth,
          cursorRadius: cursorRadius,
          showCursor: showCursor,
          decoration: const m.InputDecoration(border: m.OutlineInputBorder()),
        ),
        CatalogSet.cupertino => c.CupertinoTextField(
          key: Key('INP-11-$part'),
          controller: controller,
          focusNode: focusNode,
          cursorColor: cursorColor,
          cursorWidth: cursorWidth,
          cursorRadius: cursorRadius ?? const Radius.circular(2),
          showCursor: showCursor,
        ),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        field('field', _field, focusNode: _focus),
        smallGap,
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('INP-11-focus'),
              label: 'Focus',
              onPressed: _focus.requestFocus,
            ),
            SetButton(
              key: const Key('INP-11-clear-focus'),
              label: 'Clear focus',
              onPressed: _focus.unfocus,
            ),
            SetButton(
              key: const Key('INP-11-select-range'),
              label: 'Select "part"',
              onPressed: () {
                _focus.requestFocus();
                _field.selection = const TextSelection(
                  baseOffset: 7,
                  extentOffset: 11,
                );
              },
            ),
            SetButton(
              key: const Key('INP-11-select-all'),
              label: 'Select all',
              onPressed: () {
                _focus.requestFocus();
                _field.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _field.text.length,
                );
              },
            ),
          ],
        ),
        Readout(
          key: const Key('INP-11-readout'),
          '${_focus.hasFocus ? 'Focused' : 'Not focused'} · $where',
        ),
        gap,
        const Caption('Cursor color, width 4 and radius 4'),
        smallGap,
        field(
          'cursor',
          _cursor,
          cursorColor: palette.accent,
          cursorWidth: 4,
          cursorRadius: const Radius.circular(4),
        ),
        gap,
        const Caption('showCursor: false'),
        smallGap,
        field('no-cursor', _noCursor, showCursor: false),
      ],
    );
  }
}
