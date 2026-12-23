import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import '../lay/parts.dart';
import 'enter_leave.dart';

// ANI-04 and ANI-05: implicit animations, which animate a value when the widget is rebuilt
// with a new one, and sizes that animate.

/// ANI-04: one button that changes every implicit animation at once, and four curves side by
/// side. AnimatedTheme is Material only.
class Ani04 extends StatefulWidget {
  const Ani04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ani04> createState() => _Ani04State();
}

class _Ani04State extends State<Ani04> {
  static const Duration _duration = Duration(milliseconds: 700);

  bool _on = false;
  int _ended = 0;

  void _end() {
    if (mounted) {
      setState(() => _ended++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final first = layBoxColor(context, 0);
    final second = layBoxColor(context, 1);
    final cells = <Widget>[
      AniCell(
        caption: 'AnimatedContainer',
        minHeight: 64,
        child: AnimatedContainer(
          key: const Key('ANI-04-box'),
          duration: _duration,
          onEnd: _end,
          width: _on ? 120 : 60,
          height: _on ? 40 : 60,
          decoration: BoxDecoration(
            color: _on ? second : first,
            borderRadius: BorderRadius.circular(_on ? 20 : 4),
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedPadding',
        child: LayArea(
          child: AnimatedPadding(
            duration: _duration,
            padding: EdgeInsetsDirectional.only(
              start: _on ? 60 : 4,
              top: 4,
              bottom: 4,
            ),
            child: const NumberBox('P', index: 2, width: 32, height: 32),
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedAlign',
        child: LayArea(
          height: 44,
          child: AnimatedAlign(
            duration: _duration,
            alignment: _on
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: const NumberBox('A', index: 3, width: 32, height: 32),
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedPositioned',
        child: LayArea(
          height: 44,
          child: Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: _duration,
                left: _on ? 100 : 4,
                top: 4,
                child: const NumberBox('L', index: 4, width: 32, height: 32),
              ),
            ],
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedPositionedDirectional',
        child: LayArea(
          height: 44,
          child: Stack(
            children: <Widget>[
              AnimatedPositionedDirectional(
                duration: _duration,
                start: _on ? 100 : 4,
                top: 4,
                child: const NumberBox('S', index: 5, width: 32, height: 32),
              ),
            ],
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedRotation',
        child: AnimatedRotation(
          duration: _duration,
          turns: _on ? 0.375 : 0,
          child: const NumberBox('R', index: 0, width: 40, height: 40),
        ),
      ),
      AniCell(
        caption: 'AnimatedDefaultTextStyle',
        child: AnimatedDefaultTextStyle(
          duration: _duration,
          style: _on
              ? AppType.titleLarge.copyWith(color: palette.accent)
              : AppType.bodySmall.copyWith(color: palette.onSurface),
          child: const Text('Text style'),
        ),
      ),
      AniCell(
        caption: 'AnimatedPhysicalModel',
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedPhysicalModel(
            duration: _duration,
            elevation: _on ? 10 : 0,
            color: _on
                ? palette.surfaceContainerHighest
                : palette.surfaceContainerLow,
            shadowColor: const Color(0xFF000000),
            borderRadius: BorderRadius.circular(_on ? 16 : 2),
            child: const SizedBox(width: 80, height: 36),
          ),
        ),
      ),
      AniCell(
        caption: 'AnimatedFractionallySizedBox',
        child: LayArea(
          height: 36,
          child: AnimatedFractionallySizedBox(
            duration: _duration,
            widthFactor: _on ? 1 : 0.3,
            alignment: AlignmentDirectional.centerStart,
            child: const NumberBox('F', index: 1, width: null, height: null),
          ),
        ),
      ),
      AniCell(
        caption: 'TweenAnimationBuilder',
        child: TweenAnimationBuilder<double>(
          duration: _duration,
          tween: Tween<double>(end: _on ? 100 : 0),
          builder: (context, value, _) => Text(
            value.toStringAsFixed(0),
            style: AppType.titleLarge.copyWith(color: palette.onSurface),
          ),
        ),
      ),
      if (widget.set == CatalogSet.material)
        AniCell(
          caption: 'AnimatedTheme',
          child: _ThemedSample(on: _on, duration: _duration),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('ANI-04-change'),
          label: 'Change them all',
          onPressed: () => setState(() => _on = !_on),
        ),
        Readout(
          key: const Key('ANI-04-state'),
          'Values: ${_on ? 'second' : 'first'}; AnimatedContainer ended $_ended times',
        ),
        const SizedBox(height: 8),
        Wrap(
          key: const Key('ANI-04-samples'),
          spacing: 12,
          runSpacing: 12,
          children: cells,
        ),
        const Caption('Four curves: linear, easeInOut, easeOutBack, bounceOut'),
        Column(
          key: const Key('ANI-04-curves'),
          children: <Widget>[
            for (final (index, curve) in <Curve>[
              Curves.linear,
              Curves.easeInOut,
              Curves.easeOutBack,
              Curves.bounceOut,
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: LayArea(
                  height: 30,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 1200),
                      curve: curve,
                      alignment: _on
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: NumberBox(
                        '${index + 1}',
                        index: index,
                        width: 22,
                        height: 22,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A Material button under an AnimatedTheme whose colors change. Built only in the Material
/// catalog.
class _ThemedSample extends StatelessWidget {
  const _ThemedSample({required this.on, required this.duration});

  final bool on;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = m.Theme.of(context);
    final palette = Palette.of(context);
    final scheme = theme.colorScheme.copyWith(
      primary: on ? palette.accent : palette.primary,
      onPrimary: on ? palette.onAccent : palette.onPrimary,
    );
    return m.AnimatedTheme(
      duration: duration,
      data: theme.copyWith(colorScheme: scheme),
      child: m.FilledButton(onPressed: () {}, child: const Text('Themed')),
    );
  }
}

/// ANI-05: a text that grows from two lines to ten, once with AnimatedSize and once with
/// AnimatedContainer.
class Ani05 extends StatefulWidget {
  const Ani05({super.key});

  @override
  State<Ani05> createState() => _Ani05State();
}

class _Ani05State extends State<Ani05> {
  static const Duration _duration = Duration(milliseconds: 600);
  static const String _text =
      'Line one of a made-up note about a parcel.\n'
      'Line two says it left the shop on time.\n'
      'Line three: it is on a truck.\n'
      'Line four: the truck is on a road.\n'
      'Line five: the road is long.\n'
      'Line six: the parcel waits at a depot.\n'
      'Line seven: it is sorted again.\n'
      'Line eight: it is out for delivery.\n'
      'Line nine: nobody was home.\n'
      'Line ten: it is next door.';

  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final style = AppType.bodyMedium.copyWith(color: palette.onSurface);
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('ANI-05-toggle'),
          label: _open ? 'Show two lines' : 'Show ten lines',
          onPressed: () => setState(() => _open = !_open),
        ),
        Readout('Lines: ${_open ? 10 : 2}'),
        const Caption('AnimatedSize around the text'),
        LayArea(
          key: const Key('ANI-05-card'),
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: AnimatedSize(
              duration: _duration,
              alignment: AlignmentDirectional.topStart,
              child: Text(
                _text,
                maxLines: _open ? 10 : 2,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ),
        ),
        const Caption('AnimatedContainer with a height of its own'),
        AnimatedContainer(
          key: const Key('ANI-05-container'),
          duration: _duration,
          curve: Curves.easeInOut,
          width: double.infinity,
          height: lineHeight * (_open ? 10 : 2) + 22,
          padding: const EdgeInsets.all(10),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            border: Border.all(color: palette.outline),
            borderRadius: BorderRadius.circular(AppRadius.extraSmall),
          ),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Text(_text, style: style),
          ),
        ),
      ],
    );
  }
}
