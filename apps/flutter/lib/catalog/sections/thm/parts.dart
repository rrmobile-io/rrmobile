import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';

/// A row of buttons of the set in force, one per option, the chosen one filled. Unlike a
/// segmented control it wraps onto a second line, so it fits a narrow phone at any text size.
class ChoiceButtons<T> extends StatelessWidget {
  const ChoiceButtons({
    super.key,
    required this.prefix,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  /// The start of each button's key, such as `THM-02-mode`; the option's name follows it.
  final String prefix;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final option in options.entries)
          SetButton(
            key: Key(
              '$prefix-${option.value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}',
            ),
            label: option.value,
            filled: option.key == value,
            onPressed: () => onChanged(option.key),
          ),
      ],
    );
  }
}

/// A small square of one color with its name under it.
class Swatch extends StatelessWidget {
  const Swatch({super.key, required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final argb = color.toARGB32() & 0xFFFFFF;
    return SizedBox(
      width: 68,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            height: 32,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: palette.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.extraSmall),
            ),
          ),
          Text(
            name,
            style: AppType.labelSmall.copyWith(color: palette.onSurface),
          ),
          Text(
            '#${argb.toRadixString(16).padLeft(6, '0').toUpperCase()}',
            style: AppType.labelSmall.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Body text in the frame's colors, for a sample that is only words.
class BodyText extends StatelessWidget {
  const BodyText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: (style ?? AppType.bodyMedium).copyWith(
        color: Palette.of(context).onSurface,
      ),
    );
  }
}

/// "on" or "off".
String onOff(bool value) => value ? 'on' : 'off';
