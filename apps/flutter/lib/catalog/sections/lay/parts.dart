import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';

// Small parts the layout rows share: colored boxes with a number or a letter in them, so a
// replay shows where each child landed, and an outlined area that shows the parent's bounds.

/// The color of the box with this index, from the palette, so light and dark both work.
Color layBoxColor(BuildContext context, int index) {
  final palette = Palette.of(context);
  final colors = <Color>[
    palette.accent,
    palette.primary,
    palette.secondary,
    palette.error,
    palette.outline,
    palette.accentContainer,
  ];
  return colors[index % colors.length];
}

/// Dark or light text, whichever reads on [color].
Color layTextOn(Color color) {
  return color.computeLuminance() > 0.45
      ? const Color(0xFF121212)
      : const Color(0xFFFFFFFF);
}

/// A colored box with a number or a letter in it.
class NumberBox extends StatelessWidget {
  const NumberBox(
    this.label, {
    super.key,
    this.index = 0,
    this.width = 40,
    this.height = 40,
  });

  final String label;

  /// Picks the color.
  final int index;

  /// The box's size. Null lets the parent decide.
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final color = layBoxColor(context, index);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.extraSmall),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: AppType.labelLarge.copyWith(color: layTextOn(color)),
      ),
    );
  }
}

/// An outlined area that shows where a parent's box is.
class LayArea extends StatelessWidget {
  const LayArea({super.key, this.width, this.height, required this.child});

  final double? width;
  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        border: Border.all(color: palette.outline),
        borderRadius: BorderRadius.circular(AppRadius.extraSmall),
      ),
      child: child,
    );
  }
}

/// Reports the size its child was laid out at, after the frame, so a row can show it.
class SizeReporter extends SingleChildRenderObjectWidget {
  const SizeReporter({super.key, required this.onSize, super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderSizeReporter(onSize);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSizeReporter renderObject,
  ) {
    renderObject.onSize = onSize;
  }
}

class RenderSizeReporter extends RenderProxyBox {
  RenderSizeReporter(this.onSize);

  ValueChanged<Size> onSize;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final measured = size;
    if (measured != _reported) {
      _reported = measured;
      // Layout cannot change state, so the size is handed on after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) {
          onSize(measured);
        }
      });
    }
  }
}

/// A sample with its size in a readout under it.
class Measured extends StatefulWidget {
  const Measured({super.key, required this.caption, required this.child});

  final String caption;
  final Widget child;

  @override
  State<Measured> createState() => _MeasuredState();
}

class _MeasuredState extends State<Measured> {
  Size? _size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final size = _size;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: Text(
            widget.caption,
            style: AppType.labelSmall.copyWith(color: palette.onSurfaceVariant),
          ),
        ),
        SizeReporter(
          onSize: (value) {
            if (mounted && value != _size) {
              setState(() => _size = value);
            }
          },
          child: widget.child,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            size == null
                ? 'Size: measuring'
                : 'Size: ${size.width.toStringAsFixed(0)} × ${size.height.toStringAsFixed(0)}',
            style: AppType.monospace.copyWith(color: palette.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
