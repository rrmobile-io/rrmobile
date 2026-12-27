import 'dart:math' as math;
import 'dart:ui' as ui;

import '../drawing/affine.dart';
import '../drawing/drawing.dart';
import '../tree/wireframe.dart';
import 'frame.dart';
import 'reading_context.dart';

/// What a render object becomes when its painting is over: a wireframe, a drawing, or what is
/// inside it and nothing of its own.
extension Closing on ReadingContext {
  /// Writes what a frame's layers and pushes said about its look onto [wireframe].
  void putLook(Wireframe wireframe, Frame f) {
    if (f.opacity < 1) {
      wireframe.putStyle('opacity', tidy2(f.opacity));
    }
    final double? blur = f.blur;
    if (blur != null && blur > 0) {
      wireframe.putStyle('blur', tidy(blur));
    }
    final double? backdrop = f.backdrop;
    if (backdrop != null && backdrop > 0) {
      wireframe.putStyle('backdropBlur', tidy(backdrop));
    }
  }

  /// What a set of drawing calls becomes: a box, where one rectangle is all there is, or an
  /// image with the paths (rules 49 to 51).
  List<Wireframe>? makeDrawing(
    Frame f,
    List<DrawOp>? ops,
    Object slot, {
    bool own = false,
  }) {
    if (ops == null || ops.isEmpty) {
      return null;
    }
    final int id = own && f.slot == null
        ? reader.ids.of(f.object)
        : reader.ids.part(f.object, (f.slot, slot));
    if (ops.length == 1) {
      final PlainBox? plain = ops.first.plain;
      if (plain != null && ops.first.clips.isEmpty) {
        return <Wireframe>[
          wire(
            id,
            WireframeType.view,
            f.at.translated(plain.rect.left, plain.rect.top),
            plain.rect.size,
          )..style = plain.style,
        ];
      }
    }
    final Affine? inverse = f.inverse;
    final Drawing? drawing = inverse == null
        ? null
        : buildDrawing(ops, f.size, inverse, reader.options.maxDrawingLength);
    if (drawing == null) {
      f.lost = true;
      return null;
    }
    return <Wireframe>[
      wire(
        id,
        WireframeType.image,
        f.at.translated(drawing.box.left, drawing.box.top),
        drawing.box.size,
      )..put('vector', drawing.vector),
    ];
  }

  /// What a render object drew after one child and before the next goes between the two, in
  /// the order it was drawn: the thumb of a segmented control, over its dividers and under its
  /// labels (rule 12).
  void settle(Frame f) {
    final List<DrawOp>? ops = f.over;
    if (ops == null || ops.isEmpty || f.overStays) {
      return;
    }
    f.over = null;
    final List<Wireframe>? made = makeDrawing(f, ops, ('between', f.between++));
    if (made != null) {
      f.children.addAll(made);
    }
  }

