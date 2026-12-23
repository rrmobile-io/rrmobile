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

// INP-F01 to INP-F04: values the app sets, fields in rows that are disposed, form validation,
// and a widget that takes typing without being a text field.

/// INP-F01: a field the app fills, clears and appends to; a field with a first value; two
/// fields on one controller.
class InpF01 extends StatefulWidget {
  const InpF01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<InpF01> createState() => _InpF01State();
}

class _InpF01State extends State<InpF01> with OwnedNotifiers {
  late final TextEditingController _set = textController();
  late final TextEditingController _shared = textController('Typed in either');
  int _appends = 0;

  @override
  void initState() {
    super.initState();
    _set.addListener(() => setState(() {}));
    _shared.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final Widget initial = switch (widget.set) {
      CatalogSet.material => m.TextFormField(
        key: const Key('INP-F01-initial'),
        initialValue: 'A first value',
        decoration: const m.InputDecoration(
          labelText: 'initialValue',
          border: m.OutlineInputBorder(),
        ),
      ),
      CatalogSet.cupertino => c.CupertinoTextFormFieldRow(
        key: const Key('INP-F01-initial'),
        initialValue: 'A first value',
        prefix: const Text('initialValue'),
        padding: EdgeInsets.zero,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetField(
          key: const Key('INP-F01-field'),
          set: widget.set,
          controller: _set,
          label: 'Set by the app',
        ),
        smallGap,
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('INP-F01-fill'),
              label: 'Fill',
              onPressed: () => _set.text = 'Wool scarf, grey',
            ),
            SetButton(
              key: const Key('INP-F01-clear'),
              label: 'Clear',
              onPressed: _set.clear,
            ),
            SetButton(
              key: const Key('INP-F01-append'),
              label: 'Append',
              onPressed: () {
                _appends++;
                final text = '${_set.text} +$_appends';
                _set.value = TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
              },
            ),
          ],
        ),
        Readout(key: const Key('INP-F01-readout'), 'Value: "${_set.text}"'),
        gap,
        const Caption('TextFormField.initialValue'),
        smallGap,
        initial,
        gap,
        const Caption('Two fields on one controller'),
        smallGap,
        SetField(
          key: const Key('INP-F01-shared-a'),
          set: widget.set,
          controller: _shared,
          label: 'First',
        ),
        smallGap,
        SetField(
          key: const Key('INP-F01-shared-b'),
          set: widget.set,
          controller: _shared,
          label: 'Second',
        ),
        Readout(
          key: const Key('INP-F01-shared-readout'),
          'Shared: "${_shared.text}"',
        ),
      ],
    );
  }
}

/// INP-F02: 200 rows, each a field. Rows that leave the screen are disposed, and their text is
/// kept in the row's own list.
class InpF02 extends StatefulWidget {
  const InpF02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<InpF02> createState() => _InpF02State();
}

class _InpF02State extends State<InpF02> {
  final List<String> _texts = List<String>.generate(
    200,
    (i) => i % 5 == 0 ? 'Note ${i + 1}' : '',
  );

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: palette.outlineVariant),
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: SizedBox(
            height: 300,
            child: ListView.builder(
              key: const Key('INP-F02-list'),
              itemCount: _texts.length,
              itemBuilder: (context, index) => _DisposedRow(
                key: ValueKey<int>(index),
                set: widget.set,
                index: index,
                text: _texts[index],
                onChanged: (text) => setState(() => _texts[index] = text),
              ),
            ),
          ),
        ),
        Readout(
          key: const Key('INP-F02-readout'),
          'Rows with text: ${_texts.where((t) => t.isNotEmpty).length} of ${_texts.length}',
        ),
      ],
    );
  }
}

/// One row of INP-F02. Its controller lives only while the row is built.
class _DisposedRow extends StatefulWidget {
  const _DisposedRow({
    super.key,
    required this.set,
    required this.index,
    required this.text,
    required this.onChanged,
  });

  final CatalogSet set;
  final int index;
  final String text;
  final ValueChanged<String> onChanged;

  @override
  State<_DisposedRow> createState() => _DisposedRowState();
}

