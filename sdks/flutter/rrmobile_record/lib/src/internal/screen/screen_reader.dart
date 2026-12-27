import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../options.dart';
import '../drawing/affine.dart';
import '../fonts/icons.dart';
import '../privacy/privacy_rules.dart';
import '../text/text_reader.dart';
import '../tree/ids.dart';
import '../tree/wireframe.dart';
import 'closing.dart';
import 'frame.dart';
import 'reading.dart';
import 'screen_canvas.dart';
import 'screen_context.dart';
import 'widget_scan.dart';

/// Reads a screen by having Flutter paint it into a recorder that draws nothing (decision
/// 0033; feature spec 011).
class ScreenReader {
  ScreenReader({
    required this.options,
    required this.rules,
    required this.ids,
    required this.icons,
    this.host = false,
  });

  /// True in the guest's part of a native recorder's recording: the host reads the native
  /// views, so each is a `view` or a `web` and not a placeholder (feature spec 012, rule 31).
  final bool host;

  /// The native views of the reading that is being made.
  List<NativeView> natives = <NativeView>[];

  final RecordOptions options;
  final PrivacyRules rules;
  final IdRegistry ids;
  final IconFonts icons;
  final WidgetScan scan = WidgetScan();
  final TextReader texts = TextReader();

  final Expando<int> seen = Expando<int>('rrmobile seen');

  /// Password fields that an `RRUnmask` may show, by the first render object under the marker.
  final Map<RenderObject, Wireframe> offered = <RenderObject, Wireframe>{};
  final Expando<Still> stills = Expando<Still>('rrmobile still');

  /// The ignored sliders, each with the [stamp] of the reading that saw it.
  final Expando<int> ignoredSliders = Expando<int>('rrmobile ignored sliders');
  int stamp = 0;
  bool waiting = false;
  int objects = 0;
  int now = 0;
  double density = 1;

  /// Reads the screen under [view]. [rootElement] is the root of the app's widgets, and [now]
  /// the time in milliseconds.
  Reading read(RenderView view, Element? rootElement, int now) {
    stamp++;
    offered.clear();
    waiting = false;
    objects = 0;
    this.now = now;
    density = view.flutterView.devicePixelRatio;
    if (rootElement != null) {
      scan.scan(rootElement);
    }
    final ui.Size size = view.size;
    final Wireframe root = Wireframe(
      ids.rootId,
      WireframeType.root,
      0,
      0,
      round1(size.width),
      round1(size.height),
    );
    root.bounds = ui.Offset.zero & size;
    // The root has one child for the app's view, which holds everything else (feature spec
    // 011, rule 14).
    final Frame frame = Frame(view, Affine.identity, size, null)..force = true;
    final ScreenCanvas canvas = ScreenCanvas(this, ui.Offset.zero & size);
    final ScreenContext context = ScreenContext(this, canvas, frame);
    canvas.context = context;
    final RenderBox? child = view.child;
    if (child != null) {
      context.paintChild(child, ui.Offset.zero);
    }
    final List<Wireframe> made = <Wireframe>[];
    context.close(frame, made);
    place(made, Affine.identity);
    root.children = made;
    final List<NativeView> natives = this.natives;
    this.natives = <NativeView>[];
    return Reading(root, waiting, objects, natives);
  }

  /// Gives each wireframe of [list] its place in the space [inner], from where it is in the
  /// root, and its transform where it has one (feature spec 011, rules 10 and 16).
  void place(List<Wireframe> list, Affine inner) {
    final Affine? inverse = inner.inverse;
    if (inverse == null) {
      list.clear();
      return;
    }
    for (final Wireframe wireframe in list) {
      final Affine? at = wireframe.at;
      if (at == null) {
        // Placed by an earlier reading, and kept.
        continue;
      }
      final Affine relative = inverse.after(at);
      final Affine? turn = wireframe.turn;
      final Affine full = turn == null ? relative : relative.after(turn);
      wireframe.x = round1(relative.e);
      wireframe.y = round1(relative.f);
      if (!full.isTranslation) {
        _transform(wireframe, relative, full);
      } else {
        wireframe.x = round1(full.e);
        wireframe.y = round1(full.f);
      }
      wireframe.bounds = (turn == null ? at : at.after(turn)).bounds(
        ui.Rect.fromLTWH(0, 0, wireframe.width, wireframe.height),
      );
      wireframe.at = null;
      wireframe.turn = null;
    }
  }

  /// Writes a turn or a change of size as the wireframe's `transform`. A slant, which the
  /// format cannot say, is left out: the wireframe is recorded as it is laid out.
  static void _transform(Wireframe wireframe, Affine relative, Affine full) {
    final double a = full.a;
    final double b = full.b;
    final double c = full.c;
    final double d = full.d;
    final double first = math.sqrt(a * a + b * b);
    final double second = math.sqrt(c * c + d * d);
    if (first < 1e-6 || second < 1e-6) {
      return;
    }
    if ((a * c + b * d).abs() > 1e-3 * first * second) {
      return;
    }
    final double width = wireframe.width;
    final double height = wireframe.height;
    final double rotation = math.atan2(b, a) * 180 / math.pi;
    final double scaleX = first;
    final double scaleY = (a * d - b * c) / first;
    // The point that stays in place: the one the transform leaves where the layout put it, or
    // the middle of the box, with the box moved to fit.
    double originX = 0.5;
    double originY = 0.5;
    double x = full.e - width / 2 + a * width / 2 + c * height / 2;
    double y = full.f - height / 2 + b * width / 2 + d * height / 2;
    if (relative.isTranslation && width > 0 && height > 0) {
      final double tx = full.e - relative.e;
      final double ty = full.f - relative.f;
      final double determinant = (1 - a) * (1 - d) - b * c;
      if (determinant.abs() > 1e-6) {
        final double ox = ((1 - d) * tx + c * ty) / determinant;
        final double oy = (b * tx + (1 - a) * ty) / determinant;
        final double fx = ox / width;
        final double fy = oy / height;
        if (fx >= -1 && fx <= 2 && fy >= -1 && fy <= 2) {
          originX = fx;
          originY = fy;
          x = relative.e;
          y = relative.f;
        }
      }
    }
    wireframe.x = round1(x);
    wireframe.y = round1(y);
    final Map<String, Object?> transform = <String, Object?>{
      if (rotation.abs() > 0.01) 'rotation': tidy2(rotation),
      if ((scaleX - 1).abs() > 1e-3) 'scaleX': _fine(scaleX),
      if ((scaleY - 1).abs() > 1e-3) 'scaleY': _fine(scaleY),
      if ((originX - 0.5).abs() > 1e-3) 'originX': _fine(originX),
      if ((originY - 0.5).abs() > 1e-3) 'originY': _fine(originY),
    };
    if (transform.isNotEmpty) {
      wireframe.putStyle('transform', transform);
    }
  }

  static num _fine(double value) {
    final double rounded = (value * 1000).roundToDouble() / 1000;
    return rounded == rounded.truncateToDouble() ? rounded.toInt() : rounded;
  }
}
