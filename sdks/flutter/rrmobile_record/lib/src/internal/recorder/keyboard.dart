import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import 'pipeline.dart';

/// Records the keyboard of the phone: whether it is shown, and how high it is.
class Keyboard {
  Keyboard(this._pipeline);

  final Pipeline _pipeline;

  bool? _visible;
  double _height = 0;

  /// Looks at the keyboard after a reading of [view], and records it when it changed.
  void look(RenderView view, int now) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final ui.FlutterView flutterView = view.flutterView;
    final double height = round1(
      flutterView.viewInsets.bottom / flutterView.devicePixelRatio,
    );
    final bool visible = height > 0;
    if (_visible == null && !visible) {
      _visible = false;
      return;
    }
    if (visible == _visible && height == _height) {
      return;
    }
    _visible = visible;
    _height = height;
    _pipeline.extra(Pipeline.eventPlugin, <String, Object?>{
      'plugin': 'rrmobile/keyboard@1',
      'payload': <String, Object?>{'visible': visible, 'height': tidy(height)},
    }, now);
  }
}
