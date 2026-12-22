// This row shows the copies of Material and Cupertino inside Flutter on purpose: from Flutter
// 3.47 they are deprecated in favor of the packages, but apps on older versions have only them.
// ignore_for_file: deprecated_member_use

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/cupertino.dart' as legacy_cupertino;
import 'package:flutter/material.dart' as legacy_material;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

/// One line of the comparison: what it is, the package's widget, and Flutter's own copy.
class _Pair extends StatelessWidget {
  const _Pair({
    required this.name,
    required this.package,
    required this.legacy,
  });

  final String name;
  final Widget package;
  final Widget legacy;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget column(String label, Widget child) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: AppType.labelSmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            child,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            name,
            style: AppType.labelLarge.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              column('The package', package),
              const SizedBox(width: 12),
              column('Inside Flutter', legacy),
            ],
          ),
        ],
      ),
    );
  }
}

/// THM-F05: a few widgets of Flutter's own copy of the set, each beside the package's. They
/// are other classes with the same names.
class ThmF05 extends StatefulWidget {
  const ThmF05({super.key, required this.set});

  final CatalogSet set;

  @override
  State<ThmF05> createState() => _ThmF05State();
}

class _ThmF05State extends State<ThmF05> {
  bool _on = true;
  bool _legacyOn = false;
  double _level = 0.3;
  double _legacyLevel = 0.7;
  int _presses = 0;
  int _legacyPresses = 0;
  String _dialog = 'none';
  final TextEditingController _text = TextEditingController(text: 'Package');
  final TextEditingController _legacyText = TextEditingController(
    text: 'Inside Flutter',
  );

