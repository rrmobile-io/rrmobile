import 'dart:typed_data';
import 'dart:ui' as ui;

import '../drawing/affine.dart';
import '../drawing/drawing.dart';
import '../drawing/path_writer.dart';
import 'frame.dart';
import 'reading_context.dart';
import 'screen_reader.dart';

/// One state of the canvas: what `save` keeps and `restore` brings back.
class SavedState {
  SavedState(this.matrix, this.alpha, this.clips);

  Affine matrix;

  /// The transparency of the layers the drawing code opened (rule 54).
  double alpha;
  List<ClipShape> clips;
}

/// The state of the canvas while the screen is read: the transform, the transparency and the
/// cuts, with what `save` keeps and `restore` brings back.
abstract class CanvasBase implements ui.Canvas {
  CanvasBase(this.reader, this.view);

  final ScreenReader reader;

  /// The app's view, in the root's space.
  final ui.Rect view;
  late ReadingContext context;
  final List<SavedState> _saved = <SavedState>[];
  SavedState _state = SavedState(Affine.identity, 1, const <ClipShape>[]);

  Affine get matrix => _state.matrix;

  set matrix(Affine value) => _state.matrix = value;

  int get clipCount => _state.clips.length;

  /// The transparency of the layers that are open.
  double get alpha => _state.alpha;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  int getSaveCount() => _saved.length + 1;

  @override
  void save() {
    _saved.add(_state);
    _state = SavedState(_state.matrix, _state.alpha, _state.clips);
  }

  @override
  void saveLayer(ui.Rect? bounds, ui.Paint paint) {
    save();
    _state.alpha *= paint.color.a;
  }

  @override
  void restore() {
    if (_saved.isNotEmpty) {
      _state = _saved.removeLast();
    }
  }

  @override
  void restoreToCount(int count) {
    while (_saved.length + 1 > count && _saved.isNotEmpty) {
      _state = _saved.removeLast();
    }
  }

  @override
  void translate(double dx, double dy) =>
      _state.matrix = _state.matrix.translated(dx, dy);

  @override
  void scale(double sx, [double? sy]) =>
      _state.matrix = _state.matrix.scaled(sx, sy ?? sx);

  @override
  void rotate(double radians) => _state.matrix = _state.matrix.rotated(radians);

  @override
  void skew(double sx, double sy) =>
      _state.matrix = _state.matrix.after(Affine(1, sy, sx, 1, 0, 0));

  @override
  void transform(Float64List matrix4) =>
      _state.matrix = _state.matrix.after(Affine.fromMatrix4(matrix4));

  @override
  Float64List getTransform() {
    final Affine m = _state.matrix;
    return Float64List.fromList(<double>[
      m.a,
      m.b,
      0,
      0,
      m.c,
      m.d,
      0,
      0,
      0,
      0,
      1,
      0,
      m.e,
      m.f,
      0,
      1,
    ]);
  }

  @override
  ui.Rect getDestinationClipBounds() => view;

  @override
  ui.Rect getLocalClipBounds() {
    final Affine? inverse = _state.matrix.inverse;
    return inverse == null ? ui.Rect.zero : inverse.bounds(view);
  }

  void _clip(bool Function(PathWriter writer) write, {bool evenOdd = false}) {
    _state.clips = <ClipShape>[
      ..._state.clips,
      ClipShape(_state.matrix, write, evenOdd: evenOdd),
    ];
  }

  @override
  void clipRect(
    ui.Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) {
    if (clipOp != ui.ClipOp.intersect) {
      return;
    }
    _clip((PathWriter writer) {
      writer.rect(rect);
      return true;
    });
  }

  @override
  void clipRRect(ui.RRect rrect, {bool doAntiAlias = true}) {
    _clip((PathWriter writer) {
      writer.rrect(rrect);
      return true;
    });
  }

  @override
  void clipRSuperellipse(
    ui.RSuperellipse rsuperellipse, {
    bool doAntiAlias = true,
  }) => clipRRect(rounded(rsuperellipse), doAntiAlias: doAntiAlias);

  @override
  void clipPath(ui.Path path, {bool doAntiAlias = true}) {
    _clip(
      (PathWriter writer) => writer.path(path),
      evenOdd: path.fillType == ui.PathFillType.evenOdd,
    );
  }

  /// The rounded rectangle closest to a rounded superellipse: the same box and radii.
  ui.RRect rounded(ui.RSuperellipse shape) => ui.RRect.fromLTRBAndCorners(
    shape.left,
    shape.top,
    shape.right,
    shape.bottom,
    topLeft: shape.tlRadius,
    topRight: shape.trRadius,
    bottomRight: shape.brRadius,
    bottomLeft: shape.blRadius,
  );

  /// The clips the current frame's own drawing code set, outermost first.
  List<ClipShape> clipsOf(Frame f) {
    final List<ClipShape> all = _state.clips;
    if (f.clipBase <= 0) {
      return all;
    }
    if (f.clipBase >= all.length) {
      return const <ClipShape>[];
    }
    if (identical(_cutFrom, all) && _cutBase == f.clipBase) {
      return _cut;
    }
    _cutFrom = all;
    _cutBase = f.clipBase;
    return _cut = all.sublist(f.clipBase);
  }

  List<ClipShape>? _cutFrom;
  int _cutBase = 0;
  List<ClipShape> _cut = const <ClipShape>[];
}
