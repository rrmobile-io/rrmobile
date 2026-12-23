import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:flutter/services.dart';

// On the web, the app's own "native" views of PLC-01, PLC-F01 and SDK-F03 are DOM elements: a
// <div> for the label and a <canvas> that draws five circles. They are made here and registered
// with the platform view registry under the same view types the other platforms use.

bool _registered = false;

/// Registers the web's native views, once. The rows call it before they build a view.
void registerNativeViews({
  required String labelType,
  required String circlesType,
  required String Function(int viewId) circlesChannel,
}) {
  if (_registered) {
    return;
  }
  _registered = true;
  ui_web.platformViewRegistry.registerViewFactory(
    labelType,
    (int viewId, {Object? params}) => _label(_map(params)),
  );
  ui_web.platformViewRegistry.registerViewFactory(
    circlesType,
    (int viewId, {Object? params}) =>
        _circles(_map(params), circlesChannel(viewId)),
  );
}

Map<Object?, Object?> _map(Object? params) =>
    params is Map ? params : const <Object?, Object?>{};

JSObject get _document => globalContext['document']! as JSObject;

JSObject _element(String tag) =>
    _document.callMethod<JSObject>('createElement'.toJS, tag.toJS);

void _style(JSObject element, String css) {
  element.callMethod<JSAny?>('setAttribute'.toJS, 'style'.toJS, css.toJS);
}

/// A 32-bit ARGB integer as a CSS color.
String _css(int argb) {
  final a = ((argb >> 24) & 0xFF) / 255;
  return 'rgba(${(argb >> 16) & 0xFF}, ${(argb >> 8) & 0xFF}, ${argb & 0xFF}, $a)';
}

/// The label: a <div> with the text, color and size Flutter sends.
JSObject _label(Map<Object?, Object?> params) {
  final div = _element('div');
  final color = params['textColor'];
  final size = params['fontSize'];
  _style(
    div,
    'width: 100%; height: 100%; display: flex; align-items: center; '
    'font-family: system-ui, sans-serif; '
    'font-size: ${size is num ? size : 16}px; '
    'color: ${color is int ? _css(color) : 'inherit'};',
  );
  div.setProperty('textContent'.toJS, (params['text'] as String? ?? '').toJS);
  return div;
}

/// The circles: a <canvas> that draws five circles and moves their colors one place along on
/// each click. A click is reported as a `shift` call on the view's channel, delivered to the
/// Dart side as if the platform had sent it, because the web has no platform side to send it.
JSObject _circles(Map<Object?, Object?> params, String channel) {
  final colors = <String>[
    for (final color in (params['colors'] as List<Object?>? ?? const []))
      if (color is int) _css(color),
  ];
  final canvas = _element('canvas');
  _style(canvas, 'width: 100%; height: 100%; display: block; cursor: pointer;');
  canvas.setProperty('ariaLabel'.toJS, 'Five circles drawn on a canvas'.toJS);
  var shift = 0;

  void draw() {
    final width = (canvas['clientWidth'] as JSNumber?)?.toDartDouble ?? 0;
    final height = (canvas['clientHeight'] as JSNumber?)?.toDartDouble ?? 0;
    final ratio =
        (globalContext['devicePixelRatio'] as JSNumber?)?.toDartDouble ?? 1;
    canvas['width'] = (width * ratio).round().toJS;
    canvas['height'] = (height * ratio).round().toJS;
    if (colors.isEmpty || width == 0 || height == 0) {
      return;
    }
    final context = canvas.callMethod<JSObject>('getContext'.toJS, '2d'.toJS);
    context.callMethod<JSAny?>('scale'.toJS, ratio.toJS, ratio.toJS);
    const count = 5;
    final step = width / count;
    final radius = (step < height ? step : height) * 0.4;
    for (var index = 0; index < count; index++) {
      context['fillStyle'] = colors[(index + shift) % colors.length].toJS;
      context.callMethod<JSAny?>('beginPath'.toJS);
      context.callMethodVarArgs<JSAny?>('arc'.toJS, <JSAny?>[
        (step * index + step / 2).toJS,
        (height / 2).toJS,
        radius.toJS,
        0.toJS,
        6.283185307179586.toJS,
      ]);
      context.callMethod<JSAny?>('fill'.toJS);
    }
  }

  // The canvas has no size until Flutter puts it in the page, so it draws when it gets one.
  final observerType = globalContext['ResizeObserver']! as JSFunction;
  final observer = observerType.callAsConstructor<JSObject>(
    ((JSAny? entries, JSAny? observer) => draw()).toJS,
  );
  observer.callMethod<JSAny?>('observe'.toJS, canvas);

  canvas.callMethod<JSAny?>(
    'addEventListener'.toJS,
    'click'.toJS,
    ((JSAny? event) {
      shift += 1;
      draw();
      ui.channelBuffers.push(
        channel,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('shift', shift),
        ),
        (_) {},
      );
    }).toJS,
  );
  return canvas;
}
