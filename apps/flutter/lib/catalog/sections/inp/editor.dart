import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'common.dart';

// INP-51 to INP-53: a text editor on a screen of its own, a bar above the keyboard, and the
// system's text services.

/// INP-51: the row's button to the editor's screen.
class Inp51 extends StatelessWidget {
  const Inp51({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'INP-51-editor', label: 'Open the text editor');
  }
}

/// INP-51's screen: a long text in a field that fills the screen, with undo and redo.
class Inp51Screen extends StatefulWidget {
  const Inp51Screen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp51Screen> createState() => _Inp51ScreenState();
}

class _Inp51ScreenState extends State<Inp51Screen> with OwnedNotifiers {
  static final String _text = List<String>.generate(
    30,
    (i) =>
        'Paragraph ${i + 1}. A long note about linen, wool and canvas, '
        'written to fill the screen so the field scrolls.',
  ).join('\n\n');

  late final TextEditingController _editor = textController(_text);
  late final UndoHistoryController _undo = own(UndoHistoryController());

  @override
  Widget build(BuildContext context) {
    final field = switch (widget.set) {
      CatalogSet.material => m.TextField(
        key: const Key('INP-51-editor-field'),
        controller: _editor,
        undoController: _undo,
        expands: true,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        textAlignVertical: TextAlignVertical.top,
        decoration: const m.InputDecoration(border: m.OutlineInputBorder()),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: const Key('INP-51-editor-field'),
        controller: _editor,
        undoController: _undo,
        expands: true,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        textAlignVertical: TextAlignVertical.top,
      ),
    };
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ValueListenableBuilder<UndoHistoryValue>(
            valueListenable: _undo,
            builder: (context, value, _) => Row(
              children: <Widget>[
                SetButton(
                  key: const Key('INP-51-undo'),
                  label: 'Undo',
                  onPressed: value.canUndo ? _undo.undo : null,
                ),
                const SizedBox(width: 8),
                SetButton(
                  key: const Key('INP-51-redo'),
                  label: 'Redo',
                  onPressed: value.canRedo ? _undo.redo : null,
                ),
              ],
            ),
          ),
          smallGap,
          Expanded(child: field),
        ],
      ),
    );
  }
}

