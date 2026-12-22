import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import 'shop_icons.dart';

/// The frame every text field of the shop sits in: a small label, the field, an optional
/// button at the end, and a line for an error under it. The border thickens while the field
/// has the focus and turns red with an error. Made of base widgets, the same in both sets, as
/// the other apps draw their own outlined field. [child] is the field, or a text that stands
/// in for one (the sign-up's date of birth).
///
/// Its parts are keyed from [keyPrefix]: `'$keyPrefix-frame'` and `'$keyPrefix-error'`.
/// [ShopTextField] uses it; a screen uses it directly for a field that is not typed into.
class ShopFieldFrame extends StatelessWidget {
  const ShopFieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.error,
    this.focused = false,
    this.trailing,
    this.keyPrefix,
  });

  final String label;
  final Widget child;
  final String? error;
  final bool focused;

  /// A button at the end, such as [PasswordEyeButton].
  final Widget? trailing;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final hasError = error != null;
    final border = hasError
        ? palette.error
        : (focused ? palette.primary : palette.outline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnimatedContainer(
          key: keyPrefix == null ? null : Key('$keyPrefix-frame'),
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsetsDirectional.only(
            start: 16,
            end: 8,
            top: 8,
            bottom: 8,
          ),
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: border,
              width: focused || hasError ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      style: AppType.labelSmall.copyWith(
                        color: hasError
                            ? palette.error
                            : palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    child,
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, top: 4),
            child: Text(
              error!,
              key: keyPrefix == null ? null : Key('$keyPrefix-error'),
              style: AppType.bodySmall.copyWith(color: palette.error),
            ),
          ),
      ],
    );
  }
}

/// A text field in the shop's frame: an [m.TextField] under Material, a
/// [c.CupertinoTextField] under Cupertino, each with no decoration of its own, inside
/// [ShopFieldFrame]. The field itself has the key [keyPrefix], so a test can type into it
/// with `enterText(find.byKey(Key('SHP-01-email')), …)`; the frame and the error line are
/// keyed from it.
///
/// Used by the login, sign-up, forgot-password, bag (promo code), checkout (address and card)
/// and search screens.
class ShopTextField extends StatefulWidget {
  const ShopTextField({
    super.key,
    required this.label,
    required this.keyPrefix,
    this.controller,
    this.focusNode,
    this.error,
    this.trailing,
    this.placeholder,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLength,
    this.autocorrect = true,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final String keyPrefix;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? error;
  final Widget? trailing;
  final String? placeholder;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  /// Such as [AutofillHints.email], [AutofillHints.password] or
  /// [AutofillHints.creditCardNumber].
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final bool autocorrect;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<ShopTextField> createState() => _ShopTextFieldState();
}

class _ShopTextFieldState extends State<ShopTextField> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(ShopTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocus);
      _focusNode.addListener(_onFocus);
    }
  }

  void _onFocus() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final style = AppType.bodyLarge.copyWith(color: palette.onSurface);
    final placeholderStyle = AppType.bodyLarge.copyWith(
      color: palette.onSurfaceVariant,
    );
    final key = Key(widget.keyPrefix);
    final Widget field = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.TextField(
        key: key,
        controller: widget.controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        style: style,
        cursorColor: palette.primary,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        textCapitalization: widget.textCapitalization,
        inputFormatters: widget.inputFormatters,
        maxLength: widget.maxLength,
        autocorrect: widget.autocorrect,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: m.InputDecoration.collapsed(
          hintText: widget.placeholder,
          hintStyle: placeholderStyle,
        ).copyWith(counterText: ''),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        key: key,
        controller: widget.controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        style: style,
        cursorColor: palette.primary,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        textCapitalization: widget.textCapitalization,
        inputFormatters: widget.inputFormatters,
        maxLength: widget.maxLength,
        autocorrect: widget.autocorrect,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        placeholder: widget.placeholder,
        placeholderStyle: placeholderStyle,
        padding: EdgeInsets.zero,
        decoration: null,
      ),
    };
    return ShopFieldFrame(
      label: widget.label,
      error: widget.error,
      focused: _focused,
      trailing: widget.trailing,
      keyPrefix: widget.keyPrefix,
      child: Semantics(label: widget.label, child: field),
    );
  }
}

/// The eye button at the end of a password field, which shows or hides what was typed. Under
/// Material an [m.IconButton], under Cupertino a [c.CupertinoButton]. Used by the login and
/// sign-up screens, as [ShopTextField.trailing].
class PasswordEyeButton extends StatelessWidget {
  const PasswordEyeButton({
    super.key,
    required this.visible,
    required this.onPressed,
  });

  /// Whether the password shows now.
  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final label = visible ? 'Hide password' : 'Show password';
    final icon = Icon(
      (visible ? ShopIcons.eyeOff : ShopIcons.eye).of(set),
      color: palette.onSurfaceVariant,
      size: 22,
    );
    return switch (set) {
      CatalogSet.material => m.IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: icon,
      ),
      CatalogSet.cupertino => Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        child: c.CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          onPressed: onPressed,
          child: icon,
        ),
      ),
    };
  }
}
