import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../shop_routes.dart';

/// The login screen: email and password, remember me, sign up, forgot password and continue
/// as a guest.
///
/// A demo screen: any email with an @ and a password of six characters or more log in, after
/// the same short wait as the other apps. Nothing is sent anywhere. For a recorder it has a
/// password that must always be masked, with a button that shows and hides it, and typed
/// email. The fields are the shop's own ([ShopTextField]): a Material text field or a
/// Cupertino text field in the shop's frame.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  bool _passwordVisible = false;
  bool _rememberMe = true;
  String? _emailError;
  String? _passwordError;
  bool _loading = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final emailError = _email.text.contains('@')
        ? null
        : 'Enter a valid email address';
    final passwordError = _password.text.length >= 6
        ? null
        : 'Use at least 6 characters';
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
    });
    if (emailError != null || passwordError != null) {
      return;
    }
    setState(() => _loading = true);
    // The same wait as the other apps, as if the shop were asked.
    _timer = Timer(const Duration(milliseconds: 900), () {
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
    return ShopPage(
      key: const Key('SHP-01'),
      keyPrefix: 'SHP-01',
      leading: const LeaveShopButton(
        key: Key('SHP-01-back'),
        label: 'Back to the home screen',
      ),
      actions: const <Widget>[ShopSettingsButton()],
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: ShopWordmark(),
              ),
              const SizedBox(height: 32),
              Text(
                'Welcome\nback.',
                style: AppType.displaySmall.copyWith(
                  fontSize: 45,
                  height: 1.15,
                  color: palette.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Log in to see your orders, saved sizes and wishlist.',
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              ShopTextField(
                keyPrefix: 'SHP-01-email',
                label: 'Email',
                controller: _email,
                error: _emailError,
                placeholder: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                autocorrect: false,
                onChanged: (_) {
                  if (_emailError != null) {
                    setState(() => _emailError = null);
                  }
                },
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 12),
              ShopTextField(
                keyPrefix: 'SHP-01-password',
                label: 'Password',
                controller: _password,
                focusNode: _passwordFocus,
                error: _passwordError,
                obscureText: !_passwordVisible,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                autocorrect: false,
                onChanged: (_) {
                  if (_passwordError != null) {
                    setState(() => _passwordError = null);
                  }
                },
                onSubmitted: (_) => _submit(),
                trailing: PasswordEyeButton(
                  key: const Key('SHP-01-password-toggle'),
                  visible: _passwordVisible,
                  onPressed: () =>
                      setState(() => _passwordVisible = !_passwordVisible),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ShopCheckbox(
                      keyPrefix: 'SHP-01-remember',
                      value: _rememberMe,
                      onChanged: (on) => setState(() => _rememberMe = on),
                      label: const Text('Remember me'),
                    ),
                  ),
                  ShopTextButton(
                    key: const Key('SHP-01-forgot'),
                    label: 'Forgot password?',
                    onPressed: () => openForgotPassword(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ShopPrimaryButton(
                key: const Key('SHP-01-submit'),
                label: 'Log in',
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 20),
              const LabeledDivider(text: 'or'),
              const SizedBox(height: 20),
              ShopOutlinedButton(
                key: const Key('SHP-01-guest'),
                label: 'Continue as guest',
                onPressed: _loading
                    ? null
                    : () => enterShop(context, signedIn: false),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: <Widget>[
                  Text(
                    'New here?',
                    style: AppType.bodyMedium.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  ShopTextButton(
                    key: const Key('SHP-01-sign-up'),
                    label: 'Create an account',
                    onPressed: () => openSignUp(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Demo screen. Any email and a password of 6 or more characters '
                'work. Nothing is sent anywhere.',
                style: AppType.bodySmall.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
