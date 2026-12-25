import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'internal/guest/guest.dart';
import 'internal/screen/widget_scan.dart' show markerChanges, nativeViewId;
import 'options.dart';

/// A widget that tells the recorder something about its child and shows nothing itself. It adds
/// no render object, so it changes neither layout nor painting, and it may wrap a sliver.
///
/// What it says holds for the first thing its child paints, and everything inside that.
abstract class RRMarker extends StatelessWidget {
  const RRMarker({super.key, this.enabled = true, required this.child});

  /// False makes the marker do nothing, so an app can turn it off without changing its tree.
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;

  @override
  StatelessElement createElement() => _MarkerElement(this);
}

/// Counts when the app turns its marker on or off, or gives it another identifier.
class _MarkerElement extends StatelessElement {
  _MarkerElement(RRMarker super.widget);

  @override
  void update(StatelessWidget newWidget) {
    final RRMarker before = widget as RRMarker;
    final RRMarker after = newWidget as RRMarker;
    if (before.enabled != after.enabled ||
        (before is RRIdentifier &&
            after is RRIdentifier &&
            before.identifier != after.identifier)) {
      markerChanges++;
    }
    super.update(newWidget);
  }
}

/// Blocks its child: the recording holds a box of its size and nothing of what it shows. Its
/// painting code is not run.
class RRBlock extends RRMarker {
  const RRBlock({super.key, super.enabled, required super.child});
}

/// Keeps the changes of the inputs and controls inside it out of the recording.
class RRIgnore extends RRMarker {
  const RRIgnore({super.key, super.enabled, required super.child});
}

/// Masks every text and typed value inside it.
class RRMask extends RRMarker {
  const RRMask({super.key, super.enabled, required super.child});
}

/// Records the texts and typed values inside it as they are. A password is still masked,
/// unless its field is alone in the marker: nothing else inside it is a text, another input
/// or a picture.
class RRUnmask extends RRMarker {
  const RRUnmask({super.key, super.enabled, required super.child});
}

/// Gives its child an identifier, for the selectors of the options and for the people who read
/// a recording. It wins over a `Semantics` identifier and over a string `Key`.
class RRIdentifier extends RRMarker {
  const RRIdentifier({
    super.key,
    super.enabled,
    required this.identifier,
    required super.child,
  });

  final String identifier;
}

/// Gives the first image inside it an address, where the recorder cannot read one.
class RRImageUrl extends RRMarker {
  const RRImageUrl({
    super.key,
    super.enabled,
    required this.url,
    required super.child,
  });

  final String url;
}

/// Marks the web view its child shows as one whose pages are recorded, on Android and iOS.
///
/// A page is recorded from its start when it starts to load after the native SDK has the web
/// view. [onReady] says when that is: load the first page in it.
class RRWebView extends RRMarker {
  const RRWebView({
    super.key,
    super.enabled,
    required this.options,
    this.onReady,
    required super.child,
  });

  final WebViewOptions options;

  /// Called once, when the first page may be loaded: the native SDK has the web view, or there
  /// is nothing to wait for. That is the case on a platform with no native SDK, while the app
  /// has not attached to it, and when no web view shows up within two seconds.
  final VoidCallback? onReady;

  @override
  StatelessElement createElement() => _WebViewElement(this);
}

/// Tells the native SDK of the web view as soon as Flutter has made it, with or without a
/// recording, and calls `onReady` (feature spec 012, rules 52 and 54).
class _WebViewElement extends _MarkerElement {
  _WebViewElement(RRWebView super.widget);

  static const Duration _again = Duration(milliseconds: 50);
  static const int _tries = 40;

  Timer? _timer;
  int _left = _tries;
  int? _told;
  bool _done = false;

  @override
  void mount(Element? parent, Object? slot) {
    super.mount(parent, slot);
    // After the frame that builds the child: a callback in the middle of a build could not
    // change a state.
    SchedulerBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void unmount() {
    _timer?.cancel();
    _timer = null;
    final int? told = _told;
    if (told != null) {
      Guest.instance.webViewGone(told);
    }
    super.unmount();
  }

  void _look() {
    if (!mounted || _done) {
      return;
    }
    final RRWebView marker = widget as RRWebView;
    if (!marker.enabled || !Guest.instance.joined || _blocked()) {
      _ready();
      return;
    }
    final RenderBox? native = _native(this);
    if (native == null || !native.hasSize) {
      // Flutter makes the native view a moment after the widget.
      if (_left-- <= 0) {
        _ready();
      } else {
        _timer = Timer(_again, _look);
      }
      return;
    }
    final int id = nativeViewId(native)!;
    _told = id;
    Guest.instance
        .webView(
          id,
          native.localToGlobal(Offset.zero) & native.size,
          marker.options,
        )
        .whenComplete(_ready);
  }

  /// True inside `RRBlock`: the web view is not recorded, so the native SDK is not told of it.
  bool _blocked() {
    bool blocked = false;
    visitAncestorElements((Element ancestor) {
      final Widget widget = ancestor.widget;
      blocked = widget is RRBlock && widget.enabled;
      return !blocked;
    });
    return blocked;
  }

  /// The first native view inside, as the recorder finds it.
  static RenderBox? _native(Element element) {
    RenderBox? found;
    void visit(Element child) {
      if (found != null) {
        return;
      }
      final RenderObject? object = child is RenderObjectElement
          ? child.renderObject
          : null;
      if (object is RenderBox && nativeViewId(object) != null) {
        found = object;
        return;
      }
      child.visitChildren(visit);
    }

    element.visitChildren(visit);
    return found;
  }

  void _ready() {
    if (_done || !mounted) {
      return;
    }
    _done = true;
    try {
      (widget as RRWebView).onReady?.call();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'rrmobile_record',
          context: ErrorDescription('while calling RRWebView.onReady'),
        ),
      );
    }
  }
}
