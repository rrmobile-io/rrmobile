import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../catalog/catalog_set.dart';
import '../settings/app_settings.dart';
import '../theme/palette.dart';

/// A button in a page's bar.
class FrameAction {
  const FrameAction({required this.label, required this.onPressed, this.key});

  final String label;
  final VoidCallback onPressed;
  final Key? key;
}

/// The frame of one of the app's own screens: a bar with a title and a back button, over the
/// page. Under the Material root it is a Scaffold with an AppBar; under the Cupertino root it
/// is a CupertinoPageScaffold with a CupertinoNavigationBar.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions = const <FrameAction>[],
    this.bar = true,
  });

  final String title;
  final Widget child;
  final List<FrameAction> actions;

  /// Whether the screen has a bar. Home has none.
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final body = DefaultTextStyle.merge(
      style: TextStyle(color: palette.onSurface),
      child: child,
    );
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.Scaffold(
        appBar: !bar
            ? null
            : m.AppBar(
                title: Text(title),
                actions: <Widget>[
                  for (final action in actions)
                    m.TextButton(
                      key: action.key,
                      onPressed: action.onPressed,
                      child: Text(action.label),
                    ),
                ],
              ),
        body: SafeArea(top: !bar, child: body),
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        navigationBar: !bar
            ? null
            : c.CupertinoNavigationBar(
                middle: Text(title),
                trailing: actions.isEmpty
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (final action in actions)
                            c.CupertinoButton(
                              key: action.key,
                              padding: EdgeInsets.zero,
                              onPressed: action.onPressed,
                              child: Text(action.label),
                            ),
                        ],
                      ),
              ),
        child: SafeArea(child: body),
      ),
    };
  }
}
