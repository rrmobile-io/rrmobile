import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';

// The sign-up's own fields, where the shared ones do not fit: a field in the shop's frame that
// grows from two to six lines, and the Cupertino rows of the form, each a form field of its own
// so the form's validation reaches it.

/// The width of the label at the start of a Cupertino form row, so the fields line up.
const double _prefixWidth = 116;

/// The label at the start of a Cupertino form row.
Widget cupertinoPrefix(BuildContext context, String label) {
  return SizedBox(
    width: _prefixWidth,
    child: Text(
      label,
      style: AppType.bodyMedium.copyWith(color: Palette.of(context).onSurface),
    ),
  );
}

/// The style notes under Material: an [m.TextField] in the shop's frame that grows from two to
/// six lines, at most 160 characters. The field has the key [keyPrefix]. The shared
/// [ShopTextField] has one line only.
class MaterialNotesField extends StatefulWidget {
  const MaterialNotesField({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.placeholder,
    this.onChanged,
  });

  final String keyPrefix;
  final String label;
  final TextEditingController controller;
  final int maxLength;
  final String? placeholder;
  final ValueChanged<String>? onChanged;

  @override
  State<MaterialNotesField> createState() => _MaterialNotesFieldState();
}

class _MaterialNotesFieldState extends State<MaterialNotesField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ShopFieldFrame(
      label: widget.label,
      focused: _focus.hasFocus,
      keyPrefix: widget.keyPrefix,
      child: Semantics(
        label: widget.label,
        child: m.TextField(
          key: Key(widget.keyPrefix),
          controller: widget.controller,
          focusNode: _focus,
          minLines: 2,
          maxLines: 6,
          maxLength: widget.maxLength,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          style: AppType.bodyLarge.copyWith(color: palette.onSurface),
          cursorColor: palette.primary,
          onChanged: widget.onChanged,
          decoration: m.InputDecoration.collapsed(
            hintText: widget.placeholder,
            hintStyle: AppType.bodyLarge.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ).copyWith(counterText: ''),
        ),
      ),
    );
  }
}

/// A Cupertino form row with a text field and a button at its end, such as the password's
/// eye: a [FormField] around a [c.CupertinoFormRow], so it shows the error the form's
/// validation finds. The field has the key [keyPrefix]; [helper] shows under it, such as the
/// strength meter. [c.CupertinoTextFormFieldRow] has no place for a button at the end.
class CupertinoFieldRow extends StatelessWidget {
  const CupertinoFieldRow({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.controller,
    required this.validator,
    required this.autovalidateMode,
    this.focusNode,
    this.trailing,
    this.helper,
    this.obscureText = false,
    this.autofillHints,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String keyPrefix;
  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final AutovalidateMode autovalidateMode;
  final FocusNode? focusNode;
  final Widget? trailing;
  final Widget? helper;
  final bool obscureText;
  final Iterable<String>? autofillHints;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return FormField<String>(
      key: Key('$keyPrefix-row'),
      validator: validator,
      autovalidateMode: autovalidateMode,
      builder: (field) => c.CupertinoFormRow(
        prefix: cupertinoPrefix(context, label),
        helper: helper == null
            ? null
            : Padding(padding: const EdgeInsets.only(top: 6), child: helper),
        error: field.errorText == null ? null : Text(field.errorText!),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                label: label,
                child: c.CupertinoTextField(
                  key: Key(keyPrefix),
                  controller: controller,
                  focusNode: focusNode,
                  obscureText: obscureText,
                  autocorrect: false,
                  enableSuggestions: !obscureText,
                  autofillHints: autofillHints,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                  placeholder: 'Required',
                  placeholderStyle: AppType.bodyLarge.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                  decoration: null,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// A Cupertino form row that is not typed into: the date of birth, a value that opens the
/// calendar when tapped. A [FormField] around a [c.CupertinoFormRow], keyed [keyPrefix].
class CupertinoValueRow extends StatelessWidget {
  const CupertinoValueRow({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
    required this.validator,
    required this.autovalidateMode,
  });

  final String keyPrefix;
  final String label;
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;
  final FormFieldValidator<String> validator;
  final AutovalidateMode autovalidateMode;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return FormField<String>(
      validator: validator,
      autovalidateMode: autovalidateMode,
      builder: (field) => Semantics(
        button: true,
        label: '$label, ${value ?? 'not chosen'}',
        hint: 'Opens the calendar',
        excludeSemantics: true,
        child: GestureDetector(
          key: Key(keyPrefix),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: c.CupertinoFormRow(
            prefix: cupertinoPrefix(context, label),
            error: field.errorText == null ? null : Text(field.errorText!),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      value ?? placeholder,
                      key: Key('$keyPrefix-value'),
                      style: AppType.bodyLarge.copyWith(
                        color: value == null
                            ? palette.onSurfaceVariant
                            : palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, size: 20, color: palette.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
