import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';

import '../../options.dart';
import '../drawing/affine.dart';
import '../tree/wireframe.dart';
import 'frame.dart';
import 'reading.dart';
import 'reading_context.dart';
import 'widget_scan.dart';

/// The views that Flutter does not draw itself: native views, and textures such as a video.
extension NativeViews on ReadingContext {
  void readNativeView(
    RenderObject child,
    Frame parent,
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
          wire(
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
      reader.natives.add(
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
    final Wireframe native = wire(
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
}
