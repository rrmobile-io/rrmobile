import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../catalog/catalog_set.dart';

/// What the app says when a demo's time is up (lib/sdk/demo_mode.dart): the recording has
/// stopped, and the replay is on the website. The visitor can go on using the app. It is the
/// set's own dialog, so no Material widget shows under the Cupertino root.
Future<void> showDemoEnded(BuildContext context, CatalogSet set) {
  const title = Text("Time's up");
  const message = Text('Your replay is on www.rrmobile.io.');
  return switch (set) {
    CatalogSet.material => m.showDialog<void>(
      context: context,
      builder: (context) => m.AlertDialog(
        key: const Key('demo-ended-dialog'),
        title: title,
        content: message,
        actions: <Widget>[
          m.TextButton(
            key: const Key('demo-ended-ok'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
    CatalogSet.cupertino => c.showCupertinoDialog<void>(
      context: context,
      builder: (context) => c.CupertinoAlertDialog(
        key: const Key('demo-ended-dialog'),
        title: title,
        content: message,
        actions: <Widget>[
          c.CupertinoDialogAction(
            key: const Key('demo-ended-ok'),
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  };
}