  /// Ends a frame: decides whether its render object is a wireframe, and adds what it made to
  /// [into] (rules 8 to 13).
  void close(Frame f, List<Wireframe> into) {
    List<DrawOp>? behind = f.behind;
    Map<String, Object?>? style = f.style;
    // One rectangle over the whole box, behind everything, is the box's own background.
    if (behind != null && behind.length == 1) {
      final PlainBox? plain = behind.first.plain;
      if (plain != null &&
          behind.first.clips.isEmpty &&
          _covers(plain.rect, f.size)) {
        final Map<String, Object?> own = plain.style;
        if (style == null || !own.keys.any(style.containsKey)) {
          style = <String, Object?>{...own, ...?style};
          behind = null;
        }
      }
    }
    if (style != null &&
        style.length == 1 &&
        style.containsKey('borderRadius')) {
      // Round corners with nothing to round show nothing.
      style = null;
    }
    final bool real =
        f.force ||
        (style != null && style.isNotEmpty) ||
        f.opacity < 1 ||
        f.turned ||
        (f.blur ?? 0) > 0 ||
        (f.backdrop ?? 0) > 0;
    final bool alone = !real && f.children.isEmpty && f.last == null;
    final bool one = alone && ((behind == null) != (f.over == null));
    final List<Wireframe>? back = makeDrawing(f, behind, 0, own: one);
    final List<Wireframe>? front = makeDrawing(f, f.over, 1, own: one);
    final Wireframe? last = f.last;
    final String? native = f.native;
    if (!real) {
      if (alone && back == null && front == null) {
        // Nothing of what it drew can be recorded.
        if (native != null) {
          into.add(
            wire(_id(f), WireframeType.placeholder, f.at, f.size)
              ..put('label', native),
          );
        } else if (f.picture) {
          into.add(wire(_id(f), WireframeType.image, f.at, f.size));
        } else if (f.lost) {
          into.add(
            wire(_id(f), WireframeType.placeholder, f.at, f.size)
              ..put('label', 'drawing'),
          );
        }
        return;
      }
      // It shows nothing itself: what it painted takes its place (rule 13).
      if (back != null) {
        into.addAll(back);
      }
      into.addAll(f.children);
      if (front != null) {
        into.addAll(front);
      }
      if (last != null) {
        into.add(last);
      }
      return;
    }
    final List<Wireframe> children = <Wireframe>[
      ...?back,
      ...f.children,
      ...?front,
      ?last,
    ];
    String type = f.type;
    Map<String, Object?>? props = f.props;
    if (type == WireframeType.view &&
        children.isEmpty &&
        (style == null || style.isEmpty)) {
      if (native != null) {
        type = WireframeType.placeholder;
        props = <String, Object?>{'label': native};
      } else if (f.picture) {
        type = WireframeType.image;
      } else if (f.lost) {
        type = WireframeType.placeholder;
        props = <String, Object?>{'label': 'drawing'};
      }
    }
    final Wireframe wireframe = wire(_id(f), type, f.at, f.size)
      ..identifier = f.identifier
      ..style = style
      ..props = props;
    putLook(wireframe, f);
    if (f.turned) {
      final Affine? inverse = f.inverse;
      if (inverse != null) {
        wireframe.turn = inverse.after(f.inner);
      }
    }
    final ui.Size? content = f.content;
    if (f.scrolls && content != null) {
      final Affine? inverse = f.inverse;
      final Affine moved = inverse == null
          ? Affine.identity
          : inverse.after(f.inner);
      final bool sideways =
          content.width > f.size.width + 0.5 &&
          content.height <= f.size.height + 0.5;
      // How far the content is painted before the view's start. A view pulled past its end
      // shows its end.
      if (sideways) {
        wireframe.put(
          'scrollX',
          tidy(
            (-moved.e)
                .clamp(0, math.max(0, content.width - f.size.width))
                .toDouble(),
          ),
        );
      } else {
        wireframe.put(
          'scrollY',
          tidy(
            (-moved.f)
                .clamp(0, math.max(0, content.height - f.size.height))
                .toDouble(),
          ),
        );
      }
      wireframe.put('contentWidth', tidy(content.width));
      wireframe.put('contentHeight', tidy(content.height));
      wireframe.clips = true;
    }
    if (style != null && style['clip'] == true) {
      wireframe.clips = true;
    }
    if (f.wholeInput || WireframeType.isControl(type)) {
      wireframe.ignored = f.ignore;
    }
    if (children.isNotEmpty &&
        type != WireframeType.placeholder &&
        type != WireframeType.image) {
      reader.place(children, f.inner);
      wireframe.children = children;
    }
    into.add(wireframe);
  }

  int _id(Frame f) => f.slot == null
      ? reader.ids.of(f.object)
      : reader.ids.part(f.object, f.slot!);

  static bool _covers(ui.Rect rect, ui.Size size) =>
      rect.left.abs() <= 0.5 &&
      rect.top.abs() <= 0.5 &&
      (rect.right - size.width).abs() <= 0.5 &&
      (rect.bottom - size.height).abs() <= 0.5;
}
