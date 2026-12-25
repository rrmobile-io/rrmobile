import 'dart:math' as math;
import 'dart:ui' as ui;

import '../drawing/affine.dart';
import '../drawing/colors.dart';
import '../drawing/corners.dart';
import '../drawing/drawing.dart';
import '../drawing/path_writer.dart';
import 'canvas_base.dart';
import 'frame.dart';

/// How a shape is written down for the render object that draws it.
extension CanvasShapes on CanvasBase {
  /// Writes one shape down for the render object that is painting.
  void writeShape(
    ui.Paint paint,
    bool Function(PathWriter writer) write, {
    bool line = false,
    bool evenOdd = false,
    ui.Rect? plain,
    Object? Function(double scale)? radius,
    double? ring,
  }) {
    final Frame f = context.frame;
    if (f.muted) {
      return;
    }
    // A shadow that drawing code makes with a blur, and a shape that only cuts into what is
    // under it, are left out (rule 53).
    if (paint.maskFilter != null) {
      return;
    }
    final ui.BlendMode blend = paint.blendMode;
    if (blend == ui.BlendMode.clear ||
        blend == ui.BlendMode.dst ||
        blend == ui.BlendMode.dstIn ||
        blend == ui.BlendMode.dstOut) {
      return;
    }
    final ui.Color color = paint.color;
    // A shader does not say its colors. The shape is recorded in the paint's color where the
    // code set one, and left out where it is the black a paint begins with.
    if (paint.shader != null && color.toARGB32() == 0xff000000) {
      return;
    }
    final double alpha = this.alpha;
    if (isClear(color, alpha)) {
      return;
    }
    final Affine? inverse = f.inverse;
    if (inverse == null) {
      return;
    }
    final Affine to = inverse.after(matrix);
    final PathWriter writer = PathWriter(to);
    if (!write(writer)) {
      f.lost = true;
      return;
    }
    if (writer.isEmpty) {
      return;
    }
    final String written = colorText(color, alpha);
    final bool stroke = line || paint.style == ui.PaintingStyle.stroke;
    final double scale = to.scale;
    // A line of no width is drawn one pixel wide.
    final double width = stroke
        ? math.max(paint.strokeWidth, 1 / reader.density) * scale
        : 0;
    final List<ClipShape> clips = clipsOf(f);
    PlainBox? box;
    if (plain != null &&
        clips.isEmpty &&
        to.b.abs() < 1e-6 &&
        to.c.abs() < 1e-6 &&
        to.a > 0 &&
        to.d > 0) {
      final ui.Rect rect = to.bounds(plain);
      final bool even = (to.a - to.d).abs() < 1e-6;
      if (ring != null) {
        // The space between two rounded rectangles: a border.
        if (even) {
          box = PlainBox(
            rect,
            radius?.call(scale),
            borderColor: written,
            borderWidth: ring * scale,
          );
        }
      } else if (stroke) {
        if (even) {
          final ui.Rect outer = rect.inflate(width / 2);
          box = PlainBox(
            outer,
            radius?.call(scale),
            borderColor: written,
            borderWidth: width,
          );
        }
      } else if (even || radius == null) {
        box = PlainBox(rect, radius?.call(scale), fill: written);
      }
    }
    f.draw(
      DrawOp(
        d: writer.data,
        bounds: writer.bounds,
        fill: stroke ? null : written,
        evenOdd: evenOdd,
        stroke: stroke ? written : null,
        strokeWidth: width,
        lineCap: !stroke || paint.strokeCap == ui.StrokeCap.butt
            ? null
            : paint.strokeCap.name,
        lineJoin: !stroke || paint.strokeJoin == ui.StrokeJoin.miter
            ? null
            : paint.strokeJoin.name,
        miterLimit: stroke && paint.strokeJoin == ui.StrokeJoin.miter
            ? paint.strokeMiterLimit
            : null,
        clips: clips,
        plain: box,
      ),
    );
  }
}

/// The corner radii of [r], [grow] larger, in the space a shape is written in.
Object? Function(double scale) radiiAt(ui.RRect r, [double grow = 0]) =>
    (double scale) {
      double corner(double x, double y) {
        final double smaller = math.min(x, y);
        return smaller <= 0 ? 0 : round1((smaller + grow) * scale);
      }

      return radiusValue(
        corner(r.tlRadiusX, r.tlRadiusY),
        corner(r.trRadiusX, r.trRadiusY),
        corner(r.brRadiusX, r.brRadiusY),
        corner(r.blRadiusX, r.blRadiusY),
      );
    };
