// The reading asks render objects what only their parents and Flutter itself ask: to paint, and
// what they tell accessibility.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../options.dart';
import 'affine.dart';
import 'box_reader.dart';
import 'drawing.dart';
import 'icons.dart';
import 'ids.dart';
import 'privacy.dart';
import 'text_reader.dart';
import 'widget_scan.dart';
import 'wireframe.dart';

/// What one reading of the screen found.
class Reading {
  Reading(
    this.root,
    this.waiting,
    this.objects, [
    this.natives = const <NativeView>[],
  ]);

  /// The native views the reading found, for a host that reads them (feature spec 012, rule
  /// 32). Empty in a recording made in Dart.
  final List<NativeView> natives;

  /// The root wireframe, with everything inside it placed.
  final Wireframe root;

  /// True when an icon's font or picture was not there yet: the screen is read again when it
  /// is.
  final bool waiting;

  /// How many render objects were painted.
  final int objects;
}

/// A native view inside the Flutter screen, as the guest names it to its host (feature spec
/// 012, rules 32, 35 and 41).
class NativeView {
  const NativeView({
    required this.id,
    required this.viewId,
    required this.box,
    required this.mask,
    required this.ignore,
    this.web,
  });

  /// The ID of the wireframe that stands for it, a `view` or a `web`.
  final int id;

  /// The ID Flutter gave the platform view.
  final int viewId;

  /// Its box in the Flutter view, in logical pixels.
  final ui.Rect box;

  /// What the markers around it say about masking: true for `RRMask`, false for `RRUnmask`,
  /// and null for neither.
  final bool? mask;

  /// True inside `RRIgnore`.
  final bool ignore;

  /// The options of the `RRWebView` around it: the host records the pages of the web view in
  /// it.
  final WebViewOptions? web;

  /// What crosses to the host. The box is left out where the host finds the view by its ID.
  Map<String, Object?> toMap({required bool withBox}) => <String, Object?>{
    'id': id,
    'view': viewId,
    if (withBox)
      'box': <double>[
        round1(box.left),
        round1(box.top),
        round1(box.width),
        round1(box.height),
      ],
    'mask': mask,
    'ignore': ignore,
    if (web case final WebViewOptions options)
      'web': webViewOptionsMap(options),
  };
}

/// The options of a recorded web view, as the host takes them.
Map<String, Object?> webViewOptionsMap(WebViewOptions options) =>
    <String, Object?>{
      'allowedOrigins': options.allowedOrigins,
      'scriptUrl': options.scriptUrl,
      'scriptIntegrity': options.scriptIntegrity,
      'keepDataUrls': options.keepDataUrls,
    };

/// What is kept of a progress indicator between readings (feature spec 011, rule 45).
class _Still {
  _Still(this.children, this.value, this.size, this.firstAt);

  List<Wireframe> children;
  Object? value;
  ui.Size size;
  final int firstAt;
  bool second = false;
}

/// The render object being painted, and what its painting has given so far.
class _Frame {
  _Frame(this.object, this.at, this.size, this.parent) : inner = at;

  final RenderObject object;
  final _Frame? parent;

  /// Where the box is in the root.
  final Affine at;
  final ui.Size size;

  /// The space its children are placed in. It differs from [at] for a box with a transform and
  /// for one that scrolls.
  Affine inner;
  Affine? _inverse;
  bool _inverted = false;

  /// From the root's space into the box's. Null for a box that is flattened to nothing.
  Affine? get inverse {
    if (!_inverted) {
      _inverse = at.inverse;
      _inverted = true;
    }
    return _inverse;
  }

  /// The canvas's transform when the frame was opened, and where it was painted on the canvas.
  Affine? opened;
  double dx = 0;
  double dy = 0;

  /// Names the part of [object] this frame stands for, when it is not the object itself.
  Object? slot;
  String type = WireframeType.view;

  /// True when the frame is a wireframe whatever it shows.
  bool force = false;
  Map<String, Object?>? style;
  Map<String, Object?>? props;
  String? identifier;
  final List<Wireframe> children = <Wireframe>[];
  List<DrawOp>? behind;
  List<DrawOp>? over;

  /// A wireframe that goes over everything else the frame holds.
  Wireframe? last;

  /// Its own drawing held something that is not recorded: text, or too long a path.
  bool lost = false;

  /// Its own drawing held a picture.
  bool picture = false;

  /// What it draws itself is not recorded.
  bool muted = false;

  /// The clips it asks for are already on its wireframe.
  bool ownClip = false;
  bool turned = false;
  bool scrolls = false;
  ui.Size? content;
  double opacity = 1;
  double? blur;
  double? backdrop;
  String? native;

  /// How many times it has painted a child, or pushed a clip.
  int painted = 0;
  int clips = 0;

  /// How many drawings it has made between two of its children.
  int between = 0;

  /// What is in [over] stays over every child: the sides of a decoration.
  bool overStays = false;

  /// How many clips the canvas had when the frame was opened: those belong to others.
  int clipBase = 0;

  // What holds for everything inside.
  MaskScope scope = MaskScope.byDefault;
  bool ignore = false;
  String? owner;
  bool inControl = false;

