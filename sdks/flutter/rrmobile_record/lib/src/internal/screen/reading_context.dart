// The reading asks render objects what only their parents and Flutter itself ask: to paint, and
// what they tell accessibility.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show SnapshotPainter;

import '../drawing/affine.dart';
import '../tree/wireframe.dart';
import 'frame.dart';
import 'screen_canvas.dart';
import 'screen_reader.dart';

/// What every part of the reading works with: the reader, the canvas and the frame of the render
/// object that is painting. The parts are extensions of this class, each in a file of its own.
/// [ScreenContext] is the whole of it.
abstract class ReadingContext extends ClipContext implements PaintingContext {
  ReadingContext(this.reader, this.screenCanvas, this.frame);

  final ScreenReader reader;
  final ScreenCanvas screenCanvas;
  Frame frame;

  @override
  ui.Canvas get canvas => screenCanvas;

  @override
  ui.Rect get estimatedBounds => screenCanvas.view;

  @override
  void setIsComplexHint() {}

  @override
  void setWillChangeHint() {}

  @override
  void stopRecordingIfNeeded() {}

  @override
  VoidCallback addCompositionCallback(CompositionCallback callback) => () {};

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  Wireframe wire(int id, String type, Affine at, ui.Size size) =>
      Wireframe(id, type, 0, 0, round1(size.width), round1(size.height))
        ..at = at;

  /// Runs the painting code of [child] in [next].
  void paintObject(RenderObject child, Frame next, ui.Offset offset) =>
      _paintIn(next, () => child.paint(this, offset));

  /// Paints what the `SnapshotWidget` of [object] shows with [painter] and its child, and never
  /// a picture of the child (feature spec 011, rule 61).
  void paintLive(
    RenderProxyBox object,
    SnapshotPainter painter,
    Frame next,
    ui.Offset offset,
  ) {
    if (object.size.isEmpty) {
      return;
    }
    _paintIn(
      next,
      () => painter.paint(this, offset, object.size, (
        PaintingContext context,
        ui.Offset at,
      ) {
        final RenderBox? child = object.child;
        if (child != null) {
          context.paintChild(child, at);
        }
      }),
    );
  }

  /// Runs [paint] in [next]. Code that throws leaves the render object with what it had
  /// painted, and the reading goes on (rule 5).
  void _paintIn(Frame next, VoidCallback paint) {
    final Frame before = frame;
    final int saves = screenCanvas.getSaveCount();
    frame = next;
    next.clipBase = screenCanvas.clipCount;
    try {
      paint();
    } catch (_) {
      // Left out, and no failed reading.
    }
    screenCanvas.restoreToCount(saves);
    frame = before;
  }

  /// Paints the one child of a render object whose own look was read from its properties.
  void paintInside(RenderObject? child, Frame next, ui.Offset offset) {
    if (child == null) {
      return;
    }
    final Frame before = frame;
    frame = next;
    try {
      paintChild(child, offset);
    } finally {
      frame = before;
    }
  }
}
