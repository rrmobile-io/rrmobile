import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';

/// How strong a password is, from 0 to 4: one point each for eight characters, a digit, both
/// cases and a symbol, as the other apps count.
int passwordStrength(String password) {
  var score = 0;
  if (password.length >= 8) {
    score += 1;
  }
  if (RegExp(r'\d').hasMatch(password)) {
    score += 1;
  }
  if (RegExp('[A-Z]').hasMatch(password) &&
      RegExp('[a-z]').hasMatch(password)) {
    score += 1;
  }
  if (RegExp('[^A-Za-z0-9]').hasMatch(password)) {
    score += 1;
  }
  return score;
}

/// The word for a strength: Weak, Fair, Good or Strong, and nothing for no password.
String strengthLabel(String password) {
  if (password.isEmpty) {
    return '';
  }
  final score = passwordStrength(password);
  if (score <= 1) {
    return 'Weak';
  }
  return switch (score) {
    2 => 'Fair',
    3 => 'Good',
    _ => 'Strong',
  };
}

/// The strength meter under the sign-up's password: a bar that fills a quarter for each
/// point, and the word. Under Material it is a determinate [m.LinearProgressIndicator]; under
/// Cupertino a bar made of base widgets, as the iOS app draws one. The bar has the key
/// `SHP-02-strength`. It never moves on its own: it only grows or shrinks as the password
/// changes.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final score = passwordStrength(password);
    final label = strengthLabel(password);
    final fraction = password.isEmpty ? 0.0 : score / 4;
    final color = score <= 1
        ? palette.error
        : (score == 2 ? palette.accent : palette.primary);
    final Widget bar = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.LinearProgressIndicator(
        key: const Key('SHP-02-strength'),
        value: fraction,
        color: color,
        backgroundColor: palette.outlineVariant,
        borderRadius: BorderRadius.circular(2),
        minHeight: 4,
      ),
      CatalogSet.cupertino => ClipRRect(
        key: const Key('SHP-02-strength'),
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(
          height: 4,
          child: ColoredBox(
            color: palette.outlineVariant,
            child: AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: AlignmentDirectional.centerStart,
              widthFactor: fraction,
              child: ColoredBox(color: color),
            ),
          ),
        ),
      ),
    };
    return Semantics(
      label: 'Password strength',
      value: label.isEmpty ? 'None' : label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: <Widget>[
            Expanded(child: bar),
            const SizedBox(width: 12),
            SizedBox(
              width: 52,
              child: Text(
                label,
                key: const Key('SHP-02-strength-label'),
                style: AppType.labelMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
