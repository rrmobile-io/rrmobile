import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The dialog rows: alerts, dialogs of the app's own, the action sheet, the presentation
// options and the about box. Each opens from a button and says in a readout how it closed.

/// OVL-01: alerts with one, two and three buttons, a destructive and a default action, a
/// field, and a text long enough to scroll.
class Ovl01 extends StatefulWidget {
  const Ovl01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl01> createState() => _Ovl01State();
}

enum _AlertKind { one, two, three, destructive, field, long, adaptive, simple }

const String _longText =
    'This text is long on purpose, so the alert has to scroll. The shop keeps your bag for '
    'thirty days. After that the items go back on the shelf, and a saved list keeps their '
    'names so you can find them again. Prices can change while an item waits in the bag. '
    'A sale price holds only for the time the sale runs. Items that sell out stay in the bag '
    'with a note, and you are told when they are back. Gift cards in the bag never expire. '
    'Delivery dates are shown at checkout and can move on holidays. Returns are free for '
    'thirty days from delivery, in the box the item came in, with its tags. This is the end '
    'of the long text.';

class _Ovl01State extends State<Ovl01> {
  String _result = 'Closed with: nothing yet';

  Future<void> _open(_AlertKind kind) async {
    final result = switch (widget.set) {
      CatalogSet.material => await _openMaterial(kind),
      CatalogSet.cupertino => await _openCupertino(kind),
    };
    if (mounted) {
      setState(() => _result = 'Closed with: ${result ?? closedOutside}');
    }
  }

