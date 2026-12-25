import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../screen/reading.dart';
import '../screen/widget_scan.dart' show markerChanges;
import 'web_port.dart';

/// The HTML views inside the Flutter screen, while the guest of rrweb reads it: which of them
/// rrweb was told to record, and what the markers around each ask of it.
class HtmlViews {
  HtmlViews({required this._recording, required this._read});

  /// True while the Flutter view's part of a recording runs.
  final bool Function() _recording;

  /// Reads the screen now.
  final void Function() _read;

  /// The HTML views that rrweb was told to record, by Flutter's ID (rule 17).
  final Set<int> _open = <int>{};

  /// The HTML views in the frame Flutter drew before the last.
  Set<int> _shown = const <int>{};
  bool _armed = false;

  /// [markerChanges] at the last reading.
  int _markers = 0;

  /// The IDs of the HTML views in what Flutter last drew. A test gives its own.
  @visibleForTesting
  static Set<int> Function() shownHtml = _shownHtml;

  static Set<int> _shownHtml() {
    final Set<int> ids = <int>{};
    void visit(Layer? layer) {
      if (layer is PlatformViewLayer) {
        ids.add(layer.viewId);
      } else if (layer is ContainerLayer) {
        for (
          Layer? child = layer.firstChild;
          child != null;
          child = child.nextSibling
        ) {
          visit(child);
        }
      }
    }

    for (final RenderView view in RendererBinding.instance.renderViews) {
      // The layers Flutter handed to the engine with the frame.
      // ignore: invalid_use_of_protected_member
      visit(view.layer);
    }
    return ids;
  }

  /// A recording began: every view that Flutter shows is new to it.
  void begin() {
    _shown = const <int>{};
    _arm();
  }

  /// Waits for the end of the next frame Flutter draws, while the screen is read.
  void _arm() {
    if (_armed || !_recording()) {
      return;
    }
    _armed = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _armed = false;
      if (!_recording()) {
        return;
      }
      _arm();
      _frame();
    });
  }

  /// A frame was drawn. When it shows an HTML view that the frame before did not, the screen
  /// is read now, whatever `sampling.mutation` says: Flutter puts the view's element into the
  /// page with this frame and rrweb reads it right after, so what the markers say of it has to
  /// be on it by then (rule 17). So it is when the app turned a marker on or off while an HTML
  /// view is shown: rrweb records what changes in that view without waiting for a reading.
  void _frame() {
    final Set<int> shown = shownHtml();
    final bool fresh = shown.any((int id) => !_shown.contains(id));
    _shown = shown;
    if (shown.isEmpty) {
      // No view that a marker could close. One that is shown later is read in its first frame.
      _markers = markerChanges;
      return;
    }
    if (fresh || _markers != markerChanges) {
      _read();
    }
  }

  /// Says of each HTML view the reading found what the markers around it ask of rrweb, and
  /// takes the word back from a view that Flutter drew and the reading did not find: it is
  /// inside a blocked widget, which the reading does not look into. A view on a screen that
  /// Flutter does not draw now keeps what was said of it.
  void mark(WebPort port, List<NativeView> views) {
    _markers = markerChanges;
    final Set<int> found = <int>{};
    for (final NativeView view in views) {
      found.add(view.viewId);
      _open.add(view.viewId);
      port.markHtml(
        view.viewId,
        open: true,
        mask: view.mask ?? false,
        ignore: view.ignore,
      );
    }
    // This reading has seen every view Flutter draws now.
    final Set<int> shown = shownHtml();
    _shown = shown;
    for (final int id in _open.toList()) {
      if (!found.contains(id) && shown.contains(id)) {
        _close(port, id);
      }
    }
  }

  void _close(WebPort port, int id) {
    _open.remove(id);
    port.markHtml(id, open: false, mask: false, ignore: false);
  }

  /// The recording ended. Nobody reads the markers from here on: rrweb records no HTML view
  /// until somebody does.
  void end(WebPort? port) {
    if (port != null) {
      for (final int id in _open.toList()) {
        _close(port, id);
      }
    }
    _open.clear();
    _shown = const <int>{};
  }
}
