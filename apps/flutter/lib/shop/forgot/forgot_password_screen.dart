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
import '../shop_routes.dart';
import 'code_boxes.dart';

/// The steps of the screen, in order.
enum _Step { email, code, newPassword, done }

/// The forgot-password screen: an email, then a six-box one-time code, then a new password,
/// then a success state.
///
/// A demo screen: no email is sent, and any six digits are accepted as the code. For a
/// recorder it has a one-time code typed into one hidden field and drawn as six boxes, a
/// countdown that changes every second while the code step shows, a new password that must
/// be masked, and steps that slide in and out with an [AnimatedSwitcher]; the success state
/// grows in. The parts are the same in both sets, but for the buttons, which are the set's.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const int _resendSeconds = 30;

  _Step _step = _Step.email;
  bool _forward = true;
  final TextEditingController _email = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _newPassword = TextEditingController();
  String? _emailError;
  bool _passwordVisible = false;
  int _secondsLeft = _resendSeconds;
  Timer? _countdown;

  @override
  void dispose() {
    _countdown?.cancel();
    _email.dispose();
    _code.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _go(_Step next) {
    FocusScope.of(context).unfocus();
    setState(() {
      _forward = next.index > _step.index;
      _step = next;
    });
    if (next == _Step.code) {
      _startCountdown();
    } else {
      _countdown?.cancel();
    }
  }

  /// One second at a time, from 30 down to 0, while the code step shows.
  void _startCountdown() {
    _countdown?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft -= 1);
      if (_secondsLeft <= 0) {
        timer.cancel();
      }
    });
  }

  void _sendCode() {
    if (!_email.text.contains('@')) {
      setState(() => _emailError = 'Enter a valid email address');
      return;
    }
    _go(_Step.code);
  }

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      key: const Key('SHP-03'),
      keyPrefix: 'SHP-03',
      // The login screens replace each other, so Back goes to the login, as in the other
      // apps, and not to the page under the shop.
      leading: ShopBarButton(
        key: const Key('SHP-03-back'),
        icon: ShopIcons.back.of(SettingsScope.setOf(context)),
        label: 'Back to log in',
        onPressed: () => openLogin(context),
      ),
      actions: const <Widget>[ShopSettingsButton()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_step != _Step.done) _ProgressBar(step: _step.index + 1),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.topStart,
                children: <Widget>[...previous, ?current],
              ),
              transitionBuilder: _transition,
              child: KeyedSubtree(
                key: ValueKey<_Step>(_step),
                child: _step == _Step.done ? _doneStep() : _stepPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A step slides in from the side it comes from, and the old one leaves the other way; the
  /// success state grows in.
  Widget _transition(Widget child, Animation<double> animation) {
    final incoming = child.key == ValueKey<_Step>(_step);
    if (child.key == const ValueKey<_Step>(_Step.done)) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
          child: child,
        ),
      );
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final side = rtl ? -1.0 : 1.0;
    final double from;
    if (incoming) {
      from = _forward ? side : -side;
    } else {
      from = _forward ? -side / 3 : side / 3;
    }
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(from, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _stepPage() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (_step) {
            _Step.email => _emailStep(),
            _Step.code => _codeStep(),
            _Step.newPassword => _newPasswordStep(),
            _Step.done => const <Widget>[],
          },
        ),
      ),
    );
  }

  Widget _header(String title, String text) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: AppType.displaySmall.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: AppType.bodyLarge.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  List<Widget> _emailStep() {
    return <Widget>[
      _header(
        'Forgot your\npassword?',
        "Enter the email you signed up with and we'll send you a six-digit code.",
      ),
      ShopTextField(
        keyPrefix: 'SHP-03-email',
        label: 'Email',
        controller: _email,
        error: _emailError,
        placeholder: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const <String>[AutofillHints.email],
        autocorrect: false,
        onChanged: (_) {
          if (_emailError != null) {
            setState(() => _emailError = null);
          }
        },
        onSubmitted: (_) => _sendCode(),
      ),
      const SizedBox(height: 16),
      ShopPrimaryButton(
        key: const Key('SHP-03-send'),
        label: 'Send code',
        onPressed: _sendCode,
      ),
    ];
  }

  List<Widget> _codeStep() {
    final seconds = _secondsLeft.toString().padLeft(2, '0');
    return <Widget>[
      _header(
        'Check your\ninbox.',
        'We sent a code to ${_email.text}. Demo screen: any six digits work.',
      ),
      CodeBoxes(controller: _code, onChanged: (_) => setState(() {})),
      const SizedBox(height: 16),
      Row(
        children: <Widget>[
          Flexible(
            child: ShopTextButton(
              key: const Key('SHP-03-resend'),
              label: _secondsLeft > 0 ? 'Resend in 0:$seconds' : 'Resend code',
              onPressed: _secondsLeft > 0 ? null : _startCountdown,
            ),
          ),
          const Spacer(),
          Flexible(
            child: ShopTextButton(
              key: const Key('SHP-03-change-email'),
              label: 'Change email',
              onPressed: () => _go(_Step.email),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ShopPrimaryButton(
        key: const Key('SHP-03-verify'),
        label: 'Verify',
        onPressed: _code.text.length == codeLength
            ? () => _go(_Step.newPassword)
            : null,
      ),
    ];
  }

  List<Widget> _newPasswordStep() {
    final palette = Palette.of(context);
    final tooShort = _newPassword.text.length < 8;
    return <Widget>[
      _header(
        'Set a new\npassword.',
        "Use at least 8 characters. You'll use it next time you log in.",
      ),
      Text(
        'NEW PASSWORD',
        style: AppType.labelMedium.copyWith(color: palette.onSurfaceVariant),
      ),
      _BigPasswordField(
        controller: _newPassword,
        visible: _passwordVisible,
        onChanged: (_) => setState(() {}),
        onToggle: () => setState(() => _passwordVisible = !_passwordVisible),
      ),
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 2,
        color: tooShort ? palette.outline : palette.accent,
      ),
      const SizedBox(height: 8),
      Text(
        '${_newPassword.text.length} characters',
        key: const Key('SHP-03-password-count'),
        style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
      ),
      const SizedBox(height: 24),
      ShopPrimaryButton(
        key: const Key('SHP-03-save'),
        label: 'Save password',
        onPressed: tooShort ? null : () => _go(_Step.done),
      ),
    ];
  }

  Widget _doneStep() {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    return SingleChildScrollView(
      key: const Key('SHP-03-done'),
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
      child: Column(
        children: <Widget>[
          Icon(
            switch (set) {
              CatalogSet.material => m.Icons.check_circle,
              CatalogSet.cupertino => c.CupertinoIcons.checkmark_circle_fill,
            },
            size: 88,
            color: palette.accent,
          ),
          const SizedBox(height: 24),
          Text(
            'Password changed.',
            textAlign: TextAlign.center,
            style: AppType.titleLarge.copyWith(
              fontSize: 28,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You can log in with your new password now.',
            textAlign: TextAlign.center,
            style: AppType.bodyLarge.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 220,
            child: ShopPrimaryButton(
              key: const Key('SHP-03-back-to-login'),
              label: 'Back to log in',
              onPressed: () => openLogin(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// The steps as a thin bar that fills a third at a time, made of base widgets.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.step});

  /// 1, 2 or 3.
  final int step;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      label: 'Step $step of 3',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ClipRRect(
          key: const Key('SHP-03-progress'),
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 4,
            child: ColoredBox(
              color: palette.outlineVariant,
              child: AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 300),
                alignment: AlignmentDirectional.centerStart,
                widthFactor: step / 3,
                child: ColoredBox(color: palette.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The new password: a large field of its own, made of a base [EditableText] with the eye
/// button of the set at its end. The password is always masked unless the eye is on.
class _BigPasswordField extends StatefulWidget {
  const _BigPasswordField({
    required this.controller,
    required this.visible,
    required this.onChanged,
    required this.onToggle,
  });

  final TextEditingController controller;
  final bool visible;
  final ValueChanged<String> onChanged;
  final VoidCallback onToggle;

  @override
  State<_BigPasswordField> createState() => _BigPasswordFieldState();
}

class _BigPasswordFieldState extends State<_BigPasswordField> {
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _focus.requestFocus,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                label: 'New password',
                textField: true,
                child: EditableText(
                  key: const Key('SHP-03-new-password'),
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: !widget.visible,
                  style: AppType.titleLarge.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w400,
                    color: palette.onSurface,
                  ),
                  cursorColor: palette.accent,
                  backgroundCursorColor: palette.outline,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: widget.onChanged,
                ),
              ),
            ),
          ),
        ),
        PasswordEyeButton(
          key: const Key('SHP-03-password-toggle'),
          visible: widget.visible,
          onPressed: widget.onToggle,
        ),
      ],
    );
  }
}