/// Whether this platform shows a keyboard on the screen. Desktops do not.
bool get _hasScreenKeyboard =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// INP-52: a bar of the app's own that rides above the keyboard while a field has focus.
/// Flutter has no input accessory view, so the bar is put in the overlay at the height of the
/// keyboard.
class Inp52 extends StatefulWidget {
  const Inp52({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp52> createState() => _Inp52State();
}

class _Inp52State extends State<Inp52> with OwnedNotifiers {
  late final List<TextEditingController> _fields = <TextEditingController>[
    textController(),
    textController(),
    textController(),
  ];
  late final List<FocusNode> _focus = <FocusNode>[
    for (var i = 0; i < 3; i++) focusNode('INP-52-field-$i'),
  ];
  final OverlayPortalController _bar = OverlayPortalController();
  String _last = 'none yet';

  @override
  void initState() {
    super.initState();
    for (final node in _focus) {
      node.addListener(_focusChanged);
    }
  }

  void _focusChanged() {
    final anyFocused = _focus.any((node) => node.hasFocus);
    if (anyFocused && !_bar.isShowing) {
      _bar.show();
    } else if (!anyFocused && _bar.isShowing) {
      _bar.hide();
    }
    setState(() {});
  }

  int get _current => _focus.indexWhere((node) => node.hasFocus);

  void _move(int by) {
    final next = _current + by;
    setState(() => _last = by < 0 ? 'Previous' : 'Next');
    if (next >= 0 && next < _focus.length) {
      _focus[next].requestFocus();
    }
  }

  void _done() {
    setState(() => _last = 'Done');
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Widget _barButton(String part, String label, VoidCallback? onTap) {
    return GestureDetector(
      key: Key('INP-52-$part'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Builder(
          builder: (context) {
            final palette = Palette.of(context);
            return Text(
              label,
              style: AppType.labelLarge.copyWith(
                color: onTap == null ? palette.outline : palette.primary,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    final palette = Palette.of(context);
    final current = _current;
    return Positioned(
      left: 0,
      right: 0,
      bottom: MediaQuery.viewInsetsOf(context).bottom,
      child: DecoratedBox(
        key: const Key('INP-52-bar'),
        decoration: BoxDecoration(
          color: palette.surfaceContainerHigh,
          border: Border(top: BorderSide(color: palette.outlineVariant)),
        ),
        child: Row(
          children: <Widget>[
            _barButton(
              'previous',
              '‹ Previous',
              current > 0 ? () => _move(-1) : null,
            ),
            _barButton(
              'next',
              'Next ›',
              current >= 0 && current < _focus.length - 1
                  ? () => _move(1)
                  : null,
            ),
            const Spacer(),
            _barButton('done', 'Done', _done),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _bar,
      overlayChildBuilder: _toolbar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!_hasScreenKeyboard) ...<Widget>[
            PlatformNote(
              'There is no keyboard on the screen on $platformLabel, so the bar sits at the '
              'bottom of the window. See it on Android or iOS.',
            ),
            gap,
          ],
          for (final (i, label) in <String>[
            'First name',
            'Last name',
            'City',
          ].indexed) ...<Widget>[
            if (i > 0) smallGap,
            SetField(
              key: Key('INP-52-field-$i'),
              set: widget.set,
              controller: _fields[i],
              focusNode: _focus[i],
              label: label,
            ),
          ],
          Readout(key: const Key('INP-52-readout'), 'Last bar button: $_last'),
        ],
      ),
    );
  }
}

/// INP-53: the system's text services: spell check, autocorrect and suggestions, smart
/// punctuation, handwriting, and context menus.
class Inp53 extends StatefulWidget {
  const Inp53({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Inp53> createState() => _Inp53State();
}

class _Inp53State extends State<Inp53> with OwnedNotifiers {
  late final TextEditingController _spell = textController(
    'Thiss sentense has mistaks',
  );
  late final TextEditingController _plain = textController(
    'Autocorrect and suggestions off',
  );
  late final TextEditingController _smart = textController(
    'Type -- and "quotes"',
  );
  late final TextEditingController _handwriting = textController();
  late final TextEditingController _menu = textController(
    'Long-press or right-click me',
  );
  late final TextEditingController _system = textController(
    'Long-press me on iOS',
  );
  int _ownItemTaps = 0;

  /// The menu of a field with an item of the app's own added to the default ones.
  Widget _ownMenu(BuildContext context, EditableTextState state) {
    final items = <ContextMenuButtonItem>[
      ...state.contextMenuButtonItems,
      ContextMenuButtonItem(
        label: 'Add to notes',
        onPressed: () {
          ContextMenuController.removeAny();
          setState(() => _ownItemTaps++);
        },
      ),
    ];
    return switch (widget.set) {
      CatalogSet.material => m.AdaptiveTextSelectionToolbar.buttonItems(
        anchors: state.contextMenuAnchors,
        buttonItems: items,
      ),
      CatalogSet.cupertino =>
        c.CupertinoAdaptiveTextSelectionToolbar.buttonItems(
          anchors: state.contextMenuAnchors,
          buttonItems: items,
        ),
    };
  }

  /// The system's own context menu on iOS, which Flutter does not draw; elsewhere the default.
  Widget _systemMenu(BuildContext context, EditableTextState state) {
    if (SystemContextMenu.isSupportedByField(state)) {
      return SystemContextMenu.editableText(editableTextState: state);
    }
    return switch (widget.set) {
      CatalogSet.material => m.AdaptiveTextSelectionToolbar.editableText(
        editableTextState: state,
      ),
      CatalogSet.cupertino =>
        c.CupertinoAdaptiveTextSelectionToolbar.editableText(
          editableTextState: state,
        ),
    };
  }

  Widget _field(
    String part,
    String label,
    TextEditingController controller, {
    SpellCheckConfiguration? spellCheck,
    bool autocorrect = true,
    bool enableSuggestions = true,
    SmartDashesType? smartDashes,
    SmartQuotesType? smartQuotes,
    bool handwriting = true,
    EditableTextContextMenuBuilder? menu,
  }) {
    final key = Key('INP-53-$part');
    return switch (widget.set) {
      CatalogSet.material => m.TextField(
        key: key,
        controller: controller,
        spellCheckConfiguration: spellCheck,
        autocorrect: autocorrect,
        enableSuggestions: enableSuggestions,
        smartDashesType: smartDashes,
        smartQuotesType: smartQuotes,
        stylusHandwritingEnabled: handwriting,
        contextMenuBuilder: menu ?? _defaultMaterialMenu,
        decoration: m.InputDecoration(
          labelText: label,
          border: const m.OutlineInputBorder(),
        ),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: key,
        controller: controller,
        spellCheckConfiguration: spellCheck,
        autocorrect: autocorrect,
        enableSuggestions: enableSuggestions,
        smartDashesType: smartDashes,
        smartQuotesType: smartQuotes,
        stylusHandwritingEnabled: handwriting,
        contextMenuBuilder: menu ?? _defaultCupertinoMenu,
        placeholder: label,
      ),
    };
  }

  static Widget _defaultMaterialMenu(
    BuildContext context,
    EditableTextState state,
  ) {
    return m.AdaptiveTextSelectionToolbar.editableText(
      editableTextState: state,
    );
  }

  static Widget _defaultCupertinoMenu(
    BuildContext context,
    EditableTextState state,
  ) {
    return c.CupertinoAdaptiveTextSelectionToolbar.editableText(
      editableTextState: state,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Turning spell check on where the platform has no spell check service is an error, so
    // the field is only built where there is one: Android and iOS.
    final hasSpellCheck = WidgetsBinding
        .instance
        .platformDispatcher
        .nativeSpellCheckServiceDefined;
    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Spell check, with its suggestion toolbar'),
        smallGap,
        if (hasSpellCheck)
          _field(
            'spell-check',
            'Spell check',
            _spell,
            spellCheck: const SpellCheckConfiguration(),
          )
        else
          PlatformNote(
            'There is no spell check service on $platformLabel. See it on Android or iOS.',
          ),
        gap,
        const Caption('Autocorrect and suggestions off'),
        smallGap,
        _field(
          'no-autocorrect',
          'No autocorrect',
          _plain,
          autocorrect: false,
          enableSuggestions: false,
        ),
        gap,
        const Caption('Smart dashes and quotes (iOS)'),
        smallGap,
        _field(
          'smart-punctuation',
          'Smart punctuation',
          _smart,
          smartDashes: SmartDashesType.enabled,
          smartQuotes: SmartQuotesType.enabled,
        ),
        gap,
        const Caption('Handwriting with a stylus off'),
        smallGap,
        _field(
          'no-handwriting',
          'No handwriting',
          _handwriting,
          handwriting: false,
        ),
        gap,
        const Caption('A context menu with an item of the app\'s own'),
        smallGap,
        _field('own-menu', 'Own menu', _menu, menu: _ownMenu),
        Readout(
          key: const Key('INP-53-readout'),
          'Own item taps: $_ownItemTaps',
        ),
        gap,
        const Caption('The system\'s own context menu'),
        smallGap,
        _field('system-menu', 'System menu', _system, menu: _systemMenu),
        if (!isIOS) ...<Widget>[
          smallGap,
          PlatformNote(
            'The system\'s own menu is shown on iOS only. On $platformLabel this field '
            'shows the menu Flutter draws.',
          ),
        ],
      ],
    );
  }
}