  Future<String?> _openMaterial(_AlertKind kind) {
    if (kind == _AlertKind.field) {
      return m.showDialog<String>(
        context: context,
        builder: (_) => const _FieldAlert(set: CatalogSet.material),
      );
    }
    if (kind == _AlertKind.simple) {
      return m.showDialog<String>(
        context: context,
        builder: (dialogContext) => m.SimpleDialog(
          key: const Key('OVL-01-dialog'),
          title: const Text('Ship to'),
          children: <Widget>[
            for (final place in <String>['Home', 'Work', 'A pickup point'])
              m.SimpleDialogOption(
                key: Key(
                  'OVL-01-option-${place.split(' ').last.toLowerCase()}',
                ),
                onPressed: () => Navigator.of(dialogContext).pop(place),
                child: Text(place),
              ),
          ],
        ),
      );
    }
    return m.showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void close(String answer) => Navigator.of(dialogContext).pop(answer);
        final error = m.Theme.of(dialogContext).colorScheme.error;
        final List<Widget> actions = switch (kind) {
          _AlertKind.one => <Widget>[
            m.TextButton(
              key: const Key('OVL-01-ok'),
              onPressed: () => close('OK'),
              child: const Text('OK'),
            ),
          ],
          _AlertKind.two || _AlertKind.long || _AlertKind.adaptive => <Widget>[
            _materialAction(
              dialogContext,
              kind,
              'Cancel',
              'OVL-01-cancel',
              close,
            ),
            _materialAction(dialogContext, kind, 'OK', 'OVL-01-ok', close),
          ],
          _AlertKind.three => <Widget>[
            m.TextButton(
              key: const Key('OVL-01-later'),
              onPressed: () => close('Later'),
              child: const Text('Later'),
            ),
            m.TextButton(
              key: const Key('OVL-01-cancel'),
              onPressed: () => close('Cancel'),
              child: const Text('Cancel'),
            ),
            m.FilledButton(
              key: const Key('OVL-01-ok'),
              onPressed: () => close('Update'),
              child: const Text('Update'),
            ),
          ],
          _AlertKind.destructive => <Widget>[
            m.TextButton(
              key: const Key('OVL-01-cancel'),
              onPressed: () => close('Cancel'),
              child: const Text('Cancel'),
            ),
            m.TextButton(
              key: const Key('OVL-01-delete'),
              style: m.TextButton.styleFrom(foregroundColor: error),
              onPressed: () => close('Delete'),
              child: const Text('Delete'),
            ),
          ],
          _AlertKind.field || _AlertKind.simple => const <Widget>[],
        };
        final title = Text(switch (kind) {
          _AlertKind.one => 'Saved',
          _AlertKind.two => 'Leave the page?',
          _AlertKind.three => 'An update is ready',
          _AlertKind.destructive => 'Delete the list?',
          _AlertKind.long => 'How the bag works',
          _AlertKind.adaptive => 'Turn on alerts?',
          _AlertKind.field || _AlertKind.simple => '',
        });
        final content = Text(switch (kind) {
          _AlertKind.one => 'The address is saved.',
          _AlertKind.two => 'What you typed is not saved.',
          _AlertKind.three => 'It takes about a minute.',
          _AlertKind.destructive =>
            'The list and its 4 items are deleted. This cannot be undone.',
          _AlertKind.long => _longText,
          _AlertKind.adaptive => 'This alert is Material on Android and the others, and Cupertino on iOS and macOS.',
          _AlertKind.field || _AlertKind.simple => '',
        });
        if (kind == _AlertKind.adaptive) {
          return m.AlertDialog.adaptive(
            key: const Key('OVL-01-dialog'),
            title: title,
            content: content,
            actions: actions,
          );
        }
        return m.AlertDialog(
          key: const Key('OVL-01-dialog'),
          title: title,
          content: content,
          scrollable: kind == _AlertKind.long,
          actions: actions,
        );
      },
    );
  }

  /// A button of a Material alert. The adaptive alert takes a Cupertino action on iOS and
  /// macOS, as its documentation asks.
  Widget _materialAction(
    BuildContext context,
    _AlertKind kind,
    String label,
    String key,
    void Function(String) close,
  ) {
    final cupertinoLook =
        kind == _AlertKind.adaptive &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (cupertinoLook) {
      return c.CupertinoDialogAction(
        key: Key(key),
        isDefaultAction: label == 'OK',
        onPressed: () => close(label),
        child: Text(label),
      );
    }
    return m.TextButton(
      key: Key(key),
      onPressed: () => close(label),
      child: Text(label),
    );
  }

  Future<String?> _openCupertino(_AlertKind kind) {
    if (kind == _AlertKind.field) {
      return c.showCupertinoDialog<String>(
        context: context,
        builder: (_) => const _FieldAlert(set: CatalogSet.cupertino),
      );
    }
    return c.showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) {
        void close(String answer) => Navigator.of(dialogContext).pop(answer);
        c.CupertinoDialogAction action(
          String label,
          String key, {
          bool isDefault = false,
          bool destructive = false,
        }) {
          return c.CupertinoDialogAction(
            key: Key(key),
            isDefaultAction: isDefault,
            isDestructiveAction: destructive,
            onPressed: () => close(label),
            child: Text(label),
          );
        }

        return switch (kind) {
          _AlertKind.one => c.CupertinoAlertDialog(
            key: const Key('OVL-01-dialog'),
            title: const Text('Saved'),
            content: const Text('The address is saved.'),
            actions: <Widget>[action('OK', 'OVL-01-ok', isDefault: true)],
          ),
          _AlertKind.three => c.CupertinoAlertDialog(
            key: const Key('OVL-01-dialog'),
            title: const Text('An update is ready'),
            content: const Text('It takes about a minute.'),
            actions: <Widget>[
              action('Update', 'OVL-01-ok', isDefault: true),
              action('Later', 'OVL-01-later'),
              action('Cancel', 'OVL-01-cancel'),
            ],
          ),
          _AlertKind.destructive => c.CupertinoAlertDialog(
            key: const Key('OVL-01-dialog'),
            title: const Text('Delete the list?'),
            content: const Text(
              'The list and its 4 items are deleted. This cannot be undone.',
            ),
            actions: <Widget>[
              action('Cancel', 'OVL-01-cancel', isDefault: true),
              action('Delete', 'OVL-01-delete', destructive: true),
            ],
          ),
          _AlertKind.long => c.CupertinoAlertDialog(
            key: const Key('OVL-01-dialog'),
            title: const Text('How the bag works'),
            content: const Text(_longText),
            actions: <Widget>[
              action('Cancel', 'OVL-01-cancel'),
              action('OK', 'OVL-01-ok', isDefault: true),
            ],
          ),
          _ => c.CupertinoAlertDialog(
            key: const Key('OVL-01-dialog'),
            title: const Text('Leave the page?'),
            content: const Text('What you typed is not saved.'),
            actions: <Widget>[
              action('Cancel', 'OVL-01-cancel'),
              action('OK', 'OVL-01-ok', isDefault: true),
            ],
          ),
        };
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final kinds = <(_AlertKind, String, String?)>[
      (_AlertKind.one, 'One button', null),
      (_AlertKind.two, 'Two buttons', 'two'),
      (_AlertKind.three, 'Three buttons', 'three'),
      (_AlertKind.destructive, 'Destructive', 'destructive'),
      (_AlertKind.field, 'With a field', 'field'),
      (_AlertKind.long, 'Long text', 'long'),
      if (widget.set == CatalogSet.material) ...<(_AlertKind, String, String?)>[
        (_AlertKind.adaptive, 'Adaptive', 'adaptive'),
        (_AlertKind.simple, 'Simple dialog', 'simple'),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final (kind, label, name) in kinds)
              OpenButton(
                id: 'OVL-01',
                name: name,
                label: label,
                onPressed: () => _open(kind),
              ),
          ],
        ),
        Readout(_result, key: const Key('OVL-01-result')),
      ],
    );
  }
}

