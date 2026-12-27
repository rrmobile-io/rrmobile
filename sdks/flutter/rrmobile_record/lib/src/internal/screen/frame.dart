import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../drawing/drawing.dart';
import '../tree/wireframe.dart';

/// What is kept of a progress indicator between readings (feature spec 011, rule 45).
class Still {
  Still(this.children, this.value, this.size, this.firstAt);

  List<Wireframe> children;
  Object? value;
  ui.Size size;
  final int firstAt;
  bool second = false;
}

/// The render object being painted, and what its painting has given so far.
class Frame {
  Frame(this.object, this.at, this.size, this.parent) : inner = at;

  final RenderObject object;
  final Frame? parent;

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

  /// An ignored input that is no control by itself, with all it holds: a text field with its
  /// hint and its counter, or a range slider.
  bool wholeInput = false;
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
