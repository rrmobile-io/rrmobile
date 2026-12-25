import 'dart:ui' as ui;

import '../../options.dart';
import '../drawing/affine.dart';
import '../tree/wireframe.dart';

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
