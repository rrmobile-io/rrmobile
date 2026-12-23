import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';

/// How many digits the one-time code has.
const int codeLength = 6;

/// Six boxes drawn over one hidden text field, the same in both sets. The field takes the
/// typing, and the code the system offers from a message (the one-time-code autofill hint);
/// the boxes show it, one digit each, with a thicker border on the box that comes next.
///
/// The field is an [EditableText], a base widget, so the two sets record the same thing. It
/// has the key `SHP-03-code`; tapping any box gives it the focus. A code reads left to right
/// in every language.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({super.key, required this.controller, this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(CodeBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final code = widget.controller.text;
    final focused = _focus.hasFocus;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: 'Six-digit code',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _focus.requestFocus,
          child: Stack(
            children: <Widget>[
              // The field sits behind the boxes, laid out but not seen.
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: EditableText(
                    key: const Key('SHP-03-code'),
                    controller: widget.controller,
                    focusNode: _focus,
                    style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                    cursorColor: palette.accent,
                    backgroundCursorColor: palette.outline,
                    showCursor: false,
                    keyboardType: TextInputType.number,
                    autofillHints: const <String>[AutofillHints.oneTimeCode],
                    autocorrect: false,
                    enableSuggestions: false,
                    enableInteractiveSelection: false,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(codeLength),
                    ],
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  for (
                    var index = 0;
                    index < codeLength;
                    index += 1
                  ) ...<Widget>[
                    if (index > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Box(
                        key: Key('SHP-03-code-$index'),
                        digit: index < code.length ? code[index] : '',
                        active:
                            focused &&
                            index ==
                                (code.length < codeLength
                                    ? code.length
                                    : codeLength - 1),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One box of the code, with its digit fading in.
class _Box extends StatelessWidget {
  const _Box({super.key, required this.digit, required this.active});

  final String digit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return AspectRatio(
      aspectRatio: 0.85,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(
            color: active ? palette.accent : palette.outline,
            width: active ? 2 : 1,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 120),
          child: Text(
            digit,
            key: ValueKey<String>(digit),
            style: AppType.titleLarge.copyWith(
              fontSize: 28,
              color: palette.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