  /// The privacy flags of the identifier that the texts directly inside belong to.
  int flags = 0;

  void draw(DrawOp op) {
    if (painted == 0) {
      (behind ??= <DrawOp>[]).add(op);
    } else {
      (over ??= <DrawOp>[]).add(op);
    }
  }
}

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
  List<NativeView> _natives = <NativeView>[];

  final RecordOptions options;
  final PrivacyRules rules;
  final IdRegistry ids;
  final IconFonts icons;
  final WidgetScan scan = WidgetScan();
  final TextReader texts = TextReader();

  final Expando<int> _seen = Expando<int>('rrmobile seen');

  /// Password fields that an `RRUnmask` may show, by the first render object under the marker.
  final Map<RenderObject, Wireframe> _offered = <RenderObject, Wireframe>{};
  final Expando<_Still> _stills = Expando<_Still>('rrmobile still');
  int _stamp = 0;
  bool _waiting = false;
  int _objects = 0;
  int _now = 0;
  double _density = 1;

  /// Reads the screen under [view]. [rootElement] is the root of the app's widgets, and [now]
  /// the time in milliseconds.
  Reading read(RenderView view, Element? rootElement, int now) {
    _stamp++;
    _offered.clear();
    _waiting = false;
    _objects = 0;
    _now = now;
    _density = view.flutterView.devicePixelRatio;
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
    final _Frame frame = _Frame(view, Affine.identity, size, null)
      ..force = true;
    final _Canvas canvas = _Canvas(this, ui.Offset.zero & size);
    final _Context context = _Context(this, canvas, frame);
    canvas.context = context;
    final RenderBox? child = view.child;
    if (child != null) {
      context.paintChild(child, ui.Offset.zero);
    }
    final List<Wireframe> made = <Wireframe>[];
    context.close(frame, made);
    place(made, Affine.identity);
    root.children = made;
    final List<NativeView> natives = _natives;
    _natives = <NativeView>[];
    return Reading(root, _waiting, _objects, natives);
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

/// The `PaintingContext` render objects paint into. It keeps what they ask for as wireframes
/// and makes no layer that reaches the engine (feature spec 011, rules 1 and 2).
class _Context extends ClipContext implements PaintingContext {
  _Context(this.reader, this._canvas, this.frame);

  final ScreenReader reader;
  final _Canvas _canvas;
  _Frame frame;

  @override
  ui.Canvas get canvas => _canvas;

  @override
  ui.Rect get estimatedBounds => _canvas.view;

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

  Wireframe _wire(int id, String type, Affine at, ui.Size size) =>
      Wireframe(id, type, 0, 0, round1(size.width), round1(size.height))
        ..at = at;

  @override
  void paintChild(RenderObject child, ui.Offset offset) {
    final List<Wireframe> into = frame.children;
    final int from = into.length;
    _paintOne(child, offset);
    if (reader._offered.isEmpty) {
      return;
    }
    // The first render object under an `RRUnmask` that holds one password field: the marker
    // shows the password only when the field is alone in it (specs/platforms/flutter.md,
    // Markers, rule 6).
    final Wireframe? field = reader._offered.remove(child);
    if (field != null && _alone(into, from, field) == true) {
      field.mask = MaskScope.never;
    }
  }

  /// Whether [field] is the only content among [list] from [from] on: true when it is there
  /// and everything else is a box or a drawing, false when anything else is, and null when
  /// the field is not there. A text, another input, a picture and a placeholder are content.
  static bool? _alone(List<Wireframe> list, int from, Wireframe field) {
    bool? found;
    for (int i = from; i < list.length; i++) {
      final Wireframe wireframe = list[i];
      if (identical(wireframe, field)) {
        found = true;
        continue;
      }
      final bool drawing =
          wireframe.type == WireframeType.image &&
          wireframe.src == null &&
          (wireframe.props?.containsKey('vector') ?? false);
      if (wireframe.type != WireframeType.view && !drawing) {
        return false;
      }
      final List<Wireframe>? children = wireframe.children;
      if (children != null) {
        final bool? inside = _alone(children, 0, field);
        if (inside == false) {
          return false;
        }
        found = inside ?? found;
      }
    }
    return found;
  }

  void _paintOne(RenderObject child, ui.Offset offset) {
    if (child.isRepaintBoundary && offset != ui.Offset.zero) {
      // Flutter paints a repaint boundary into a layer of its own, from zero, and keeps where
      // it is on that layer. The reading hands every `paint` the offset Flutter hands it: a
      // render object that writes the offset into a layer it keeps, as the target and the
      // follower of a `LayerLink` and a shader mask do, then writes what is there already
      // (rule 2).
      final int saves = _canvas.getSaveCount();
      _canvas.save();
      _canvas.translate(offset.dx, offset.dy);
      try {
        paintChild(child, ui.Offset.zero);
      } finally {
        _canvas.restoreToCount(saves);
      }
      return;
    }
    final _Frame parent = frame;
    // A widget that paints its child twice is recorded where it is painted first.
    if (reader._seen[child] == reader._stamp) {
      return;
    }
    reader._seen[child] = reader._stamp;
    reader._objects++;
    ui.Size size;
    double dx = offset.dx;
    double dy = offset.dy;
    if (child is RenderBox) {
      // A box that is not laid out is left out, with what is inside it (rule 7).
      if (!child.hasSize) {
        return;
      }
      size = child.size;
    } else {
      // A sliver has the bounds it paints in (rule 8).
      final ui.Rect bounds = child.paintBounds;
      if (bounds.isFinite) {
        size = bounds.size;
        dx += bounds.left;
        dy += bounds.top;
      } else {
        size = ui.Size.zero;
      }
    }
    if (!size.isFinite) {
      return;
    }
    final Affine opened = _canvas.matrix;
    final Affine at = opened.translated(dx, dy);
    final bool first = parent.painted == 0;
    _settle(parent);
    parent.painted++;
    if (parent.scrolls && first && identical(child.parent, parent.object)) {
      // The content of a scrolling view: everything inside is placed in it (rule 55).
      parent.inner = at;
      parent.content = size;
    }

    final WidgetFacts? facts = reader.scan.of(child);
    final String? identifier = facts?.identifier;
    final int flags = identifier == null ? 0 : reader.rules.flags(identifier);
    if (PrivacyRules.blocks(flags, marker: facts?.block ?? false)) {
      // A blocked widget is a box of its size, and its painting code is not run (rule 59).
      parent.children.add(
        _wire(reader.ids.of(child), WireframeType.placeholder, at, size)
          ..identifier = identifier
          ..put('label', 'blocked'),
      );
      return;
    }
    final bool maskMarker = facts?.mask ?? false;
    final bool unmaskMarker = facts?.unmask ?? false;
    final MaskScope scope = PrivacyRules.scopeOf(
      PrivacyRules.ownScope(
        maskMarker: maskMarker,
        unmaskMarker: unmaskMarker,
        flags: flags,
      ),
      parent.scope,
    );
    final bool ignore =
        parent.ignore ||
        (facts?.ignore ?? false) ||
        flags & PrivacyRules.ignore != 0;
    final String? owner = identifier ?? parent.owner;
    // A text belongs to the identifier of the widget it is alone in.
    final int textFlags = identifier != null
        ? flags
        : (parent.object is RenderObjectWithChildMixin ? parent.flags : 0);

    if (showsNativeView(child) || child is TextureBox) {
      _native(child, parent, facts, at, size, identifier, scope, ignore);
      return;
    }
    if (size.isEmpty &&
        (child is RenderParagraph ||
            child is RenderEditable ||
            child is RenderImage)) {
      return;
    }
    if (child is RenderImage) {
      final Wireframe image =
          _wire(reader.ids.of(child), WireframeType.image, at, size)
            ..identifier = identifier
            ..ownerIdentifier = owner;
      final String? src = facts?.imageUrl ?? _url(facts?.provider);
      if (src != null && src.isNotEmpty) {
        image.src = src;
      }
      final String? fit = _fit(child.fit);
      if (fit != null) {
        image.put('fit', fit);
      }
      final double? shown = child.opacity?.value;
      if (shown != null && shown < 1) {
        if (shown <= 0) {
          return;
        }
        image.putStyle('opacity', tidy2(shown));
      }
      parent.children.add(image);
      return;
    }
    if (child is RenderEditable) {
      final Wireframe input =
          _wire(reader.ids.of(child), WireframeType.input, at, size)
            ..identifier = identifier
            ..ownerIdentifier = owner;
      reader.texts.editable(child, facts?.editable, input);
      input.mask = reader.rules.inputScope(
        kind: input.inputKind,
        password: input.password,
        scope: scope,
        maskMarker: maskMarker,
        unmaskMarker: unmaskMarker,
      );
      input.ignored = ignore;
      parent.children.add(input);
      final RenderObject? within = facts?.unmaskWithin;
      if (within != null && input.password && !maskMarker && !unmaskMarker) {
        // Whether the marker shows the password is known when everything in it is read.
        reader._offered[within] = input;
      }
      return;
    }

    final _Frame next = _Frame(child, at, size, parent)
      ..opened = opened
      ..dx = dx
      ..dy = dy
      ..identifier = identifier
      ..scope = scope
      ..ignore = ignore
      ..owner = owner
      ..flags = textFlags
      ..inControl = parent.inControl
      // A render object with an identifier or a marker is always a wireframe (rule 12).
      ..force =
          identifier != null ||
          maskMarker ||
          unmaskMarker ||
          (facts?.ignore ?? false);

    // A transparency or a blur that the render object keeps in a layer of its own (rule 10).
    if (child.isRepaintBoundary) {
      try {
        final ContainerLayer? layer = child.layer;
        if (layer is OpacityLayer) {
          next.opacity = (layer.alpha ?? 255) / 255;
        } else if (layer is ImageFilterLayer) {
          next.blur = blurOf(layer.imageFilter);
        }
      } catch (_) {
        // No layer to read.
      }
      if (next.opacity <= 0) {
        return;
      }
    }

    if (child is RenderParagraph) {
      _paragraph(child, next, parent, textFlags);
      return;
    }
    final Type type = child.runtimeType;
    if (type == RenderDecoratedBox &&
        _decorated(child as RenderDecoratedBox, next, offset)) {
      return;
    }
    if ((type == RenderPhysicalModel || type == RenderPhysicalShape) &&
        _physical(child as RenderBox, next, offset)) {
      return;
    }

    _Still? still;
    if (!parent.inControl) {
      still = _control(child, next);
      if (still != null && !_due(still, next)) {
        // A progress indicator keeps what it showed while only its animation moves (rule 45).
        final Wireframe kept = _wire(reader.ids.of(child), next.type, at, size)
          ..identifier = identifier
          ..props = next.props
          ..children = still.children.isEmpty ? null : still.children;
        _look(kept, next);
        parent.children.add(kept);
        return;
      }
    }
    if (child is RenderAbstractViewport) {
      // A view that scrolls is always a wireframe, and cuts what is inside it (rules 12, 55
      // and 56).
      next.force = true;
      next.ownClip = true;
      (next.style ??= <String, Object?>{})['clip'] = true;
      next.scrolls =
          child is! RenderViewportBase &&
          child is RenderObjectWithChildMixin<RenderBox>;
    }
    if (child is RenderAnnotatedRegion<Object>) {
      // It shows nothing itself, and its painting code makes a new layer each time and keeps
      // it in place of the one in the app's layers. What is inside it is painted without it.
      next.clipBase = _canvas.clipCount;
      _inside(child.child, next, offset);
    } else {
      _paint(child, next, offset);
    }
    final List<Wireframe> made = <Wireframe>[];
    close(next, made);
    if (still != null && made.length == 1) {
      still.children = made.first.children ?? <Wireframe>[];
    }
    parent.children.addAll(made);
  }

  /// Runs the painting code of [child] in [next]. Code that throws leaves the render object
  /// with what it had painted, and the reading goes on (rule 5).
  void _paint(RenderObject child, _Frame next, ui.Offset offset) {
    final _Frame before = frame;
    final int saves = _canvas.getSaveCount();
    frame = next;
    next.clipBase = _canvas.clipCount;
    try {
      child.paint(this, offset);
    } catch (_) {
      // Left out, and no failed reading.
    }
    _canvas.restoreToCount(saves);
    frame = before;
  }

  /// Paints the one child of a render object whose own look was read from its properties.
  void _inside(RenderObject? child, _Frame next, ui.Offset offset) {
    if (child == null) {
      return;
    }
    final _Frame before = frame;
    frame = next;
    try {
      paintChild(child, offset);
    } finally {
      frame = before;
    }
  }

  void _native(
    RenderObject child,
    _Frame parent,
    WidgetFacts? facts,
    Affine at,
    ui.Size size,
    String? identifier,
    MaskScope scope,
    bool ignore,
  ) {
    final int? viewId = nativeViewId(child);
    if (reader.host && viewId != null && child is RenderBox && child.hasSize) {
      // The host reads the native view by its own rules, and puts what it finds inside this
      // wireframe. A web view inside `RRWebView` is a `web`, whose pages the host records
      // (feature spec 012, rules 31, 33 and 41).
      final WebViewOptions? web = facts?.web;
      final Wireframe native =
          _wire(
              reader.ids.of(child),
              // On the web a web view is a frame of the page, which rrweb records by its own
              // rules (specs/feature-specs/016-flutter-on-the-web.md, rule 18).
              web != null && !kIsWeb ? WireframeType.web : WireframeType.view,
              at,
              size,
            )
            ..identifier = identifier
            ..nativeViewId = viewId
            ..web = web;
      parent.children.add(native);
      reader._natives.add(
        NativeView(
          id: native.id,
          viewId: viewId,
          box: child.localToGlobal(ui.Offset.zero) & child.size,
          mask: switch (scope) {
            MaskScope.always => true,
            MaskScope.never => false,
            _ => null,
          },
          ignore: ignore,
          web: web,
        ),
      );
      return;
    }
    final Wireframe native = _wire(
      reader.ids.of(child),
      WireframeType.placeholder,
      at,
      size,
    )..identifier = identifier;
    if (child is TextureBox) {
      native.put('label', 'video');
    } else {
      native.put('label', facts?.web != null ? 'web' : 'native');
      native.web = facts?.web;
      native.nativeViewId = viewId;
    }
    parent.children.add(native);
  }

  /// The address of a picture, where its provider gives one (rule 47).
  static String? _url(ImageProvider? provider) {
    ImageProvider? inner = provider;
    for (int i = 0; i < 4 && inner is ResizeImage; i++) {
      inner = inner.imageProvider;
    }
    if (inner == null) {
      return null;
    }
    if (inner is NetworkImage) {
      return inner.url;
    }
    try {
      final dynamic other = inner;
      // ignore: avoid_dynamic_calls
      final Object? url = other.url;
      return url is String ? url : null;
    } catch (_) {
      return null;
    }
  }

  /// How a picture fills its box (specs/platforms/flutter.md, Images and icons, rule 1). Null
  /// is `contain`.
  static String? _fit(BoxFit? fit) {
    switch (fit) {
      case BoxFit.cover:
      case BoxFit.fitWidth:
      case BoxFit.fitHeight:
        return 'cover';
      case BoxFit.fill:
        return 'fill';
      case BoxFit.contain:
      case BoxFit.none:
      case BoxFit.scaleDown:
      case null:
        return null;
    }
  }

  void _paragraph(
    RenderParagraph paragraph,
    _Frame next,
    _Frame parent,
    int textFlags,
  ) {
    final ParagraphReading reading;
    try {
      reading = reader.texts.read(paragraph);
    } catch (_) {
      // A paragraph that cannot be asked now is left out of this reading.
      return;
    }
    final IconText? icon = reading.icon;
    if (icon != null) {
      // An icon of an icon font is a picture, not a text (rule 32). Masking does not change it.
      final Wireframe image = _wire(
        reader.ids.of(paragraph),
        WireframeType.image,
        next.at,
        next.size,
      )..identifier = next.identifier;
      final IconPicture picture = reader.icons.picture(
        icon,
        next.size,
        pixelsAllowed: next.scope != MaskScope.always,
        inlineIconSize: reader.options.inlineIconSize,
        density: reader._density,
      );
      if (picture.waiting) {
        reader._waiting = true;
      }
      if (picture.vector != null) {
        image.put('vector', picture.vector);
      } else if (picture.src != null) {
        image.src = picture.src;
      }
      _look(image, next);
      parent.children.add(image);
      return;
    }
    final Wireframe text =
        _wire(reader.ids.of(paragraph), WireframeType.text, next.at, next.size)
          ..identifier = next.identifier
          ..ownerIdentifier = next.owner
          ..text = reading.text
          ..lineBreaks = reading.lineBreaks
          ..spans = reading.spans
          ..style = Map<String, Object?>.of(reading.style)
          ..mask = PrivacyRules.textScope(next.scope, textFlags);
    _look(text, next);
    if (reading.placeholders.isNotEmpty) {
      // The widgets among the letters, each in the box the paragraph left for it (rule 30).
      final List<InlineBox> boxes = <InlineBox>[];
      final _Frame before = frame;
      RenderBox? child = paragraph.firstChild;
      int index = 0;
      while (child != null && index < reading.placeholders.length) {
        final TextParentData data = child.parentData! as TextParentData;
        final ui.Offset? where = data.offset;
        final List<Wireframe> inside = <Wireframe>[];
        if (where != null && child.hasSize) {
          final Affine origin = next.at.translated(where.dx, where.dy);
          final _Frame box = _Frame(paragraph, origin, child.size, next)
            ..scope = next.scope
            ..ignore = next.ignore
            ..owner = next.owner
            ..inControl = next.inControl;
          frame = box;
          final int saves = _canvas.getSaveCount();
          _canvas.save();
          _canvas.matrix = next.at;
          try {
            paintChild(child, where);
          } catch (_) {
            // Left out.
          }
          _canvas.restoreToCount(saves);
          frame = before;
          inside.addAll(box.children);
          reader.place(inside, origin);
        }
        boxes.add(
          InlineBox(
            offset: reading.offsets[index],
            width: round1(child.hasSize ? child.size.width : 0),
            height: round1(child.hasSize ? child.size.height : 0),
            verticalAlign: TextReader.verticalAlign(
              reading.placeholders[index],
            ),
            children: inside,
          ),
        );
        index++;
        child = paragraph.childAfter(child);
      }
      text.inline = boxes;
    }
    parent.children.add(text);
  }

  /// A box with one of Flutter's two decorations, read from the decoration (rules 20 to 24).
  /// False for any other decoration, which is recorded by what it draws.
  bool _decorated(RenderDecoratedBox box, _Frame next, ui.Offset offset) {
    final BoxLook? look = BoxReader.decoration(
      box.decoration,
      next.size,
      box.configuration.textDirection,
    );
    if (look == null) {
      return false;
    }
    final _Frame parent = next.parent!;
    Wireframe? picture;
    final DecorationImage? image = look.image;
    if (image != null) {
      // A picture in a decoration is an image in the box (rule 23).
      picture = _wire(
        reader.ids.part(box, 'image'),
        WireframeType.image,
        next.at,
        next.size,
      )..ownerIdentifier = next.owner;
      final String? src = _url(image.image);
      if (src != null && src.isNotEmpty) {
        picture.src = src;
      }
      final String? fit = _fit(image.fit);
      if (fit != null) {
        picture.put('fit', fit);
      }
    }
    final List<DrawOp>? sides = look.sides;
    if (box.position == DecorationPosition.foreground) {
      // A decoration in front is a view over the children (rule 24).
      if (look.style.isNotEmpty || picture != null || sides != null) {
        final Wireframe front = _wire(
          reader.ids.part(box, 'front'),
          WireframeType.view,
          next.at,
          next.size,
        )..style = look.style.isEmpty ? null : look.style;
        final List<Wireframe> inside = <Wireframe>[
          ?picture,
          if (sides != null) ...?_drawing(next, sides, 'sides'),
        ];
        reader.place(inside, next.at);
        front.children = inside.isEmpty ? null : inside;
        next.last = front;
      }
    } else {
      if (look.style.isNotEmpty) {
        next.style = look.style;
      }
      if (picture != null) {
        next.children.add(picture);
        next.force = true;
      }
      if (sides != null) {
        next.over = sides;
        next.overStays = true;
        next.painted = 1;
      }
    }
    _inside(box.child, next, offset);
    close(next, parent.children);
    return true;
  }

  /// A box with a color, a shape and a height above what is behind it, read from its
  /// properties (rule 9).
  bool _physical(RenderBox box, _Frame next, ui.Offset offset) {
    final Map<String, Object?> style = <String, Object?>{};
    ui.Color color;
    double elevation;
    ui.Color shadow;
    Clip clip;
    RenderBox? child;
    if (box is RenderPhysicalModel) {
      color = box.color;
      elevation = box.elevation;
      shadow = box.shadowColor;
      clip = box.clipBehavior;
      child = box.child;
      if (box.shape == BoxShape.circle) {
        style['borderRadius'] = tidy(next.size.shortestSide / 2);
      } else {
        final BorderRadius? radius = box.borderRadius;
        if (radius != null) {
          final Object? value = radiusOfRRect(
            radius.toRRect(ui.Offset.zero & next.size).scaleRadii(),
          );
          if (value != null) {
            style['borderRadius'] = value;
          }
        }
      }
    } else if (box is RenderPhysicalShape) {
      color = box.color;
      elevation = box.elevation;
      shadow = box.shadowColor;
      clip = box.clipBehavior;
      child = box.child;
      final CustomClipper<ui.Path>? clipper = box.clipper;
      Map<String, Object?>? known;
      if (clipper is ShapeBorderClipper) {
        known = BoxReader.shapeStyle(
          clipper.shape,
          next.size,
          clipper.textDirection,
        );
        // The border of the shape is drawn by another render object, which records it.
        known?.remove('borderWidth');
        known?.remove('borderColor');
      }
      if (known != null) {
        style.addAll(known);
      } else if (clipper != null) {
        try {
          final ui.Path path = clipper.getClip(next.size);
          final Object? value = radiusOfPath(path, ui.Offset.zero & next.size);
          if (value != null) {
            style['borderRadius'] = value;
          }
        } catch (_) {
          // A shape that cannot be asked is recorded as its box.
        }
      }
    } else {
      return false;
    }
    if (!isClear(color)) {
      style['backgroundColor'] = colorText(color);
    }
    if (elevation > 0 && !isClear(shadow)) {
      style['elevation'] = tidy(elevation);
    }
    if (clip != Clip.none) {
      style['clip'] = true;
      next.ownClip = true;
    }
    if (style.isNotEmpty) {
      next.style = style;
    }
    _inside(child, next, offset);
    close(next, next.parent!.children);
    return true;
  }

  /// Makes [next] a control when its render object tells accessibility it is one (rules 41 to
  /// 44; specs/platforms/flutter.md, Controls). Gives back what is kept of a progress
  /// indicator.
  _Still? _control(RenderObject child, _Frame next) {
    final SemanticsConfiguration config = SemanticsConfiguration();
    try {
      child.describeSemanticsConfiguration(config);
    } catch (_) {
      return null;
    }
    if (!config.hasBeenAnnotated) {
      return null;
    }
    final Map<String, Object?> props = <String, Object?>{};
    String? type;
    if (config.isChecked != null) {
      type = config.isInMutuallyExclusiveGroup
          ? WireframeType.radio
          : WireframeType.checkbox;
      // A state that is neither on nor off is recorded as off.
      props['checked'] =
          config.isChecked == true && config.isCheckStateMixed != true;
    } else if (config.isToggled != null) {
      type = WireframeType.toggle;
      props['checked'] = config.isToggled == true;
    } else if (config.isSlider) {
      type = WireframeType.slider;
      final double? value = _part(config.value) ?? _own(child);
      if (value != null) {
        props['value'] = tidy2(value);
        props['min'] = 0;
        props['max'] = 1;
      }
    } else if (config.role == SemanticsRole.progressBar ||
        config.role == SemanticsRole.loadingSpinner) {
      type = WireframeType.progress;
      final double? value =
          _part(config.value) ??
          _between(config.value, config.minValue, config.maxValue);
      if (value != null && config.role == SemanticsRole.progressBar) {
        props['value'] = tidy2(value);
      }
      final double longer = next.size.longestSide;
      props['shape'] =
          longer > 0 &&
              (next.size.width - next.size.height).abs() <= longer * 0.25
          ? 'circular'
          : 'linear';
    }
    if (type == null) {
      return null;
    }
    if (config.isEnabled == false) {
      props['disabled'] = true;
    }
    next.type = type;
    next.props = props;
    next.force = true;
    next.inControl = true;
    if (type != WireframeType.progress) {
      return null;
    }
    final Object? value = props['value'];
    final _Still? still = reader._stills[child];
    if (still == null || still.value != value || still.size != next.size) {
      return reader._stills[child] = _Still(
        <Wireframe>[],
        value,
        next.size,
        reader._now,
      );
    }
    return still;
  }

  /// Whether a progress indicator is read again now: when it appears, and once more a second
  /// later.
  bool _due(_Still still, _Frame next) {
    if (still.firstAt == reader._now && still.children.isEmpty) {
      return true;
    }
    if (!still.second && reader._now - still.firstAt >= 1000) {
      still.second = true;
      return true;
    }
    return still.children.isEmpty && !still.second;
  }

  /// A part from 0 to 1 that a control says as a text, such as `50%`.
  static double? _part(String text) {
    final RegExpMatch? match = RegExp(
      r'^\s*(\d+(?:[.,]\d+)?)\s*%\s*$',
    ).firstMatch(text);
    if (match == null) {
      return null;
    }
    final double? percent = double.tryParse(
      match.group(1)!.replaceAll(',', '.'),
    );
    return percent == null ? null : (percent / 100).clamp(0, 1).toDouble();
  }

  /// A part from 0 to 1 that a control says as a number between two others.
  static double? _between(String value, String? least, String? most) {
    final double? number = double.tryParse(value.trim());
    final double? low = least == null ? null : double.tryParse(least.trim());
    final double? high = most == null ? null : double.tryParse(most.trim());
    if (number == null || low == null || high == null || high <= low) {
      return null;
    }
    return ((number - low) / (high - low)).clamp(0, 1).toDouble();
  }

  /// The value of a slider that keeps it as a part from 0 to 1, where it tells accessibility
  /// something else.
  static double? _own(RenderObject child) {
    try {
      final dynamic slider = child;
      // ignore: avoid_dynamic_calls
      final Object? value = slider.value;
      return value is double && value >= 0 && value <= 1 ? value : null;
    } catch (_) {
      return null;
    }
  }

  /// Writes what a frame's layers and pushes said about its look onto [wireframe].
  void _look(Wireframe wireframe, _Frame f) {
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
  List<Wireframe>? _drawing(
    _Frame f,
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
          _wire(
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
        : buildDrawing(ops, f.size, inverse);
    if (drawing == null) {
      f.lost = true;
      return null;
    }
    return <Wireframe>[
      _wire(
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
  void _settle(_Frame f) {
    final List<DrawOp>? ops = f.over;
    if (ops == null || ops.isEmpty || f.overStays) {
      return;
    }
    f.over = null;
    final List<Wireframe>? made = _drawing(f, ops, ('between', f.between++));
    if (made != null) {
      f.children.addAll(made);
    }
  }

  /// Ends a frame: decides whether its render object is a wireframe, and adds what it made to
  /// [into] (rules 8 to 13).
  void close(_Frame f, List<Wireframe> into) {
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
    final List<Wireframe>? back = _drawing(f, behind, 0, own: one);
    final List<Wireframe>? front = _drawing(f, f.over, 1, own: one);
    final Wireframe? last = f.last;
    final String? native = f.native;
    if (!real) {
      if (alone && back == null && front == null) {
        // Nothing of what it drew can be recorded.
        if (native != null) {
          into.add(
            _wire(_id(f), WireframeType.placeholder, f.at, f.size)
              ..put('label', native),
          );
        } else if (f.picture) {
          into.add(_wire(_id(f), WireframeType.image, f.at, f.size));
        } else if (f.lost) {
          into.add(
            _wire(_id(f), WireframeType.placeholder, f.at, f.size)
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
    final Wireframe wireframe = _wire(_id(f), type, f.at, f.size)
      ..identifier = f.identifier
      ..style = style
      ..props = props;
    _look(wireframe, f);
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
    if (WireframeType.isControl(type)) {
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

  int _id(_Frame f) => f.slot == null
      ? reader.ids.of(f.object)
      : reader.ids.part(f.object, f.slot!);

  static bool _covers(ui.Rect rect, ui.Size size) =>
      rect.left.abs() <= 0.5 &&
      rect.top.abs() <= 0.5 &&
      (rect.right - size.width).abs() <= 0.5 &&
      (rect.bottom - size.height).abs() <= 0.5;

  /// Paints what a render object cuts, in a view of the cut's shape (rule 10).
  void _clipped(
    ui.Offset offset,
    ui.Rect rect,
    Object? radius,
    PaintingContextCallback painter,
  ) {
    final _Frame f = frame;
    if (f.ownClip || !rect.isFinite) {
      painter(this, offset);
      return;
    }
    if (rect.isEmpty) {
      return;
    }
    _settle(f);
    final Affine at = _canvas.matrix.translated(
      offset.dx + rect.left,
      offset.dy + rect.top,
    );
    final _Frame cut = _Frame(f.object, at, rect.size, f)
      ..slot = (f.slot, 'clip', f.clips++)
      ..force = true
      ..style = <String, Object?>{'clip': true, 'borderRadius': ?radius}
      ..scope = f.scope
      ..ignore = f.ignore
      ..owner = f.owner
      ..flags = f.flags
      ..inControl = f.inControl
      ..clipBase = _canvas.clipCount;
    final int saves = _canvas.getSaveCount();
    frame = cut;
    try {
      painter(this, offset);
    } finally {
      _canvas.restoreToCount(saves);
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
      final ui.RRect round = _canvas.rounded(clipRSuperellipse);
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
      final int saves = _canvas.getSaveCount();
      _canvas.save();
      _canvas.translate(offset.dx, offset.dy);
      try {
        painter(this, ui.Offset.zero);
      } finally {
        _canvas.restoreToCount(saves);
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
    final _Frame f = frame;
    final Affine before = _canvas.matrix;
    final int saves = _canvas.getSaveCount();
    _canvas.save();
    _canvas.matrix = before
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
      f.inner = _canvas.matrix.translated(f.dx, f.dy);
    }
    try {
      painter(this, offset);
    } finally {
      _canvas.restoreToCount(saves);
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
    final _Frame f = frame;
    final int saves = _canvas.getSaveCount();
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
        _canvas.save();
        _canvas.matrix = f.at.after(Affine.fromMatrix4(last.storage));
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
        _canvas.save();
        _canvas.translate(childLayer.offset.dx, childLayer.offset.dy);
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
            _canvas.save();
            _canvas.matrix = _canvas.matrix
                .translated(moved.dx, moved.dy)
                .after(Affine.fromMatrix4(transform.storage));
          }
        } else if (moved != ui.Offset.zero) {
          _canvas.save();
          _canvas.translate(moved.dx, moved.dy);
        }
      }
      painter(this, offset);
    } finally {
      _canvas.restoreToCount(saves);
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

/// One state of the canvas: what `save` keeps and `restore` brings back.
class _State {
  _State(this.matrix, this.alpha, this.clips);

  Affine matrix;

  /// The transparency of the layers the drawing code opened (rule 54).
  double alpha;
  List<ClipShape> clips;
}

/// The `Canvas` render objects draw on. It writes shapes down as paths and draws nothing
/// (rule 49).
class _Canvas implements ui.Canvas {
  _Canvas(this.reader, this.view);

  final ScreenReader reader;

  /// The app's view, in the root's space.
  final ui.Rect view;
  late _Context context;
  final List<_State> _saved = <_State>[];
  _State _state = _State(Affine.identity, 1, const <ClipShape>[]);

  Affine get matrix => _state.matrix;

  set matrix(Affine value) => _state.matrix = value;

  int get clipCount => _state.clips.length;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  int getSaveCount() => _saved.length + 1;

  @override
  void save() {
    _saved.add(_state);
    _state = _State(_state.matrix, _state.alpha, _state.clips);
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
  List<ClipShape> _clipsOf(_Frame f) {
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

  /// Writes one shape down for the render object that is painting.
  void _shape(
    ui.Paint paint,
    bool Function(PathWriter writer) write, {
    bool line = false,
    bool evenOdd = false,
    ui.Rect? plain,
    Object? Function(double scale)? radius,
    double? ring,
  }) {
    final _Frame f = context.frame;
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
    final double alpha = _state.alpha;
    if (isClear(color, alpha)) {
      return;
    }
    final Affine? inverse = f.inverse;
    if (inverse == null) {
      return;
    }
    final Affine to = inverse.after(_state.matrix);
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
        ? math.max(paint.strokeWidth, 1 / reader._density) * scale
        : 0;
    final List<ClipShape> clips = _clipsOf(f);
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

  static Object? Function(double scale) _radii(ui.RRect r, [double grow = 0]) =>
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
    final _Frame f = context.frame;
    final Affine? inverse = _state.matrix.inverse;
    if (inverse == null) {
      return;
    }
    final ui.Rect box = inverse.after(f.at).bounds(ui.Offset.zero & f.size);
    final ui.Paint fill = ui.Paint()
      ..color = paint.color
      ..blendMode = paint.blendMode
      ..shader = paint.shader;
    _shape(fill, (PathWriter writer) {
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
    _shape(paint, (PathWriter writer) {
      writer.rect(rect);
      return true;
    }, plain: rect);
  }

  @override
  void drawRRect(ui.RRect rrect, ui.Paint paint) {
    final bool stroke = paint.style == ui.PaintingStyle.stroke;
    _shape(
      paint,
      (PathWriter writer) {
        writer.rrect(rrect);
        return true;
      },
      plain: rrect.outerRect,
      radius: _radii(rrect.scaleRadii(), stroke ? paint.strokeWidth / 2 : 0),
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
    _shape(
      paint,
      (PathWriter writer) {
        writer.rrect(outer);
        writer.rrect(inner);
        return true;
      },
      evenOdd: true,
      plain: same ? outer.outerRect : null,
      radius: same ? _radii(outer.scaleRadii()) : null,
      ring: same ? left : null,
    );
  }

  @override
  void drawOval(ui.Rect rect, ui.Paint paint) {
    final bool round = (rect.width - rect.height).abs() < 0.01;
    _shape(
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
    _shape(paint, (PathWriter writer) {
      writer.arc(rect, startAngle, sweepAngle, fromCenter: useCenter);
      return true;
    });
  }

  @override
  void drawLine(ui.Offset p1, ui.Offset p2, ui.Paint paint) {
    _shape(paint, (PathWriter writer) {
      writer.moveTo(p1.dx, p1.dy);
      writer.lineTo(p2.dx, p2.dy);
      return true;
    }, line: true);
  }

  @override
  void drawPath(ui.Path path, ui.Paint paint) {
    _shape(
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
    _shape(paint, (PathWriter writer) {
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
    final _Frame f = context.frame;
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
    final _Frame f = context.frame;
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
