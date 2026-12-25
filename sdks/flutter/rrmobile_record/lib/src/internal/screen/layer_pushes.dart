// The reading asks render objects what only their parents and Flutter itself ask: to paint, and
// what they tell accessibility.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../drawing/blur.dart';
import '../drawing/corners.dart';
import 'closing.dart';
import 'frame.dart';
import 'reading_context.dart';

/// What render objects ask a `PaintingContext` for besides painting a child: cuts, transforms,
/// transparency and layers of their own.
mixin LayerPushes on ReadingContext {
  /// Paints what a render object cuts, in a view of the cut's shape (rule 10).
  void _clipped(
    ui.Offset offset,
    ui.Rect rect,
    Object? radius,
    PaintingContextCallback painter,
  ) {
    final Frame f = frame;
    if (f.ownClip || !rect.isFinite) {
      painter(this, offset);
      return;
    }
    if (rect.isEmpty) {
      return;
    }
    settle(f);
    final Affine at = screenCanvas.matrix.translated(
      offset.dx + rect.left,
      offset.dy + rect.top,
    );
    final Frame cut = Frame(f.object, at, rect.size, f)
      ..slot = (f.slot, 'clip', f.clips++)
      ..force = true
      ..style = <String, Object?>{'clip': true, 'borderRadius': ?radius}
      ..scope = f.scope
      ..ignore = f.ignore
      ..owner = f.owner
      ..flags = f.flags
      ..inControl = f.inControl
      ..clipBase = screenCanvas.clipCount;
    final int saves = screenCanvas.getSaveCount();
    frame = cut;
    try {
      painter(this, offset);
    } finally {
      screenCanvas.restoreToCount(saves);
      frame = f;
      close(cut, f.children);
      f.painted++;
    }
  }

  @override
  ClipRectLayer? pushClipRect(
    bool needsCompositing,
    ui.Offset offset,
    ui.Rect clipRect,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.hardEdge,
    ClipRectLayer? oldLayer,
  }) {
    if (clipBehavior == Clip.none) {
      painter(this, offset);
    } else {
      _clipped(offset, clipRect, null, painter);
    }
    return oldLayer;
  }

  @override
  ClipRRectLayer? pushClipRRect(
    bool needsCompositing,
    ui.Offset offset,
    ui.Rect bounds,
    ui.RRect clipRRect,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipRRectLayer? oldLayer,
  }) {
    if (clipBehavior == Clip.none) {
      painter(this, offset);
    } else {
      _clipped(
        offset,
        clipRRect.outerRect,
        radiusOfRRect(clipRRect.scaleRadii()),
        painter,
      );
    }
    return oldLayer;
  }

  @override
  ClipRSuperellipseLayer? pushClipRSuperellipse(
    bool needsCompositing,
    ui.Offset offset,
    ui.Rect bounds,
    ui.RSuperellipse clipRSuperellipse,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipRSuperellipseLayer? oldLayer,
  }) {
    if (clipBehavior == Clip.none) {
      painter(this, offset);
    } else {
      final ui.RRect round = screenCanvas.rounded(clipRSuperellipse);
      _clipped(offset, round.outerRect, radiusOfRRect(round), painter);
    }
    return oldLayer;
  }

  @override
  ClipPathLayer? pushClipPath(
    bool needsCompositing,
    ui.Offset offset,
    ui.Rect bounds,
    ui.Path clipPath,
    PaintingContextCallback painter, {
    Clip clipBehavior = Clip.antiAlias,
    ClipPathLayer? oldLayer,
  }) {
    if (clipBehavior == Clip.none || frame.ownClip) {
      painter(this, offset);
    } else {
      // A path does not say what shape it is: it is recorded as the rounded rectangle closest
      // to it.
      final ui.Rect rect = clipPath.getBounds();
      _clipped(offset, rect, radiusOfPath(clipPath, rect), painter);
    }
    return oldLayer;
  }

  @override
  ColorFilterLayer pushColorFilter(
    ui.Offset offset,
    ui.ColorFilter colorFilter,
    PaintingContextCallback painter, {
    ColorFilterLayer? oldLayer,
  }) {
    // A color filter is left out, and what is inside is recorded without it (rule 10).
    painter(this, offset);
    return oldLayer ?? ColorFilterLayer();
  }

  @override
  OpacityLayer pushOpacity(
    ui.Offset offset,
    int alpha,
    PaintingContextCallback painter, {
    OpacityLayer? oldLayer,
  }) {
    if (alpha > 0) {
      frame.opacity *= alpha / 255;
      // Flutter keeps the offset on the opacity layer and paints what is inside from zero.
      final int saves = screenCanvas.getSaveCount();
      screenCanvas.save();
      screenCanvas.translate(offset.dx, offset.dy);
      try {
        painter(this, ui.Offset.zero);
      } finally {
        screenCanvas.restoreToCount(saves);
      }
    }
    return oldLayer ?? OpacityLayer();
  }

  /// True for a matrix that keeps the screen flat: no turn in depth and no perspective.
  static bool _flat(Float64List m) =>
      m[2].abs() < 1e-9 &&
      m[3].abs() < 1e-9 &&
      m[6].abs() < 1e-9 &&
      m[7].abs() < 1e-9 &&
      m[8].abs() < 1e-9 &&
      m[9].abs() < 1e-9 &&
      (m[15] - 1).abs() < 1e-9;

  void _transformed(
    ui.Offset offset,
    Matrix4 transform,
    PaintingContextCallback painter,
  ) {
    final Float64List storage = transform.storage;
    if (!_flat(storage)) {
      // Turning in three dimensions is left out: what is inside is recorded as it is laid out.
      painter(this, offset);
      return;
    }
    final Affine local = Affine.fromMatrix4(storage);
    final Frame f = frame;
    final Affine before = screenCanvas.matrix;
    final int saves = screenCanvas.getSaveCount();
    screenCanvas.save();
    screenCanvas.matrix = before
        .translated(offset.dx, offset.dy)
        .after(local)
        .translated(-offset.dx, -offset.dy);
    if (!local.isTranslation &&
        !f.turned &&
        !f.scrolls &&
        f.painted == 0 &&
        identical(before, f.opened)) {
      // The render object that asked for the transform carries it (rule 10).
      f.turned = true;
      f.inner = screenCanvas.matrix.translated(f.dx, f.dy);
    }
    try {
      painter(this, offset);
    } finally {
      screenCanvas.restoreToCount(saves);
    }
  }

  @override
  TransformLayer? pushTransform(
    bool needsCompositing,
    ui.Offset offset,
    Matrix4 transform,
    PaintingContextCallback painter, {
    TransformLayer? oldLayer,
  }) {
    _transformed(offset, transform, painter);
    return oldLayer;
  }

  @override
  void pushLayer(
    Layer childLayer,
    PaintingContextCallback painter,
    ui.Offset offset, {
    ui.Rect? childPaintBounds,
  }) {
    final Frame f = frame;
    final int saves = screenCanvas.getSaveCount();
    try {
      if (childLayer is FollowerLayer) {
        // What follows another widget is painted where that widget was when the last frame
        // was put together.
        final Matrix4? last = childLayer.getLastTransform();
        if (last == null) {
          if (childLayer.showWhenUnlinked != true) {
            return;
          }
          painter(this, offset);
          return;
        }
        if (!_flat(last.storage)) {
          painter(this, offset);
          return;
        }
        screenCanvas.save();
        screenCanvas.matrix = f.at.after(Affine.fromMatrix4(last.storage));
        painter(this, offset);
        return;
      }
      if (childLayer is BackdropFilterLayer) {
        final double? blur = blurOf(childLayer.filter);
        if (blur != null) {
          f.backdrop = blur;
        }
        painter(this, offset);
        return;
      }
      if (childLayer is ClipRectLayer) {
        final ui.Rect? rect = childLayer.clipRect;
        if (rect != null && childLayer.clipBehavior != Clip.none) {
          _clipped(
            ui.Offset.zero,
            rect,
            null,
            (PaintingContext context, ui.Offset _) => painter(context, offset),
          );
          return;
        }
      } else if (childLayer is ClipRRectLayer) {
        final ui.RRect? rect = childLayer.clipRRect;
        if (rect != null && childLayer.clipBehavior != Clip.none) {
          _clipped(
            ui.Offset.zero,
            rect.outerRect,
            radiusOfRRect(rect.scaleRadii()),
            (PaintingContext context, ui.Offset _) => painter(context, offset),
          );
          return;
        }
      } else if (childLayer is ClipPathLayer) {
        final ui.Path? path = childLayer.clipPath;
        if (path != null && childLayer.clipBehavior != Clip.none) {
          final ui.Rect rect = path.getBounds();
          _clipped(
            ui.Offset.zero,
            rect,
            radiusOfPath(path, rect),
            (PaintingContext context, ui.Offset _) => painter(context, offset),
          );
          return;
        }
      } else if (childLayer is LeaderLayer) {
        screenCanvas.save();
        screenCanvas.translate(childLayer.offset.dx, childLayer.offset.dy);
      } else if (childLayer is OffsetLayer) {
        if (childLayer is OpacityLayer) {
          final int alpha = childLayer.alpha ?? 255;
          if (alpha <= 0) {
            return;
          }
          f.opacity *= alpha / 255;
        } else if (childLayer is ImageFilterLayer) {
          final double? blur = blurOf(childLayer.imageFilter);
          if (blur != null) {
            f.blur = blur;
          }
        }
        final ui.Offset moved = childLayer.offset;
        if (childLayer is TransformLayer) {
          final Matrix4? transform = childLayer.transform;
          if (transform != null && _flat(transform.storage)) {
            screenCanvas.save();
            screenCanvas.matrix = screenCanvas.matrix
                .translated(moved.dx, moved.dy)
                .after(Affine.fromMatrix4(transform.storage));
          }
        } else if (moved != ui.Offset.zero) {
          screenCanvas.save();
          screenCanvas.translate(moved.dx, moved.dy);
        }
      }
      painter(this, offset);
    } finally {
      screenCanvas.restoreToCount(saves);
    }
  }

  @override
  void addLayer(Layer layer) {
    // A layer the engine fills itself: a video, a camera or a native view (feature spec 012).
    if (layer is TextureLayer) {
      frame.native = 'video';
    } else if (layer is PlatformViewLayer) {
      frame.native = 'native';
    }
  }
}
