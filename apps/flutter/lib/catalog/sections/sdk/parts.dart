import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../sdk/recording.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';

// Small parts the rows of the SDK section share: a text field of the set, a bordered box that
// holds what a marker covers, and a line with the state of the recording.

/// The state of the recording and the screen in front, in one line.
String statusText(Recording recording) {
  final screen = recording.screenName.isEmpty ? '—' : recording.screenName;
  return 'State: ${recording.phase.name} · Screen: $screen';
}

/// A line that follows the state of the recording.
class StatusLine extends StatelessWidget {
  const StatusLine({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Recording.instance,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          statusText(Recording.instance),
          style: AppType.bodySmall.copyWith(
            color: Palette.of(context).onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// A one-line text field of the set: a Material `TextField` or a `CupertinoTextField`.
class SetField extends StatelessWidget {
  const SetField({
    super.key,
    required this.set,
    required this.controller,
    required this.placeholder,
  });

  final CatalogSet set;
  final TextEditingController controller;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => m.TextField(
        controller: controller,
        decoration: m.InputDecoration(
          labelText: placeholder,
          border: const m.OutlineInputBorder(),
          isDense: true,
        ),
      ),
      CatalogSet.cupertino => c.CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
      ),
    };
  }
}

/// A bordered box around the content a marker covers, so the box shows where the marker is.
class MarkedBox extends StatelessWidget {
  const MarkedBox({super.key, required this.children, this.inner = false});

  final List<Widget> children;

  /// A box inside another one gets less padding.
  final bool inner;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: palette.outline),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Padding(
        padding: EdgeInsets.all(inner ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var index = 0; index < children.length; index++) ...<Widget>[
              if (index > 0) const SizedBox(height: 8),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

/// A line of body text in the app's colors.
class BodyLine extends StatelessWidget {
  const BodyLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppType.bodyMedium.copyWith(color: Palette.of(context).onSurface),
    );
  }
}
