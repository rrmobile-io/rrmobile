import 'dart:typed_data';
import 'dart:ui' as ui;

import '../drawing/affine.dart';
import '../drawing/path_writer.dart';
import 'canvas_base.dart';
import 'canvas_shapes.dart';
import 'frame.dart';

/// The `Canvas` render objects draw on. It writes shapes down as paths and draws nothing
/// (rule 49).
class ScreenCanvas extends CanvasBase {
  ScreenCanvas(super.reader, super.view);

  @override
  void drawColor(ui.Color color, ui.BlendMode blendMode) {
    drawPaint(
      ui.Paint()
        ..color = color
        ..blendMode = blendMode,
    );
  }

  @override
  void drawPaint(ui.Paint paint) {
    // Fills what the canvas is cut to: the box of the render object that is painting.
    final Frame f = context.frame;
    final Affine? inverse = matrix.inverse;
    if (inverse == null) {
      return;
    }
    final ui.Rect box = inverse.after(f.at).bounds(ui.Offset.zero & f.size);
    final ui.Paint fill = ui.Paint()
      ..color = paint.color
      ..blendMode = paint.blendMode
      ..shader = paint.shader;
    writeShape(fill, (PathWriter writer) {
      writer.rect(box);
      return true;
    }, plain: box);
  }

  @override
  void drawRect(ui.Rect rect, ui.Paint paint) {
    if (!rect.isFinite) {
      drawPaint(paint);
      return;
    }
    writeShape(paint, (PathWriter writer) {
      writer.rect(rect);
      return true;
    }, plain: rect);
  }

  @override
  void drawRRect(ui.RRect rrect, ui.Paint paint) {
    final bool stroke = paint.style == ui.PaintingStyle.stroke;
    writeShape(
      paint,
      (PathWriter writer) {
        writer.rrect(rrect);
        return true;
      },
      plain: rrect.outerRect,
      radius: radiiAt(rrect.scaleRadii(), stroke ? paint.strokeWidth / 2 : 0),
    );
  }

  @override
  void drawRSuperellipse(ui.RSuperellipse rsuperellipse, ui.Paint paint) =>
      drawRRect(rounded(rsuperellipse), paint);

  @override
  void drawDRRect(ui.RRect outer, ui.RRect inner, ui.Paint paint) {
    // A ring whose width is the same all around is a border.
    final double left = inner.left - outer.left;
    final double top = inner.top - outer.top;
    final double right = outer.right - inner.right;
    final double bottom = outer.bottom - inner.bottom;
    final bool same =
        paint.style == ui.PaintingStyle.fill &&
        left > 0 &&
        (left - top).abs() < 0.01 &&
        (left - right).abs() < 0.01 &&
        (left - bottom).abs() < 0.01;
    writeShape(
      paint,
      (PathWriter writer) {
        writer.rrect(outer);
        writer.rrect(inner);
        return true;
      },
      evenOdd: true,
      plain: same ? outer.outerRect : null,
      radius: same ? radiiAt(outer.scaleRadii()) : null,
      ring: same ? left : null,
    );
  }

  @override
  void drawOval(ui.Rect rect, ui.Paint paint) {
    final bool round = (rect.width - rect.height).abs() < 0.01;
    writeShape(
      paint,
      (PathWriter writer) {
        writer.oval(rect);
        return true;
      },
      plain: round ? rect : null,
      radius: round
          ? (double scale) => tidy(
              rect.width / 2 * scale +
                  (paint.style == ui.PaintingStyle.stroke
                      ? paint.strokeWidth / 2 * scale
                      : 0),
            )
          : null,
    );
  }

  @override
  void drawCircle(ui.Offset c, double radius, ui.Paint paint) =>
      drawOval(ui.Rect.fromCircle(center: c, radius: radius), paint);

  @override
  void drawArc(
    ui.Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    ui.Paint paint,
  ) {
    writeShape(paint, (PathWriter writer) {
      writer.arc(rect, startAngle, sweepAngle, fromCenter: useCenter);
      return true;
    });
  }

  @override
  void drawLine(ui.Offset p1, ui.Offset p2, ui.Paint paint) {
    writeShape(paint, (PathWriter writer) {
      writer.moveTo(p1.dx, p1.dy);
      writer.lineTo(p2.dx, p2.dy);
      return true;
    }, line: true);
  }

  @override
  void drawPath(ui.Path path, ui.Paint paint) {
    writeShape(
      paint,
      (PathWriter writer) => writer.path(path),
      evenOdd: path.fillType == ui.PathFillType.evenOdd,
    );
  }

  @override
  void drawPoints(
    ui.PointMode pointMode,
    List<ui.Offset> points,
    ui.Paint paint,
  ) {
    if (points.isEmpty || points.length > 500) {
      return;
    }
    writeShape(paint, (PathWriter writer) {
      switch (pointMode) {
        case ui.PointMode.points:
          for (final ui.Offset point in points) {
            writer.moveTo(point.dx, point.dy);
            writer.lineTo(point.dx, point.dy);
          }
        case ui.PointMode.lines:
          for (int i = 0; i + 1 < points.length; i += 2) {
            writer.moveTo(points[i].dx, points[i].dy);
            writer.lineTo(points[i + 1].dx, points[i + 1].dy);
          }
        case ui.PointMode.polygon:
          writer.moveTo(points.first.dx, points.first.dy);
          for (int i = 1; i < points.length; i++) {
            writer.lineTo(points[i].dx, points[i].dy);
          }
      }
      return true;
    }, line: true);
  }

  @override
  void drawRawPoints(
    ui.PointMode pointMode,
    Float32List points,
    ui.Paint paint,
  ) {
    drawPoints(pointMode, <ui.Offset>[
      for (int i = 0; i + 1 < points.length && i < 1000; i += 2)
        ui.Offset(points[i], points[i + 1]),
    ], paint);
  }

  // What follows has no structure to record (rule 53).

  void _picture() {
    final Frame f = context.frame;
    if (!f.muted) {
      f.picture = true;
    }
  }

  @override
  void drawImage(ui.Image image, ui.Offset offset, ui.Paint paint) =>
      _picture();

  @override
  void drawImageRect(
    ui.Image image,
    ui.Rect src,
    ui.Rect dst,
    ui.Paint paint,
  ) => _picture();

  @override
  void drawImageNine(
    ui.Image image,
    ui.Rect center,
    ui.Rect dst,
    ui.Paint paint,
  ) => _picture();

  @override
  void drawPicture(ui.Picture picture) => _picture();

  @override
  void drawParagraph(ui.Paragraph paragraph, ui.Offset offset) {
    final Frame f = context.frame;
    if (!f.muted) {
      f.lost = true;
    }
  }

  @override
  void drawVertices(
    ui.Vertices vertices,
    ui.BlendMode blendMode,
    ui.Paint paint,
  ) => _picture();

  @override
  void drawShadow(
    ui.Path path,
    ui.Color color,
    double elevation,
    bool transparentOccluder,
  ) {}
}
