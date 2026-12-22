import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';

// Small pieces the overlay rows share: the button that opens an overlay, and the panels the
// rows put inside a popup of their own.

/// The button of a row that opens an overlay. Its key is the row's ID and `-open`, or the
/// row's ID, `-open-` and a name for a row with several.
class OpenButton extends StatelessWidget {
  OpenButton({
    required String id,
    String? name,
    required this.label,
    required this.onPressed,
  }) : super(key: Key(name == null ? '$id-open' : '$id-open-$name'));

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SetButton(label: label, onPressed: onPressed);
  }
}

/// A line of text for the body of an overlay, in the app's own type.
class PanelText extends StatelessWidget {
  const PanelText(this.text, {super.key, this.title = false});

  final String text;
  final bool title;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Text(
      text,
      style: title
          ? AppType.titleMedium.copyWith(color: palette.onSurface)
          : AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
    );
  }
}

/// The top of a Cupertino popup that holds a picker: a title and a Done button.
class CupertinoPopupBar extends StatelessWidget {
  const CupertinoPopupBar({
    super.key,
    required this.title,
    required this.doneKey,
    required this.onDone,
  });

  final String title;
  final Key doneKey;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: Row(
        children: <Widget>[
          Expanded(child: PanelText(title, title: true)),
          c.CupertinoButton(
            key: doneKey,
            onPressed: onDone,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

/// Opens a Cupertino modal popup at the bottom of the screen that holds [child], with a bar
/// on top. The popup's box has the key [id] and `-popup`, its Done button [id] and `-done`.
/// Returns true when Done closed it.
Future<bool?> showCupertinoPanelPopup(
  BuildContext context, {
  required String id,
  required String title,
  required Widget child,
  double height = 280,
}) {
  return c.showCupertinoModalPopup<bool>(
    context: context,
    builder: (popupContext) {
      final palette = Palette.of(popupContext);
      return Container(
        key: Key('$id-popup'),
        height: height,
        color: palette.background,
        child: SafeArea(
          top: false,
          child: Column(
            children: <Widget>[
              CupertinoPopupBar(
                title: title,
                doneKey: Key('$id-done'),
                onDone: () => Navigator.of(popupContext).pop(true),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      );
    },
  );
}

/// Opens a Material modal bottom sheet that holds [child], with a bar on top. The sheet's
/// box has the key [id] and `-popup`, its Done button [id] and `-done`. Returns true when Done
/// closed it.
Future<bool?> showMaterialPanelSheet(
  BuildContext context, {
  required String id,
  required String title,
  required Widget child,
  double height = 300,
}) {
  return m.showModalBottomSheet<bool>(
    context: context,
    builder: (sheetContext) {
      return SizedBox(
        key: Key('$id-popup'),
        height: height,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 0),
              child: Row(
                children: <Widget>[
                  Expanded(child: PanelText(title, title: true)),
                  m.TextButton(
                    key: Key('$id-done'),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      );
    },
  );
}

/// What a row's readout says when an overlay closed with no answer: a tap outside it, the
/// back button or a swipe.
const String closedOutside = 'outside tap, back or swipe';