class _DisposedRowState extends State<_DisposedRow> with OwnedNotifiers {
  late final TextEditingController _controller = textController(widget.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 40,
            child: Text(
              '${widget.index + 1}',
              style: AppType.monospace.copyWith(
                color: Palette.of(context).onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SetField(
              key: Key('INP-F02-field-${widget.index}'),
              set: widget.set,
              controller: _controller,
              hint: 'Row ${widget.index + 1}',
              onChanged: widget.onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// INP-F03: a form with required fields, an email check, each `AutovalidateMode`, and a
/// `FormField` of the app's own around a switch.
class InpF03 extends StatefulWidget {
  const InpF03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<InpF03> createState() => _InpF03State();
}

class _InpF03State extends State<InpF03> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  AutovalidateMode _mode = AutovalidateMode.always;
  String _result = 'not checked yet';

  static String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'This field is required' : null;

  static String? _email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())
        ? null
        : 'Not an email address';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final consent = FormField<bool>(
      key: const Key('INP-F03-consent'),
      initialValue: false,
      validator: (value) => value == true ? null : 'Turn this on to go on',
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              switch (widget.set) {
                CatalogSet.material => m.Switch(
                  key: const Key('INP-F03-consent-switch'),
                  value: field.value ?? false,
                  onChanged: field.didChange,
                ),
                CatalogSet.cupertino => c.CupertinoSwitch(
                  key: const Key('INP-F03-consent-switch'),
                  value: field.value ?? false,
                  onChanged: field.didChange,
                ),
              },
              const SizedBox(width: 10),
              const Expanded(child: Text('Send me the newsletter')),
            ],
          ),
          if (field.hasError)
            Text(
              field.errorText!,
              style: AppType.bodySmall.copyWith(color: palette.error),
            ),
        ],
      ),
    );

    final List<Widget> fields = switch (widget.set) {
      CatalogSet.material => <Widget>[
        m.TextFormField(
          key: const Key('INP-F03-name'),
          validator: _required,
          decoration: const m.InputDecoration(
            labelText: 'Name (required)',
            border: m.OutlineInputBorder(),
          ),
        ),
        smallGap,
        m.TextFormField(
          key: const Key('INP-F03-email'),
          validator: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const m.InputDecoration(
            labelText: 'Email (required)',
            border: m.OutlineInputBorder(),
          ),
        ),
      ],
      CatalogSet.cupertino => <Widget>[
        c.CupertinoFormSection(
          header: const Text('Your details'),
          children: <Widget>[
            c.CupertinoTextFormFieldRow(
              key: const Key('INP-F03-name'),
              prefix: const Text('Name'),
              placeholder: 'Required',
              validator: _required,
            ),
            c.CupertinoTextFormFieldRow(
              key: const Key('INP-F03-email'),
              prefix: const Text('Email'),
              placeholder: 'Required',
              keyboardType: TextInputType.emailAddress,
              validator: _email,
            ),
          ],
        ),
      ],
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('AutovalidateMode'),
        smallGap,
        SetChoice<AutovalidateMode>(
          key: const Key('INP-F03-mode'),
          value: _mode,
          options: const <AutovalidateMode, String>{
            AutovalidateMode.disabled: 'Off',
            AutovalidateMode.always: 'Always',
            AutovalidateMode.onUserInteraction: 'Typing',
            AutovalidateMode.onUnfocus: 'Unfocus',
          },
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        gap,
        Form(
          key: _form,
          autovalidateMode: _mode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[...fields, smallGap, consent],
          ),
        ),
        smallGap,
        SetButton(
          key: const Key('INP-F03-submit'),
          label: 'Check the form',
          filled: true,
          onPressed: () {
            final valid = _form.currentState?.validate() ?? false;
            setState(() => _result = valid ? 'passed' : 'failed');
          },
        ),
        Readout(key: const Key('INP-F03-readout'), 'Last check: $_result'),
      ],
    );
  }
}

/// INP-F04: a box that is not a text field but opens the keyboard and shows what is typed,
/// through `TextInput.attach`; and a box that reads key presses from a hardware keyboard.
class InpF04 extends StatefulWidget {
  const InpF04({super.key});

  @override
  State<InpF04> createState() => _InpF04State();
}