  @override
  void dispose() {
    _text.dispose();
    _legacyText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (widget.set) {
      CatalogSet.material => _material(context),
      CatalogSet.cupertino => _cupertino(context),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          widget.set == CatalogSet.material
              ? 'The app\'s root puts a MaterialUiCompatibilityBridge over every '
                    'screen, so the copy inside Flutter finds a theme'
              : 'The app\'s root puts a CupertinoUiCompatibilityBridge over every '
                    'screen, so the copy inside Flutter finds a theme',
          key: const Key('THM-F05-bridge'),
        ),
        ...body,
        Readout(
          'Presses: package $_presses, inside Flutter $_legacyPresses; '
          'last dialog: $_dialog',
        ),
      ],
    );
  }

  List<Widget> _material(BuildContext context) {
    // The old widgets look for the old Material and Theme above them; the bridge gives the
    // theme, and this gives the surface their ink is drawn on.
    Widget old(Widget child) => legacy_material.Material(
      type: legacy_material.MaterialType.transparency,
      child: child,
    );
    return <Widget>[
      _Pair(
        name: 'Button',
        package: m.FilledButton(
          key: const Key('THM-F05-button'),
          onPressed: () => setState(() => _presses += 1),
          child: const Text('Press'),
        ),
        legacy: old(
          legacy_material.FilledButton(
            key: const Key('THM-F05-legacy-button'),
            onPressed: () => setState(() => _legacyPresses += 1),
            child: const Text('Press'),
          ),
        ),
      ),
      _Pair(
        name: 'Switch',
        package: m.Switch(
          key: const Key('THM-F05-switch'),
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
        legacy: old(
          legacy_material.Switch(
            key: const Key('THM-F05-legacy-switch'),
            value: _legacyOn,
            onChanged: (value) => setState(() => _legacyOn = value),
          ),
        ),
      ),
      _Pair(
        name: 'Slider',
        package: m.Slider(
          key: const Key('THM-F05-slider'),
          value: _level,
          onChanged: (value) => setState(() => _level = value),
        ),
        legacy: old(
          legacy_material.Slider(
            key: const Key('THM-F05-legacy-slider'),
            value: _legacyLevel,
            onChanged: (value) => setState(() => _legacyLevel = value),
          ),
        ),
      ),
      _Pair(
        name: 'Text field',
        package: m.TextField(
          key: const Key('THM-F05-text-field'),
          controller: _text,
          decoration: const m.InputDecoration(labelText: 'Name'),
        ),
        legacy: old(
          legacy_material.TextField(
            key: const Key('THM-F05-legacy-text-field'),
            controller: _legacyText,
            decoration: const legacy_material.InputDecoration(
              labelText: 'Name',
            ),
          ),
        ),
      ),
      _Pair(
        name: 'List row',
        package: m.ListTile(
          key: const Key('THM-F05-list-tile'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Title'),
          subtitle: const Text('Subtitle'),
          onTap: () => setState(() => _presses += 1),
        ),
        legacy: old(
          legacy_material.ListTile(
            key: const Key('THM-F05-legacy-list-tile'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Title'),
            subtitle: const Text('Subtitle'),
            onTap: () => setState(() => _legacyPresses += 1),
          ),
        ),
      ),
      _Pair(
        name: 'Dialog',
        package: m.OutlinedButton(
          key: const Key('THM-F05-dialog'),
          onPressed: () async {
            final answer = await m.showDialog<String>(
              context: context,
              builder: (context) => m.AlertDialog(
                title: const Text('From the package'),
                content: const Text('An AlertDialog of material_ui.'),
                actions: <Widget>[
                  m.TextButton(
                    onPressed: () => Navigator.of(context).pop('package'),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
            if (mounted) {
              setState(() => _dialog = answer ?? 'package, dismissed');
            }
          },
          child: const Text('Open'),
        ),
        legacy: old(
          legacy_material.OutlinedButton(
            key: const Key('THM-F05-legacy-dialog'),
            onPressed: () async {
              final answer = await legacy_material.showDialog<String>(
                context: context,
                builder: (context) => legacy_material.AlertDialog(
                  title: const Text('Inside Flutter'),
                  content: const Text('An AlertDialog of the old copy.'),
                  actions: <Widget>[
                    legacy_material.TextButton(
                      onPressed: () => Navigator.of(context).pop('old copy'),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
              if (mounted) {
                setState(() => _dialog = answer ?? 'old copy, dismissed');
              }
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ];
  }

  List<Widget> _cupertino(BuildContext context) {
    return <Widget>[
      _Pair(
        name: 'Button',
        package: c.CupertinoButton.filled(
          key: const Key('THM-F05-button'),
          onPressed: () => setState(() => _presses += 1),
          child: const Text('Press'),
        ),
        legacy: legacy_cupertino.CupertinoButton.filled(
          key: const Key('THM-F05-legacy-button'),
          onPressed: () => setState(() => _legacyPresses += 1),
          child: const Text('Press'),
        ),
      ),
      _Pair(
        name: 'Switch',
        package: c.CupertinoSwitch(
          key: const Key('THM-F05-switch'),
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
        legacy: legacy_cupertino.CupertinoSwitch(
          key: const Key('THM-F05-legacy-switch'),
          value: _legacyOn,
          onChanged: (value) => setState(() => _legacyOn = value),
        ),
      ),
      _Pair(
        name: 'Slider',
        package: c.CupertinoSlider(
          key: const Key('THM-F05-slider'),
          value: _level,
          onChanged: (value) => setState(() => _level = value),
        ),
        legacy: legacy_cupertino.CupertinoSlider(
          key: const Key('THM-F05-legacy-slider'),
          value: _legacyLevel,
          onChanged: (value) => setState(() => _legacyLevel = value),
        ),
      ),
      _Pair(
        name: 'Text field',
        package: c.CupertinoTextField(
          key: const Key('THM-F05-text-field'),
          controller: _text,
        ),
        legacy: legacy_cupertino.CupertinoTextField(
          key: const Key('THM-F05-legacy-text-field'),
          controller: _legacyText,
        ),
      ),
      _Pair(
        name: 'List row',
        package: c.CupertinoListTile(
          key: const Key('THM-F05-list-tile'),
          padding: EdgeInsets.zero,
          title: const Text('Title'),
          subtitle: const Text('Subtitle'),
          onTap: () => setState(() => _presses += 1),
        ),
        legacy: legacy_cupertino.CupertinoListTile(
          key: const Key('THM-F05-legacy-list-tile'),
          padding: EdgeInsets.zero,
          title: const Text('Title'),
          subtitle: const Text('Subtitle'),
          onTap: () => setState(() => _legacyPresses += 1),
        ),
      ),
      _Pair(
        name: 'Dialog',
        package: c.CupertinoButton(
          key: const Key('THM-F05-dialog'),
          padding: EdgeInsets.zero,
          onPressed: () async {
            final answer = await c.showCupertinoDialog<String>(
              context: context,
              builder: (context) => c.CupertinoAlertDialog(
                title: const Text('From the package'),
                content: const Text('A CupertinoAlertDialog of cupertino_ui.'),
                actions: <Widget>[
                  c.CupertinoDialogAction(
                    onPressed: () => Navigator.of(context).pop('package'),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
            if (mounted) {
              setState(() => _dialog = answer ?? 'package, dismissed');
            }
          },
          child: const Text('Open'),
        ),
        legacy: legacy_cupertino.CupertinoButton(
          key: const Key('THM-F05-legacy-dialog'),
          padding: EdgeInsets.zero,
          onPressed: () async {
            final answer = await legacy_cupertino.showCupertinoDialog<String>(
              context: context,
              builder: (context) => legacy_cupertino.CupertinoAlertDialog(
                title: const Text('Inside Flutter'),
                content: const Text('A CupertinoAlertDialog of the old copy.'),
                actions: <Widget>[
                  legacy_cupertino.CupertinoDialogAction(
                    onPressed: () => Navigator.of(context).pop('old copy'),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
            if (mounted) {
              setState(() => _dialog = answer ?? 'old copy, dismissed');
            }
          },
          child: const Text('Open'),
        ),
      ),
    ];
  }
}