/// An alert with a field. It owns the field's controller, so the controller lives exactly as
/// long as the alert.
class _FieldAlert extends StatefulWidget {
  const _FieldAlert({required this.set});

  final CatalogSet set;

  @override
  State<_FieldAlert> createState() => _FieldAlertState();
}

class _FieldAlertState extends State<_FieldAlert> {
  final TextEditingController _controller = TextEditingController(
    text: 'Weekend list',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop('Save, "${_controller.text}"');

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => m.AlertDialog(
        key: const Key('OVL-01-dialog'),
        title: const Text('Rename the list'),
        content: m.TextField(
          key: const Key('OVL-01-field'),
          controller: _controller,
          autofocus: true,
          decoration: const m.InputDecoration(labelText: 'Name'),
        ),
        actions: <Widget>[
          m.TextButton(
            key: const Key('OVL-01-cancel'),
            onPressed: () => Navigator.of(context).pop('Cancel'),
            child: const Text('Cancel'),
          ),
          m.TextButton(
            key: const Key('OVL-01-ok'),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      CatalogSet.cupertino => c.CupertinoAlertDialog(
        key: const Key('OVL-01-dialog'),
        title: const Text('Rename the list'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: c.CupertinoTextField(
            key: const Key('OVL-01-field'),
            controller: _controller,
            autofocus: true,
            placeholder: 'Name',
          ),
        ),
        actions: <Widget>[
          c.CupertinoDialogAction(
            key: const Key('OVL-01-cancel'),
            onPressed: () => Navigator.of(context).pop('Cancel'),
            child: const Text('Cancel'),
          ),
          c.CupertinoDialogAction(
            key: const Key('OVL-01-ok'),
            isDefaultAction: true,
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
    };
  }
}

/// OVL-02: a dialog with content of the app's own, one that covers the screen, and one built
/// with showGeneralDialog and a transition of the app's own.
class Ovl02 extends StatefulWidget {
  const Ovl02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl02> createState() => _Ovl02State();
}

class _Ovl02State extends State<Ovl02> {
  String _result = 'Closed with: nothing yet';

  void _report(String? result) {
    if (mounted) {
      setState(() => _result = 'Closed with: ${result ?? closedOutside}');
    }
  }

  Future<void> _openCard() async {
    final result = await m.showDialog<String>(
      context: context,
      builder: (dialogContext) => m.Dialog(
        key: const Key('OVL-02-dialog'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _GiftCard(
            onDone: (answer) => Navigator.of(dialogContext).pop(answer),
            set: CatalogSet.material,
          ),
        ),
      ),
    );
    _report(result);
  }

  Future<void> _openFull() async {
    final String? result;
    switch (widget.set) {
      case CatalogSet.material:
        result = await m.showDialog<String>(
          context: context,
          builder: (dialogContext) => m.Dialog.fullscreen(
            key: const Key('OVL-02-full'),
            child: _FullScreenNote(set: CatalogSet.material),
          ),
        );
      case CatalogSet.cupertino:
        result = await Navigator.of(context).push<String>(
          c.CupertinoPageRoute<String>(
            fullscreenDialog: true,
            builder: (_) => KeyedSubtree(
              key: const Key('OVL-02-full'),
              child: _FullScreenNote(set: CatalogSet.cupertino),
            ),
          ),
        );
    }
    _report(result);
  }

  Future<void> _openGeneral() async {
    final palette = Palette.of(context);
    final result = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: palette.scrim.withValues(alpha: 0.4),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, _, _) {
        final inner = Palette.of(dialogContext);
        return Center(
          child: Container(
            key: const Key('OVL-02-general'),
            width: 300,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: inner.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.large),
            ),
            child: DefaultTextStyle(
              style: TextStyle(color: inner.onSurface, fontSize: 15),
              child: _GiftCard(
                onDone: (answer) => Navigator.of(dialogContext).pop(answer),
                set: widget.set,
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    _report(result);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            if (widget.set == CatalogSet.material)
              OpenButton(id: 'OVL-02', label: 'Dialog', onPressed: _openCard),
            OpenButton(
              id: 'OVL-02',
              name: widget.set == CatalogSet.material ? 'full' : null,
              label: 'Covers the screen',
              onPressed: _openFull,
            ),
            OpenButton(
              id: 'OVL-02',
              name: 'general',
              label: 'showGeneralDialog',
              onPressed: _openGeneral,
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-02-result')),
      ],
    );
  }
}

/// The content of the app's own that OVL-02 puts in a dialog: a gift note with two buttons.
class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.onDone, required this.set});

  final ValueChanged<String> onDone;
  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          height: 72,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                palette.accentContainer,
                palette.secondaryContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          alignment: Alignment.center,
          child: Text(
            'A gift for you',
            style: TextStyle(color: palette.onAccentContainer, fontSize: 18),
          ),
        ),
        const SizedBox(height: 16),
        const PanelText('Gift wrap', title: true),
        const SizedBox(height: 4),
        const PanelText(
          'Add a note and a ribbon. The price is not on the receipt.',
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _DialogButton(
              set: set,
              label: 'Not now',
              keyName: 'OVL-02-close',
              onPressed: () => onDone('Not now'),
            ),
            _DialogButton(
              set: set,
              label: 'Add',
              keyName: 'OVL-02-done',
              filled: true,
              onPressed: () => onDone('Add'),
            ),
          ],
        ),
      ],
    );
  }
}