class _InpF04State extends State<InpF04> with OwnedNotifiers {
  late final FocusNode _typingFocus = focusNode('INP-F04-typing');
  late final FocusNode _keysFocus = focusNode('INP-F04-keys');
  _TypingClient? _client;
  String _typed = '';
  String _lastKey = 'none yet';
  int _keyCount = 0;

  @override
  void initState() {
    super.initState();
    _typingFocus.addListener(_typingFocusChanged);
    _keysFocus.addListener(() => setState(() {}));
  }

  void _typingFocusChanged() {
    if (_typingFocus.hasFocus) {
      _client ??= _TypingClient(
        viewId: View.of(context).viewId,
        onChanged: (text) => setState(() => _typed = text),
        onClosed: () {
          _client = null;
          if (mounted) {
            _typingFocus.unfocus();
          }
        },
      );
      _client!.open(_typed);
    } else {
      _client?.close();
      _client = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _client?.close();
    _client = null;
    super.dispose();
  }

  Widget _box({
    required Key key,
    required bool focused,
    required VoidCallback onTap,
    required String text,
  }) {
    final palette = Palette.of(context);
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(
            color: focused ? palette.primary : palette.outlineVariant,
            width: focused ? 2 : 1,
          ),
        ),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              text,
              style: AppType.bodyLarge.copyWith(color: palette.onSurface),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption(
          'TextInput.attach with a TextInputClient of the app\'s own',
        ),
        smallGap,
        Focus(
          focusNode: _typingFocus,
          child: _box(
            key: const Key('INP-F04-typing'),
            focused: _typingFocus.hasFocus,
            onTap: _typingFocus.requestFocus,
            text: _typed.isEmpty
                ? (_typingFocus.hasFocus ? 'Type now' : 'Tap, then type')
                : _typed,
          ),
        ),
        Readout(
          key: const Key('INP-F04-typing-readout'),
          'Length: ${_typed.length}',
        ),
        gap,
        const Caption('KeyboardListener: key presses from a hardware keyboard'),
        smallGap,
        KeyboardListener(
          focusNode: _keysFocus,
          onKeyEvent: (event) {
            if (event is KeyDownEvent) {
              setState(() {
                _keyCount++;
                _lastKey = event.logicalKey.keyLabel.isEmpty
                    ? event.logicalKey.debugName ?? 'unknown'
                    : event.logicalKey.keyLabel;
              });
            }
          },
          child: _box(
            key: const Key('INP-F04-keys'),
            focused: _keysFocus.hasFocus,
            onTap: _keysFocus.requestFocus,
            text: _keysFocus.hasFocus
                ? 'Press keys now'
                : 'Tap, then press keys',
          ),
        ),
        Readout(
          key: const Key('INP-F04-keys-readout'),
          'Keys: $_keyCount · last: $_lastKey',
        ),
      ],
    );
  }
}

/// A text input client of the app's own: it holds the typed value and nothing else.
class _TypingClient with TextInputClient {
  _TypingClient({
    required this.viewId,
    required this.onChanged,
    required this.onClosed,
  });

  final int viewId;
  final ValueChanged<String> onChanged;
  final VoidCallback onClosed;
  TextInputConnection? _connection;
  TextEditingValue _value = TextEditingValue.empty;

  void open(String text) {
    _value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _connection = TextInput.attach(
      this,
      TextInputConfiguration(
        viewId: viewId,
        inputAction: TextInputAction.done,
        autocorrect: false,
        enableSuggestions: false,
      ),
    );
    _connection!
      ..show()
      ..setEditingState(_value);
  }

  void close() {
    _connection?.close();
    _connection = null;
  }

  @override
  TextEditingValue? get currentTextEditingValue => _value;

  @override
  AutofillScope? get currentAutofillScope => null;

  @override
  void updateEditingValue(TextEditingValue value) {
    _value = value;
    onChanged(value.text);
  }

  @override
  void performAction(TextInputAction action) {
    close();
    onClosed();
  }

  @override
  void performPrivateCommand(String action, Map<String, dynamic> data) {}

  @override
  void updateFloatingCursor(RawFloatingCursorPoint point) {}

  @override
  void showAutocorrectionPromptRect(int start, int end) {}

  @override
  void connectionClosed() {
    _connection = null;
    onClosed();
  }
}
