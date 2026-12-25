import 'dart:async';
import 'dart:convert';

import '../../options.dart';
import '../recorder/pipeline.dart';
import '../recorder/recorder.dart';
import '../screen/reading.dart';
import '../tree/changes.dart';
import '../tree/differ.dart';
import '../tree/layers.dart';
import '../tree/wireframe.dart';
import 'web_port.dart';

/// What the guest of rrweb hands over: each layer of the screen whole once, and then only what
/// changed. It keeps the layers, to answer from without a new reading (rule 8).
class LayerHandover {
  LayerHandover(this._portNow, this._report);

  final WebPort? Function() _portNow;
  final void Function(Object error) _report;

  /// How often a layer above an HTML view that waits for its place in the recording is looked
  /// at again (rule 58). rrweb records a new element within the same task or the next.
  static const Duration placeWait = Duration(seconds: 1);

  /// How many looks in a row may find that Flutter does not show the HTML view at all, on a
  /// page that is not hidden, before the screen goes into one frame.
  static const int placeLooks = 5;

  WebPort? get port => _portNow();

  /// The view that is recorded, as the script knows it. Null before the first reading.
  String? get key => _key;

  // What the guest holds of the screen, to answer from without a new reading (rule 8).
  String? _key;
  Map<int, int> _html = const <int, int>{};
  Map<String, Object?> Function()? _meta;
  Layers? _layers;

  Timer? _placing;

  /// The layers above 0 that have no place in the recording yet.
  final Set<int> _waiting = <int>{};
  int _unseen = 0;

  /// True once the screen went into one frame because a layer found no place (rule 58).
  bool _flat = false;

  /// The recording ends: the layers that wait for their place are not looked at again.
  void stopLooking() {
    _placing?.cancel();
    _placing = null;
  }

  /// The view's frame leaves the page, and with it what a replay showed there.
  void removeView(WebPort? port) {
    final String? key = _key;
    if (key != null && port != null) {
      port.removeView(key);
    }
  }

  void clear() {
    _key = null;
    _layers = null;
    _meta = null;
    _html = const <int, int>{};
    _waiting.clear();
    _unseen = 0;
    _flat = false;
  }

  /// Before anything of a reading is handed over: which view was read, which of its wireframes
  /// stand for HTML, and what a meta event would say.
  void before(
    WebPort port,
    int viewId,
    List<NativeView> views,
    Map<String, Object?> Function() meta,
  ) {
    final String key = '$viewId';
    if (key != _key) {
      final String? old = _key;
      if (old != null) {
        port.removeView(old);
      }
      _key = key;
      _layers = null;
      _waiting.clear();
      port.addView(key);
    }
    _meta = meta;
    _html = <int, int>{
      for (final NativeView view in views) view.id: view.viewId,
    };
  }

  Layers _split(Node root) =>
      _flat ? Layers.single(root) : Layers.split(root, _html);

  /// The whole screen: at the start, and when the host or the app asks for it again.
  void tree(Node root) {
    final WebPort? port = this.port;
    final String? key = _key;
    if (port == null || key == null) {
      return;
    }
    final Layers? before = _layers;
    final Layers now = _split(root);
    _layers = now;
    if (before != null) {
      for (final int layer in before.trees.keys) {
        if (!now.trees.containsKey(layer)) {
          _remove(port, key, layer);
        }
      }
    }
    for (final int layer in now.trees.keys) {
      _hand(port, key, now, layer);
    }
  }

  /// A reading after the first, before the pipeline hands over what changed. A screen in one
  /// layer is the pipeline's to hand over (rule 50). A screen with HTML in it is compared layer
  /// by layer here (rule 57).
  bool reading(Node old, Node now) {
    final WebPort? port = this.port;
    final String? key = _key;
    if (port == null || key == null) {
      return false;
    }
    final Layers before = _layers ?? Layers.single(old);
    final Layers after = _split(now);
    _layers = after;
    if (before.isSingle && after.isSingle) {
      return false;
    }
    for (final int layer in before.trees.keys) {
      if (!after.trees.containsKey(layer)) {
        _remove(port, key, layer);
      }
    }
    for (final int layer in after.trees.keys) {
      final Node? was = before.trees[layer];
      if (was == null ||
          _waiting.contains(layer) ||
          before.over[layer] != after.over[layer]) {
        // A new layer, one that has no place yet, or one that is over another HTML view now.
        _hand(port, key, after, layer);
        continue;
      }
      final Changes changes = Differ.diff(was, after.trees[layer]!);
      if (changes.hasMutation) {
        port.change(key, layer, jsonEncode(changes.mutation()));
      }
    }
    return true;
  }

  void _remove(WebPort port, String key, int layer) {
    _waiting.remove(layer);
    port.removeLayer(key, layer);
  }

