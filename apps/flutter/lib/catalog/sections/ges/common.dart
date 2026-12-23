import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';

// Small pieces the gesture rows share.

/// A position rounded to whole points, as the readouts show it: "(120, 48)".
String point(Offset offset) => '(${offset.dx.round()}, ${offset.dy.round()})';

/// A box with a label in its middle: the target of a gesture.
class GestureBox extends StatelessWidget {
  const GestureBox({
    super.key,
    required this.label,
    this.width,
    this.height = 80,
    this.color,
    this.textColor,
  });

  final String label;
  final double? width;
  final double height;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color ?? palette.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppType.bodySmall.copyWith(
          color: textColor ?? palette.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// A pad with a border, the area a pointer row listens on.
class Pad extends StatelessWidget {
  const Pad({super.key, required this.child, this.height = 200});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surfaceContainerLow,
          border: Border.all(color: palette.outlineVariant),
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: child,
        ),
      ),
    );
  }
}
