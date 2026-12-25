import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../options.dart';
import '../../rrmobile.dart' show RRMobile;
import '../drawing/affine.dart';
import '../os/os_io.dart' if (dart.library.js_interop) '../os/os_web.dart';
import '../screen/widget_scan.dart';

/// The `data` of a meta event: the screen's [name], the size of [view], and what the recording is
/// of.

Map<String, Object?> metaEvent(
  RenderView view,
  String name, {
  required WidgetScan scan,
  required RecordOptions options,
}) {
  final String os = _os();
  final String? version = kIsWeb ? null : osVersion();
  // The font the platform draws `sans-serif` with (specs/platforms/flutter.md, Fonts).
  final String? font = switch (os) {
    'android' => 'Roboto',
    'ios' || 'macos' => 'SF Pro',
    'windows' => 'Segoe UI',
    _ => null,
  };
  final List<ui.Locale> locales = view.flutterView.platformDispatcher.locales;
  return <String, Object?>{
    'href': name,
    'width': tidy(view.size.width),
    'height': tidy(view.size.height),
    'rrmobile': <String, Object?>{
      'version': 1,
      'platform': 'flutter',
      'toolkit': scan.toolkit,
      'sdk': RRMobile.version,
      'appVersion': ?options.appVersion,
      'appBuild': ?options.appBuild,
      'os': os,
      'osVersion': ?version,
      'density': tidy2(view.flutterView.devicePixelRatio),
      'layoutDirection': scan.direction == ui.TextDirection.rtl ? 'rtl' : 'ltr',
      if (locales.isNotEmpty) 'locale': locales.first.toLanguageTag(),
      if (font != null) 'fonts': <String, Object?>{'sans-serif': font},
    },
  };
}

String _os() {
  if (kIsWeb) {
    return 'web';
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.macOS:
      return 'macos';
    case TargetPlatform.windows:
      return 'windows';
    case TargetPlatform.linux:
      return 'linux';
    case TargetPlatform.fuchsia:
      return 'fuchsia';
  }
}