  /// Hands over one layer whole.
  void _hand(WebPort port, String key, Layers layers, int layer) {
    final Node? tree = layers.trees[layer];
    final Map<String, Object?> Function()? meta = _meta;
    if (tree == null || meta == null) {
      return;
    }
    final int? html = layers.over[layer];
    bool placed = false;
    try {
      placed = port.tree(
        key,
        layer,
        jsonEncode(<String, Object?>{'meta': meta(), 'node': tree.toMap()}),
        // The name Flutter gives the place of an HTML view in the page (rule 55).
        html == null ? null : 'flt-pv-slot-$html',
      );
    } catch (error) {
      _report(error);
    }
    if (layer == 0) {
      return;
    }
    if (placed) {
      _waiting.remove(layer);
      if (_waiting.isEmpty) {
        _placing?.cancel();
        _placing = null;
      }
    } else {
      // rrweb records the HTML view's element a moment after Flutter put it in the page, and
      // the script asks for the layer then. A place that does not come is rule 58's.
      _waiting.add(layer);
      _placing ??= Timer(placeWait, _look);
    }
  }

  /// Looks at the layers that still wait for their place. A hidden page is waited for: Flutter
  /// draws nothing there, so the HTML view's element comes when the page is shown.
  void _look() {
    _placing = null;
    final WebPort? port = this.port;
    final String? key = _key;
    final Layers? layers = _layers;
    if (_waiting.isEmpty || port == null || key == null || layers == null) {
      return;
    }
    bool lost = false;
    bool unseen = false;
    for (final int layer in _waiting.toList()) {
      final int? html = layers.over[layer];
      if (html == null) {
        _waiting.remove(layer);
        continue;
      }
      switch (port.place('flt-pv-slot-$html')) {
        case WebPlace.known:
          _hand(port, key, layers, layer);
        case WebPlace.coming || WebPlace.hidden:
          break;
        case WebPlace.none:
          unseen = true;
        case WebPlace.unknown:
          lost = true;
      }
    }
    _unseen = unseen ? _unseen + 1 : 0;
    if (lost || _unseen >= placeLooks) {
      _flatten(port, key, layers);
    } else if (_waiting.isNotEmpty) {
      _placing ??= Timer(placeWait, _look);
    }
  }

  /// Flutter's elements are not where the plugin knows them: the whole screen is layer 0, in
  /// one frame, and the HTML is shown over everything Flutter drew (rule 58).
  void _flatten(WebPort port, String key, Layers layers) {
    _placing?.cancel();
    _placing = null;
    _unseen = 0;
    _flat = true;
    for (final int layer in layers.trees.keys) {
      if (layer > 0) {
        port.removeLayer(key, layer);
      }
    }
    _waiting.clear();
    _layers = null;
    _report(
      const RRMobileError(
        'the HTML inside the Flutter screen was not found in the page: what '
        'Flutter draws over it is shown under it in the recording',
      ),
    );
    // The next reading hands over the whole screen as one layer.
    Recorder.instance.guestTreeWanted();
  }

  /// The data of one incremental event that the pipeline made of a reading.
  void change(Map<String, Object?> data) {
    final WebPort? port = this.port;
    final String? key = _key;
    final Layers? layers = _layers;
    if (port == null || key == null || layers == null) {
      return;
    }
    final Object? source = data['source'];
    final Object? id = data['id'];
    switch (source) {
      case Pipeline.sourceMutation:
        // Only a screen in one layer comes here (see [reading]).
        port.change(key, 0, jsonEncode(data));
      case Pipeline.sourceScroll:
        if (id is int) {
          // A wireframe that only holds something of a layer scrolls there too (rule 53).
          final String json = jsonEncode(data);
          for (final int layer in layers.holding(id)) {
            port.change(key, layer, json);
          }
        }
      case Pipeline.sourceInput:
        if (id is int) {
          port.change(key, layers.layerOf(id), jsonEncode(data));
        }
      case Pipeline.sourceInteraction:
        // Which field has the focus is the guest's to say. The mouse and the touches are
        // rrweb's (rules 19 and 20).
        final Object? type = data['type'];
        if (id is int &&
            (type == TouchInteraction.focus.number ||
                type == TouchInteraction.blur.number)) {
          port.change(key, layers.layerOf(id), jsonEncode(data));
        }
    }
  }

  /// A replay is missing layers: after a full snapshot of rrweb's, or when an element came into
  /// the page. Answered from what the guest holds, without a new reading (rule 8).
  void wanted(String key, List<int>? only) {
    final WebPort? port = this.port;
    final Layers? layers = _layers;
    if (port == null || layers == null || key != _key) {
      return;
    }
    for (final int layer in only ?? layers.trees.keys.toList()) {
      if (layers.trees.containsKey(layer)) {
        _hand(port, key, layers, layer);
      }
    }
  }
}
