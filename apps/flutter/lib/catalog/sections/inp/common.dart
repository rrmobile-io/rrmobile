import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';

/// Gives a row's state controllers and focus nodes that are disposed with it.
mixin OwnedNotifiers<T extends StatefulWidget> on State<T> {
  final List<ChangeNotifier> _owned = <ChangeNotifier>[];

  /// A text controller that is disposed with the row.
  TextEditingController textController([String text = '']) {
    return own(TextEditingController(text: text));
  }

  /// A focus node that is disposed with the row.
  FocusNode focusNode([String? label]) {
    return own(FocusNode(debugLabel: label));
  }

  /// Keeps a notifier until the row is disposed.
  N own<N extends ChangeNotifier>(N notifier) {
    _owned.add(notifier);
    return notifier;
  }

  @override
  void dispose() {
    for (final notifier in _owned) {
      notifier.dispose();
    }
    super.dispose();
  }
}

/// A plain text field of the set: a Material `TextField` with an outlined decoration, or a
/// `CupertinoTextField` whose placeholder is the label. The rows that show a field's own
/// options build the field themselves; this one is for rows about something else.
class SetField extends StatelessWidget {
  const SetField({
    super.key,
    required this.set,
    required this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.helper,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.inputFormatters,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.suffix,
  });

  final CatalogSet set;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? helper;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => m.TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        obscureText: obscureText,
        enabled: enabled,
        decoration: m.InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          suffixIcon: suffix,
          border: const m.OutlineInputBorder(),
        ),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        inputFormatters: inputFormatters,
        maxLength: maxLength,
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        obscureText: obscureText,
        enabled: enabled,
        placeholder: hint ?? label,
        suffix: suffix,
      ),
    };
  }
}

/// A field's own small label above it, for the Cupertino fields, which have none.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 4, start: 2),
      child: Text(
        text,
        style: AppType.labelMedium.copyWith(
          color: Palette.of(context).onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Space between the samples of a row.
const Widget gap = SizedBox(height: 12);

/// A small space, between a sample and its readout or its buttons.
const Widget smallGap = SizedBox(height: 6);

/// An error line under a Cupertino field, which has no error text of its own.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 4, start: 2),
      child: Text(
        text,
        style: AppType.bodySmall.copyWith(color: Palette.of(context).error),
      ),
    );
  }
}