/// A button inside a dialog of the app's own, of the set in force.
class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.set,
    required this.label,
    required this.keyName,
    required this.onPressed,
    this.filled = false,
  });

  final CatalogSet set;
  final String label;
  final String keyName;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final key = Key(keyName);
    return switch (set) {
      CatalogSet.material =>
        filled
            ? m.FilledButton(key: key, onPressed: onPressed, child: Text(label))
            : m.TextButton(key: key, onPressed: onPressed, child: Text(label)),
      CatalogSet.cupertino =>
        filled
            ? c.CupertinoButton.filled(
                key: key,
                onPressed: onPressed,
                child: Text(label),
              )
            : c.CupertinoButton(
                key: key,
                onPressed: onPressed,
                child: Text(label),
              ),
    };
  }
}

/// The screen OVL-02 opens over the whole screen: a bar with Cancel and Save, and a note.
class _FullScreenNote extends StatelessWidget {
  const _FullScreenNote({required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    void close(String answer) => Navigator.of(context).pop(answer);
    const body = Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PanelText('A note for the gift', title: true),
          SizedBox(height: 8),
          PanelText(
            'This screen covers the whole screen, as a dialog that needs room does.',
          ),
        ],
      ),
    );
    return switch (set) {
      CatalogSet.material => m.Scaffold(
        appBar: m.AppBar(
          leading: m.IconButton(
            key: const Key('OVL-02-full-close'),
            icon: const Icon(m.Icons.close),
            tooltip: 'Cancel',
            onPressed: () => close('Cancel'),
          ),
          title: const Text('New gift note'),
          actions: <Widget>[
            m.TextButton(
              key: const Key('OVL-02-full-save'),
              onPressed: () => close('Save'),
              child: const Text('Save'),
            ),
          ],
        ),
        body: body,
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        navigationBar: c.CupertinoNavigationBar(
          leading: c.CupertinoButton(
            key: const Key('OVL-02-full-close'),
            padding: EdgeInsets.zero,
            onPressed: () => close('Cancel'),
            child: const Text('Cancel'),
          ),
          middle: const Text('New gift note'),
          trailing: c.CupertinoButton(
            key: const Key('OVL-02-full-save'),
            padding: EdgeInsets.zero,
            onPressed: () => close('Save'),
            child: const Text('Save'),
          ),
        ),
        child: const SafeArea(child: body),
      ),
    };
  }
}

