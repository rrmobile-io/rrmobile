import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../settings/app_settings.dart';
import '../shell/controls.dart';

/// Pushes the screen of a row, by the screen's ID, such as `SCR-01-list`. Its screen name is
/// then `catalog/SCR/SCR-01-list`, and a link can open it directly.
void openDemo(BuildContext context, String id) {
  final set = SettingsScope.setOf(context);
  context.push('/${set.name}/demo/$id');
}

/// The button of a row that has a screen of its own. Its key is the screen's ID and `-open`.
class DemoButton extends StatelessWidget {
  DemoButton({required this.id, required this.label})
    : super(key: Key('$id-open'));

  /// The screen's ID, as the section lists it in its `demos`.
  final String id;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SetButton(label: label, onPressed: () => openDemo(context, id)),
    );
  }
}
