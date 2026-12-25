import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';

import '../../options.dart';
import '../drawing/affine.dart';
import '../tree/ids.dart';
import '../tree/wireframe.dart';
import 'pipeline.dart';

/// A position a moving pointer had, kept until the positions are sent together.
class _Position {
  _Position(this.x, this.y, this.id, this.at, this.pointerId);

  final double x;
  final double y;
  final int id;
  final int at;
  final int pointerId;
}

/// The touches of a recording: which wireframe each is on, and the positions of the pointers
/// that move, which are sent together.
class Touches {
  Touches(this._options, this._pipeline, this._ids);

  final RecordOptions _options;
  final Pipeline _pipeline;
  final IdRegistry _ids;

  /// The last reading, for finding the wireframe under a pointer.
  Wireframe? _root;

  /// The IDs of the last reading's wireframes, collected when a pointer first asks.
  Set<int>? _recorded;
  int? _viewId;

  /// The pointers that are down, by Flutter's number for each, with the number recorded.
  final Map<int, int> _pointers = <int, int>{};
  final Map<int, int> _lastMoveAt = <int, int>{};
  final List<_Position> _positions = <_Position>[];
  int _positionsSince = 0;

  /// What the last reading found, in the view with Flutter's ID [viewId].
  void screenRead(Wireframe root, int viewId) {
    _root = root;
    _recorded = null;
    _viewId = viewId;
  }

  /// A pointer went down, moved, went up or was lost.
  void pointer(PointerEvent event, int now) {
    final double x = round1(event.position.dx);
    final double y = round1(event.position.dy);
    if (event is PointerDownEvent) {
      // The lowest number no pointer on the screen has, so the first finger is 0.
      int number = 0;
      while (_pointers.containsValue(number)) {
        number++;
      }
      _pointers[event.pointer] = number;
      _touch(TouchInteraction.touchStart, event, x, y, number, now);
    } else if (event is PointerMoveEvent) {
      final int? number = _pointers[event.pointer];
      final int? every = _options.sampling.touchMove;
      if (number == null || every == null) {
        return;
      }
      final int? last = _lastMoveAt[event.pointer];
      if (last != null && now - last < every) {
        return;
      }
      _lastMoveAt[event.pointer] = now;
      if (_positions.isEmpty) {
        _positionsSince = now;
      }
      _positions.add(_Position(x, y, _locate(x, y), now, number));
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      final int? number = _pointers.remove(event.pointer);
      _lastMoveAt.remove(event.pointer);
      if (number == null) {
        return;
      }
      // Where the pointer went comes before where it ended.
      flushMoves(now, force: true);
      _touch(
        event is PointerUpEvent
            ? TouchInteraction.touchEnd
            : TouchInteraction.touchCancel,
        event,
        x,
        y,
        number,
        now,
      );
    }
  }

  void _touch(
    TouchInteraction type,
    PointerEvent event,
    double x,
    double y,
    int number,
    int now,
  ) {
    _pipeline.interaction(<String, Object?>{
      'source': Pipeline.sourceInteraction,
      'type': type.number,
      'id': _locate(x, y),
      'x': tidy(x),
      'y': tidy(y),
      'pointerType': _pointerType(event.kind),
      'pointerId': number,
    }, now);
  }

  /// Sends the positions collected so far, when `sampling.touchMoveCallback` has passed or
  /// [force] is set.
  void flushMoves(int now, {required bool force}) {
    if (_positions.isEmpty) {
      return;
    }
    if (!force && now - _positionsSince < _options.sampling.touchMoveCallback) {
      return;
    }
    final List<Object?> positions = <Object?>[
      for (final _Position position in _positions)
        <String, Object?>{
          'x': tidy(position.x),
          'y': tidy(position.y),
          'id': position.id,
          'timeOffset': position.at - now > 0 ? 0 : position.at - now,
          if (position.pointerId != 0) 'pointerId': position.pointerId,
        },
    ];
    _positions.clear();
    _pipeline.interaction(<String, Object?>{
      'source': Pipeline.sourceTouchMove,
      'positions': positions,
    }, now);
  }

  /// The wireframe under a pointer, in the last reading (specs/platforms/flutter.md, Touches):
  /// the frontmost recorded one that Flutter's own hit test finds there, so that what lets
  /// touches through is not it. When that finds none, the frontmost wireframe whose box holds
  /// the point, and then the root.
  int _locate(double x, double y) {
    final Wireframe? root = _root;
    if (root == null) {
      return _ids.rootId;
    }
    final ui.Offset point = ui.Offset(x, y);
    final int? viewId = _viewId;
    if (viewId != null) {
      try {
        final Set<int> recorded = _recorded ??= _collect(root, <int>{});
        final HitTestResult result = HitTestResult();
        RendererBinding.instance.hitTestInView(result, point, viewId);
        for (final HitTestEntry<HitTestTarget> entry in result.path) {
          final int? id = _ids.peek(entry.target);
          if (id != null && id != _ids.rootId && recorded.contains(id)) {
            return id;
          }
        }
      } catch (_) {
        // The boxes of the last reading answer instead.
      }
    }
    return _under(root, point) ?? _ids.rootId;
  }

  static Set<int> _collect(Wireframe wireframe, Set<int> into) {
    into.add(wireframe.id);
    final List<Wireframe>? children = wireframe.children;
    if (children != null) {
      for (final Wireframe child in children) {
        _collect(child, into);
      }
    }
    final List<InlineBox>? inline = wireframe.inline;
    if (inline != null) {
      for (final InlineBox box in inline) {
        for (final Wireframe child in box.children) {
          _collect(child, into);
        }
      }
    }
    return into;
  }

  static int? _under(Wireframe wireframe, ui.Offset point) {
    final ui.Rect? bounds = wireframe.bounds;
    final bool inside = bounds != null && bounds.contains(point);
    if (!inside && (wireframe.clips || bounds == null)) {
      return null;
    }
    final List<Wireframe>? children = wireframe.children;
    if (children != null) {
      for (int i = children.length - 1; i >= 0; i--) {
        final int? found = _under(children[i], point);
        if (found != null) {
          return found;
        }
      }
    }
    return inside && wireframe.type != WireframeType.root ? wireframe.id : null;
  }

  static int _pointerType(PointerDeviceKind kind) {
    switch (kind) {
      case PointerDeviceKind.touch:
      case PointerDeviceKind.unknown:
        return 2;
      case PointerDeviceKind.stylus:
      case PointerDeviceKind.invertedStylus:
        return 1;
      case PointerDeviceKind.mouse:
      case PointerDeviceKind.trackpad:
        return 0;
    }
  }
}