/// OVL-51: a choice of actions about one item: a title, a message, three actions with a
/// destructive one, and Cancel.
class Ovl51 extends StatefulWidget {
  const Ovl51({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl51> createState() => _Ovl51State();
}

class _Ovl51State extends State<Ovl51> {
  String _result = 'Closed with: nothing yet';

  static const List<String> _actions = <String>[
    'Move to a list',
    'Share',
    'Remove',
  ];

  Future<void> _open() async {
    final String? result;
    switch (widget.set) {
      case CatalogSet.material:
        result = await m.showModalBottomSheet<String>(
          context: context,
          builder: (sheetContext) {
            final scheme = m.Theme.of(sheetContext).colorScheme;
            return SafeArea(
              key: const Key('OVL-51-sheet'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const m.ListTile(
                    title: Text('Canvas tote'),
                    subtitle: Text('What do you want to do with this item?'),
                  ),
                  const m.Divider(height: 1),
                  for (final action in _actions)
                    m.ListTile(
                      key: Key(
                        'OVL-51-${action.split(' ').first.toLowerCase()}',
                      ),
                      textColor: action == 'Remove' ? scheme.error : null,
                      iconColor: action == 'Remove' ? scheme.error : null,
                      leading: Icon(switch (action) {
                        'Share' => m.Icons.share_outlined,
                        'Remove' => m.Icons.delete_outline,
                        _ => m.Icons.drive_file_move_outline,
                      }),
                      title: Text(action),
                      onTap: () => Navigator.of(sheetContext).pop(action),
                    ),
                  const m.Divider(height: 1),
                  m.ListTile(
                    key: const Key('OVL-51-cancel'),
                    title: const Text('Cancel'),
                    onTap: () => Navigator.of(sheetContext).pop('Cancel'),
                  ),
                ],
              ),
            );
          },
        );
      case CatalogSet.cupertino:
        result = await c.showCupertinoModalPopup<String>(
          context: context,
          builder: (sheetContext) => c.CupertinoActionSheet(
            key: const Key('OVL-51-sheet'),
            title: const Text('Canvas tote'),
            message: const Text('What do you want to do with this item?'),
            actions: <Widget>[
              for (final action in _actions)
                c.CupertinoActionSheetAction(
                  key: Key('OVL-51-${action.split(' ').first.toLowerCase()}'),
                  isDestructiveAction: action == 'Remove',
                  onPressed: () => Navigator.of(sheetContext).pop(action),
                  child: Text(action),
                ),
            ],
            cancelButton: c.CupertinoActionSheetAction(
              key: const Key('OVL-51-cancel'),
              isDefaultAction: true,
              onPressed: () => Navigator.of(sheetContext).pop('Cancel'),
              child: const Text('Cancel'),
            ),
          ),
        );
    }
    if (mounted) {
      setState(() => _result = 'Closed with: ${result ?? closedOutside}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        OpenButton(id: 'OVL-51', label: 'Choose an action', onPressed: _open),
        Readout(_result, key: const Key('OVL-51-result')),
      ],
    );
  }
}

/// OVL-53: the options that change how a dialog, a popup or a sheet is presented, one button
/// each.
class Ovl53 extends StatefulWidget {
  const Ovl53({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl53> createState() => _Ovl53State();
}

class _Ovl53State extends State<Ovl53> {
  String _result = 'Closed with: nothing yet';

  void _report(String option, String? result) {
    if (mounted) {
      setState(
        () => _result = '$option, closed with: ${result ?? closedOutside}',
      );
    }
  }

  /// The panel each option shows: what it is, and a Close button.
  Widget _panel(BuildContext context, String option) {
    final palette = Palette.of(context);
    return Container(
      key: const Key('OVL-53-panel'),
      padding: const EdgeInsets.all(20),
      color: palette.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            PanelText(option, title: true),
            const SizedBox(height: 6),
            const PanelText(
              'Close it with the button, or as the option allows.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _DialogButton(
                set: widget.set,
                label: 'Close',
                keyName: 'OVL-53-close',
                onPressed: () => Navigator.of(context).pop('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<(String, String?, Future<String?> Function())> _materialOptions() {
    final palette = Palette.of(context);
    Future<String?> dialog(
      String option, {
      bool dismissible = true,
      Color? barrier,
      bool safeArea = true,
      bool root = true,
    }) {
      return m.showDialog<String>(
        context: context,
        barrierDismissible: dismissible,
        barrierColor: barrier,
        useSafeArea: safeArea,
        useRootNavigator: root,
        builder: (dialogContext) =>
            m.Dialog(child: _panel(dialogContext, option)),
      );
    }

    Future<String?> sheet(
      String option, {
      bool drag = true,
      bool scrollControlled = false,
      bool safeArea = false,
      m.ShapeBorder? shape,
      BoxConstraints? constraints,
    }) {
      return m.showModalBottomSheet<String>(
        context: context,
        enableDrag: drag,
        showDragHandle: drag,
        isScrollControlled: scrollControlled,
        useSafeArea: safeArea,
        shape: shape,
        constraints: constraints,
        builder: (sheetContext) => scrollControlled
            ? SizedBox(
                height: MediaQuery.sizeOf(sheetContext).height * 0.9,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: _panel(sheetContext, option),
                ),
              )
            : _panel(sheetContext, option),
      );
    }

    return <(String, String?, Future<String?> Function())>[
      (
        'Barrier not dismissible',
        null,
        () => dialog('barrierDismissible: false', dismissible: false),
      ),
      (
        'Barrier color',
        'color',
        () => dialog(
          'barrierColor',
          barrier: palette.accent.withValues(alpha: 0.35),
        ),
      ),
      (
        'No safe area',
        'safe-area',
        () => dialog('useSafeArea: false', safeArea: false),
      ),
      (
        'Not the root navigator',
        'navigator',
        () => dialog('useRootNavigator: false', root: false),
      ),
      (
        'Sheet with no drag',
        'drag',
        () => sheet('enableDrag: false', drag: false),
      ),
      (
        'Scroll controlled',
        'scroll',
        () => sheet(
          'isScrollControlled: true',
          scrollControlled: true,
          safeArea: true,
        ),
      ),
      (
        'Shape and constraints',
        'shape',
        () => sheet(
          'A shape and constraints',
          shape: const m.BeveledRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          constraints: const BoxConstraints(maxWidth: 320),
        ),
      ),
    ];
  }

  List<(String, String?, Future<String?> Function())> _cupertinoOptions() {
    final palette = Palette.of(context);
    return <(String, String?, Future<String?> Function())>[
      (
        'Dialog, barrier dismissible',
        null,
        () => c.showCupertinoDialog<String>(
          context: context,
          barrierDismissible: true,
          builder: (dialogContext) => Center(
            child: SizedBox(
              width: 300,
              child: _panel(dialogContext, 'barrierDismissible: true'),
            ),
          ),
        ),
      ),
      (
        'Dialog, barrier color',
        'color',
        () => c.showCupertinoDialog<String>(
          context: context,
          barrierColor: palette.accent.withValues(alpha: 0.35),
          builder: (dialogContext) => Center(
            child: SizedBox(
              width: 300,
              child: _panel(dialogContext, 'barrierColor'),
            ),
          ),
        ),
      ),
      (
        'Dialog, not the root navigator',
        'navigator',
        () => c.showCupertinoDialog<String>(
          context: context,
          useRootNavigator: false,
          builder: (dialogContext) => Center(
            child: SizedBox(
              width: 300,
              child: _panel(dialogContext, 'useRootNavigator: false'),
            ),
          ),
        ),
      ),
      (
        'Popup, barrier not dismissible',
        'popup',
        () => c.showCupertinoModalPopup<String>(
          context: context,
          barrierDismissible: false,
          builder: (popupContext) =>
              _panel(popupContext, 'barrierDismissible: false'),
        ),
      ),
      (
        'Sheet with no drag',
        'drag',
        () => c.showCupertinoSheet<String>(
          context: context,
          enableDrag: false,
          scrollableBuilder: (sheetContext, controller) => ListView(
            controller: controller,
            children: <Widget>[_panel(sheetContext, 'enableDrag: false')],
          ),
        ),
      ),
      (
        'Sheet with a gap on top',
        'gap',
        () => c.showCupertinoSheet<String>(
          context: context,
          topGap: 0.3,
          showDragHandle: true,
          scrollableBuilder: (sheetContext, controller) => ListView(
            controller: controller,
            children: <Widget>[
              _panel(sheetContext, 'topGap: 0.3, showDragHandle: true'),
            ],
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final options = switch (widget.set) {
      CatalogSet.material => _materialOptions(),
      CatalogSet.cupertino => _cupertinoOptions(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final (label, name, open) in options)
              OpenButton(
                id: 'OVL-53',
                name: name,
                label: label,
                onPressed: () async => _report(label, await open()),
              ),
          ],
        ),
        Readout(_result, key: const Key('OVL-53-result')),
      ],
    );
  }
}

/// OVL-F02: the about box and the licenses screen, which Flutter builds itself.
class OvlF02 extends StatefulWidget {
  const OvlF02({super.key});

  @override
  State<OvlF02> createState() => _OvlF02State();
}

class _OvlF02State extends State<OvlF02> {
  String _result = 'Opened: nothing yet';

  static const String _name = 'RRMobileDemo';
  static const String _version = '1.0.0';
  static const String _legalese = 'A demo app with made-up shop data.';

  Future<void> _openDialog() async {
    await m.showDialog<void>(
      context: context,
      builder: (_) => const m.AboutDialog(
        key: Key('OVL-F02-about'),
        applicationName: _name,
        applicationVersion: _version,
        applicationLegalese: _legalese,
      ),
    );
    if (mounted) {
      setState(() => _result = 'Closed: the AboutDialog');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            OpenButton(
              id: 'OVL-F02',
              label: 'AboutDialog',
              onPressed: _openDialog,
            ),
            OpenButton(
              id: 'OVL-F02',
              name: 'show',
              label: 'showAboutDialog',
              onPressed: () {
                setState(() => _result = 'Opened: showAboutDialog');
                m.showAboutDialog(
                  context: context,
                  applicationName: _name,
                  applicationVersion: _version,
                  applicationLegalese: _legalese,
                );
              },
            ),
            OpenButton(
              id: 'OVL-F02',
              name: 'licenses',
              label: 'showLicensePage',
              onPressed: () {
                setState(() => _result = 'Opened: showLicensePage');
                m.showLicensePage(
                  context: context,
                  applicationName: _name,
                  applicationVersion: _version,
                );
              },
            ),
          ],
        ),
        Readout(_result, key: const Key('OVL-F02-result')),
      ],
    );
  }
}
