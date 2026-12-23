import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/birth_date.dart';
import '../shop_routes.dart';
import 'birth_date_picker.dart';
import 'sign_up_fields.dart';
import 'strength_meter.dart';

/// The sign-up screen: a form with validation, a password strength meter, the date of birth
/// and the terms.
///
/// A demo screen: nothing is sent anywhere. The fields sit in a [Form]; each is a form field
/// with a validator, and the errors show once Create account was tapped, then follow the
/// typing. Under Material the fields are the shop's own, in its frame; under Cupertino they
/// are the rows of a [c.CupertinoFormSection]. For a recorder it has two password fields that
/// must always be masked, a field that grows with its text, a date picker (a dialog under
/// Material, a wheel in a sheet under Cupertino) and a checkbox with three states.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const int _maxNotes = 160;

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();
  bool _passwordVisible = false;
  String? _birthDate;
  bool _terms = false;
  bool _news = false;
  bool _showErrors = false;
  bool _loading = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in <TextEditingController>[
      _name,
      _email,
      _password,
      _confirm,
      _notes,
    ]) {
      controller.dispose();
    }
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  // The rules of the other apps.
  String? _nameError(String? _) =>
      _name.text.trim().isEmpty ? 'Enter your name' : null;
  String? _emailError(String? _) =>
      _email.text.contains('@') ? null : 'Enter a valid email address';
  String? _passwordError(String? _) =>
      _password.text.length >= 8 ? null : 'Use at least 8 characters';
  String? _confirmError(String? _) =>
      _confirm.text == _password.text ? null : 'The passwords do not match';
  String? _birthDateError(String? _) =>
      _birthDate == null ? 'Choose your date of birth' : null;

  AutovalidateMode get _validateMode =>
      _showErrors ? AutovalidateMode.always : AutovalidateMode.disabled;

  void _changed(String _) => setState(() {});

  Future<void> _openDatePicker() async {
    FocusScope.of(context).unfocus();
    final picked = await pickBirthDate(context, _birthDate);
    if (picked != null && mounted) {
      setState(() => _birthDate = picked);
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    setState(() => _showErrors = true);
    final fieldsValid = _form.currentState?.validate() ?? false;
    if (!fieldsValid || !_terms) {
      return;
    }
    setState(() => _loading = true);
    // The same wait as the other apps, as if the account were made.
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      enterShop(context, signedIn: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final scroll = SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Create your\naccount.',
                style: AppType.displaySmall.copyWith(color: palette.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                'Save your sizes, track orders and get early access to new drops.',
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              ...switch (set) {
                CatalogSet.material => _materialFields(),
                CatalogSet.cupertino => _cupertinoFields(),
              },
              const SizedBox(height: 12),
              _agreements(),
              const SizedBox(height: 16),
              ShopPrimaryButton(
                key: const Key('SHP-02-submit'),
                label: 'Create account',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              Text(
                'Demo screen. Nothing is sent anywhere.',
                style: AppType.bodySmall.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return ShopPage(
      key: const Key('SHP-02'),
      keyPrefix: 'SHP-02',
      // The login screens replace each other, so Back goes to the login, as in the other
      // apps, and not to the page under the shop.
      leading: ShopBarButton(
        key: const Key('SHP-02-back'),
        icon: ShopIcons.back.of(set),
        label: 'Back to log in',
        onPressed: () => openLogin(context),
      ),
      actions: const <Widget>[ShopSettingsButton()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // While the account is made, as the Android app shows it under its bar.
          if (_loading && set == CatalogSet.material)
            m.LinearProgressIndicator(
              key: const Key('SHP-02-progress'),
              color: palette.primary,
              backgroundColor: palette.outlineVariant,
            ),
          Expanded(child: scroll),
        ],
      ),
    );
  }

  /// The fields under Material: the shop's own, each in a [FormField] with its validator.
  List<Widget> _materialFields() {
    final palette = Palette.of(context);
    Widget field({
      required String id,
      required String label,
      required TextEditingController controller,
      required FormFieldValidator<String> validator,
      FocusNode? focusNode,
      String? placeholder,
      bool obscureText = false,
      Widget? trailing,
      TextInputType? keyboardType,
      TextInputAction textInputAction = TextInputAction.next,
      Iterable<String>? autofillHints,
      TextCapitalization capitalization = TextCapitalization.none,
      ValueChanged<String>? onSubmitted,
    }) {
      return FormField<String>(
        key: Key('$id-form'),
        validator: validator,
        autovalidateMode: _validateMode,
        builder: (state) => ShopTextField(
          keyPrefix: id,
          label: label,
          controller: controller,
          focusNode: focusNode,
          error: state.errorText,
          placeholder: placeholder,
          obscureText: obscureText,
          trailing: trailing,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textCapitalization: capitalization,
          autocorrect:
              !obscureText && keyboardType != TextInputType.emailAddress,
          onChanged: _changed,
          onSubmitted: onSubmitted,
        ),
      );
    }

    return <Widget>[
      field(
        id: 'SHP-02-name',
        label: 'Full name',
        controller: _name,
        validator: _nameError,
        keyboardType: TextInputType.name,
        autofillHints: const <String>[AutofillHints.name],
        capitalization: TextCapitalization.words,
        onSubmitted: (_) => _emailFocus.requestFocus(),
      ),
      const SizedBox(height: 12),
      field(
        id: 'SHP-02-email',
        label: 'Email',
        controller: _email,
        focusNode: _emailFocus,
        validator: _emailError,
        placeholder: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        autofillHints: const <String>[AutofillHints.email],
        onSubmitted: (_) => _passwordFocus.requestFocus(),
      ),
      const SizedBox(height: 12),
      field(
        id: 'SHP-02-password',
        label: 'Password',
        controller: _password,
        focusNode: _passwordFocus,
        validator: _passwordError,
        obscureText: !_passwordVisible,
        keyboardType: TextInputType.visiblePassword,
        autofillHints: const <String>[AutofillHints.newPassword],
        onSubmitted: (_) => _confirmFocus.requestFocus(),
        trailing: PasswordEyeButton(
          key: const Key('SHP-02-password-toggle'),
          visible: _passwordVisible,
          onPressed: () => setState(() => _passwordVisible = !_passwordVisible),
        ),
      ),
      const SizedBox(height: 6),
      PasswordStrengthMeter(password: _password.text),
      const SizedBox(height: 12),
      field(
        id: 'SHP-02-confirm',
        label: 'Confirm password',
        controller: _confirm,
        focusNode: _confirmFocus,
        validator: _confirmError,
        obscureText: true,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.done,
        autofillHints: const <String>[AutofillHints.newPassword],
      ),
      const SizedBox(height: 12),
      FormField<String>(
        key: const Key('SHP-02-birth-date-form'),
        validator: _birthDateError,
        autovalidateMode: _validateMode,
        builder: (state) => ShopTappable(
          key: const Key('SHP-02-birth-date'),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          semanticLabel:
              'Date of birth, ${_birthDate == null ? 'not chosen' : longDate(_birthDate!)}',
          onTap: _openDatePicker,
          child: ShopFieldFrame(
            keyPrefix: 'SHP-02-birth-date',
            label: 'Date of birth',
            error: state.errorText,
            trailing: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(
                m.Icons.calendar_today_outlined,
                size: 22,
                color: palette.onSurfaceVariant,
              ),
            ),
            child: Text(
              _birthDate == null ? 'Choose a date' : longDate(_birthDate!),
              key: const Key('SHP-02-birth-date-value'),
              style: AppType.bodyLarge.copyWith(
                color: _birthDate == null
                    ? palette.onSurfaceVariant
                    : palette.onSurface,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      MaterialNotesField(
        keyPrefix: 'SHP-02-notes',
        label: 'Style notes (optional)',
        controller: _notes,
        maxLength: _maxNotes,
        placeholder: 'Colours you love, fits you avoid…',
        onChanged: _changed,
      ),
      const SizedBox(height: 4),
      _notesCounter(),
    ];
  }

  /// The fields under Cupertino: the rows of two [c.CupertinoFormSection]s, each a form field
  /// with its validator.
  List<Widget> _cupertinoFields() {
    final palette = Palette.of(context);
    final style = AppType.bodyLarge.copyWith(color: palette.onSurface);
    final placeholderStyle = AppType.bodyLarge.copyWith(
      color: palette.onSurfaceVariant,
    );
    final decoration = BoxDecoration(
      color: palette.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.small),
    );
    return <Widget>[
      c.CupertinoFormSection.insetGrouped(
        key: const Key('SHP-02-section'),
        margin: EdgeInsets.zero,
        backgroundColor: palette.background,
        decoration: decoration,
        children: <Widget>[
          c.CupertinoTextFormFieldRow(
            key: const Key('SHP-02-name'),
            prefix: cupertinoPrefix(context, 'Full name'),
            controller: _name,
            validator: _nameError,
            autovalidateMode: _validateMode,
            placeholder: 'Required',
            style: style,
            placeholderStyle: placeholderStyle,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.name],
            onChanged: _changed,
            onFieldSubmitted: (_) => _emailFocus.requestFocus(),
          ),
          c.CupertinoTextFormFieldRow(
            key: const Key('SHP-02-email'),
            prefix: cupertinoPrefix(context, 'Email'),
            controller: _email,
            focusNode: _emailFocus,
            validator: _emailError,
            autovalidateMode: _validateMode,
            placeholder: 'you@example.com',
            style: style,
            placeholderStyle: placeholderStyle,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.email],
            onChanged: _changed,
            onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          CupertinoFieldRow(
            keyPrefix: 'SHP-02-password',
            label: 'Password',
            controller: _password,
            focusNode: _passwordFocus,
            validator: _passwordError,
            autovalidateMode: _validateMode,
            obscureText: !_passwordVisible,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: _changed,
            onSubmitted: (_) => _confirmFocus.requestFocus(),
            helper: PasswordStrengthMeter(password: _password.text),
            trailing: PasswordEyeButton(
              key: const Key('SHP-02-password-toggle'),
              visible: _passwordVisible,
              onPressed: () =>
                  setState(() => _passwordVisible = !_passwordVisible),
            ),
          ),
          c.CupertinoTextFormFieldRow(
            key: const Key('SHP-02-confirm'),
            prefix: cupertinoPrefix(context, 'Confirm password'),
            controller: _confirm,
            focusNode: _confirmFocus,
            validator: _confirmError,
            autovalidateMode: _validateMode,
            placeholder: 'Required',
            style: style,
            placeholderStyle: placeholderStyle,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: _changed,
          ),
          CupertinoValueRow(
            keyPrefix: 'SHP-02-birth-date',
            label: 'Date of birth',
            value: _birthDate == null ? null : longDate(_birthDate!),
            placeholder: 'Choose a date',
            icon: c.CupertinoIcons.calendar,
            onTap: _openDatePicker,
            validator: _birthDateError,
            autovalidateMode: _validateMode,
          ),
        ],
      ),
      const SizedBox(height: 20),
      c.CupertinoFormSection.insetGrouped(
        key: const Key('SHP-02-notes-section'),
        margin: EdgeInsets.zero,
        backgroundColor: palette.background,
        decoration: decoration,
        header: Text(
          'Style notes (optional)',
          style: AppType.labelMedium.copyWith(color: palette.onSurfaceVariant),
        ),
        footer: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _notesCounter(),
        ),
        children: <Widget>[
          c.CupertinoTextFormFieldRow(
            key: const Key('SHP-02-notes'),
            controller: _notes,
            placeholder: 'Colours you love, fits you avoid…',
            style: style,
            placeholderStyle: placeholderStyle,
            minLines: 2,
            maxLines: 6,
            maxLength: _maxNotes,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: _changed,
          ),
        ],
      ),
    ];
  }

  Widget _notesCounter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        '${_notes.text.length} / $_maxNotes',
        key: const Key('SHP-02-notes-count'),
        textAlign: TextAlign.end,
        style: AppType.bodySmall.copyWith(
          color: Palette.of(context).onSurfaceVariant,
        ),
      ),
    );
  }

  /// Agree to all over the terms and the news, which shows a dash when only one is ticked,
  /// and a box that cannot be ticked yet.
  Widget _agreements() {
    final palette = Palette.of(context);
    final bool? all = _terms && _news ? true : (_terms || _news ? null : false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ShopCheckbox(
          keyPrefix: 'SHP-02-agree-all',
          value: all,
          onChanged: (_) {
            final on = !(_terms && _news);
            setState(() {
              _terms = on;
              _news = on;
            });
          },
          label: Text(
            'Agree to all',
            style: AppType.labelLarge.copyWith(color: palette.onSurface),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ShopCheckbox(
                keyPrefix: 'SHP-02-terms',
                value: _terms,
                onChanged: (on) => setState(() => _terms = on),
                label: const Text('I accept the terms and privacy notice'),
              ),
              if (_showErrors && !_terms)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 48,
                    bottom: 4,
                  ),
                  child: Text(
                    'Accept the terms to continue',
                    key: const Key('SHP-02-terms-error'),
                    style: AppType.bodySmall.copyWith(color: palette.error),
                  ),
                ),
              ShopCheckbox(
                keyPrefix: 'SHP-02-news',
                value: _news,
                onChanged: (on) => setState(() => _news = on),
                label: const Text('Email me about new drops'),
              ),
              ShopCheckbox(
                keyPrefix: 'SHP-02-club',
                value: false,
                onChanged: null,
                label: Text(
                  "Join the members' club (opens soon)",
                  style: AppType.bodyMedium.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
