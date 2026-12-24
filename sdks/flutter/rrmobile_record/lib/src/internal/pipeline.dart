import 'dart:collection' show ListQueue;

import '../event.dart';
import '../options.dart';
import 'differ.dart';
import 'privacy.dart';
import 'wireframe.dart';

class _Waiting {
  _Waiting(this.change, this.since);

  final InputChange change;
  final int since;
}

class _Outgoing {
  _Outgoing(this.event, this.isCheckout);

  final RREvent event;
  final bool isCheckout;
}

/// Where the pipeline of a guest hands over what a recording made in Dart would emit (feature
/// spec 012, rules 15 and 19). The native recorder, its host, makes the events.
abstract interface class GuestSink {
  /// The whole subtree, after masking.
  void tree(Node root);

  /// The `data` of one incremental event: a UI change, a scroll, an input, a change of focus, a
  /// touch interaction or a touch move.
  void change(Map<String, Object?> data);

  /// Called with every reading after the first, before anything of it is handed over: [old] is
  /// the tree the host has, and [now] the new one. True when the guest hands over what changed
  /// in the wireframes itself, as it does where the screen is split into layers
  /// (specs/feature-specs/016-flutter-on-the-web.md, rule 57). The UI change is then not given
  /// to [change]; scrolls, inputs and focus still are.
  bool reading(Node old, Node now);
}

/// Turns readings of the UI into events, in order. It keeps the last tree it emitted, so a UI
/// change is the difference from it and a checkout is written without reading the UI again.
///
/// Everything runs on the root isolate, synchronously, in the order it is called
/// (specs/platforms/flutter.md, One isolate). Timestamps are milliseconds since 1970 given by
/// the caller; an event is never given a timestamp lower than the one before it
/// (specs/format/events.md, Envelope, rule 2).
///
/// Each call first builds all of its events and then delivers them. A call made from inside
/// `emit`, such as `addCustomEvent`, puts its events after the ones still being delivered, so a
/// meta event is always directly followed by its full snapshot (specs/platforms/flutter.md, One
/// isolate, rule 3).
class Pipeline {
  /// [plugins] are the plugins whose event processors run, in order; the recorder passes the
  /// plugins it kept after leaving out reserved names. Without it, `options.plugins` is used.
  ///
  /// With [guest] the pipeline is a guest's: it reads, masks, compares and samples as ever, and
  /// hands over what an event would hold. It makes no meta event, no full snapshot and no
  /// checkout, and [extra] does nothing: those are the host's.
  Pipeline(
    this._options,
    this._emit,
    this._report, {
    List<RecordPlugin>? plugins,
    GuestSink? guest,
  }) : _plugins = plugins ?? _options.plugins,
       // ignore: prefer_initializing_formals
       _guest = guest,
       _masker = Masker(_options, _report);

  final GuestSink? _guest;

  static const int eventFullSnapshot = 2;
  static const int eventIncremental = 3;
  static const int eventMeta = 4;
  static const int eventCustom = 5;
  static const int eventPlugin = 6;
  static const int eventAnnotation = 8;

  static const int sourceMutation = 0;
  static const int sourceInteraction = 2;
  static const int sourceScroll = 3;
  static const int sourceResize = 4;
  static const int sourceInput = 5;
  static const int sourceTouchMove = 6;

  /// How long a slider's value must stay the same before it is emitted with `sampling.input`
  /// set to `last` (specs/platforms/flutter.md, How the UI is observed, rule 6).
  static const int sliderSettleMs = 300;

  final RecordOptions _options;
  final void Function(RREvent event, bool isCheckout) _emit;
  final void Function(Object error) _report;
  final List<RecordPlugin> _plugins;
  final Masker _masker;

  Sampling get _sampling => _options.sampling;

  Node? _tree;
  Set<int> _ids = const <int>{};
  Map<String, Object?> _meta = const <String, Object?>{};

  /// Custom, annotation and plugin events that came before the first full snapshot.
  final List<RREvent> _held = <RREvent>[];

  int _incrementalSinceSnapshot = 0;
  int _lastSnapshotAt = 0;
  bool _checkoutDue = false;
  int _lastTimestamp = 0;

  final Map<int, int> _lastScrollAt = <int, int>{};
  final Map<int, ScrollChange> _waitingScrolls = <int, ScrollChange>{};

  /// With `sampling.input` set to `last`: the latest value of each input still being edited.
  final Map<int, _Waiting> _waitingInputs = <int, _Waiting>{};

  final ListQueue<_Outgoing> _outbox = ListQueue<_Outgoing>();
  bool _delivering = false;
  bool _closed = false;

  /// The tree the last events describe, after masking. Null before the first snapshot.
  Node? get tree => _tree;

  /// True once the first meta event and full snapshot were emitted.
  bool get started => _tree != null;

  /// Emits a meta event and a full snapshot of [root]. [meta] is the meta event's `data`; it is
  /// kept for the checkouts written from later readings.
  void snapshot(
    Wireframe root,
    Map<String, Object?> meta,
    int timestamp, {
    bool isCheckout = false,
  }) {
    if (_closed) {
      return;
    }
    final int at = _clamp(timestamp);
    final bool first = _tree == null;
    final Node node = _masker.node(root);
    _tree = node;
    _ids = _collect(node, <int>{});
    final GuestSink? guest = _guest;
    if (guest != null) {
      // The whole subtree holds every value as it is now, so nothing older is still owed.
      _waitingScrolls.clear();
      _waitingInputs.clear();
      guest.tree(node);
      return;
    }
    final Object? plain = wholeNumbers(meta);
    _meta = plain is Map<String, Object?> ? plain : meta;
    // The snapshot holds every value as it is now, so nothing older is still owed.
    _waitingScrolls.clear();
    _waitingInputs.clear();
    _writeSnapshot(at, isCheckout);
    if (first) {
      // The first two events are always the meta event and the snapshot
      // (specs/api/recorder.md, Starting, rule 4). What the app added before them follows now.
      for (final RREvent event in _held) {
        _send(
          RREvent(type: event.type, data: event.data, timestamp: at),
          false,
        );
      }
      _held.clear();
    }
    _flush();
  }

  /// Emits what changed since the last reading: UI changes, scrolls, inputs, focus and blur.
  /// Before the first snapshot it does nothing.
  void update(Wireframe root, int timestamp) {
    final Node? old = _tree;
    if (old == null || _closed) {
      return;
    }
    final int at = _clamp(timestamp);
    // An ignored input stays as it was recorded until the next full snapshot.
    final Node node = Ignored.freeze(old, _masker.node(root));
    final Changes changes = Differ.diff(old, node);
    _tree = node;
    _ids = changes.ids;

    final bool handed = _guest?.reading(old, node) ?? false;
    if (changes.hasMutation && !handed) {
      _incremental(changes.mutation(), at);
    }
    for (final ScrollChange scroll in changes.scrolls) {
      final int? last = _lastScrollAt[scroll.id];
      if (last == null || at - last >= _sampling.scroll) {
        _scroll(scroll, at);
      } else {
        _waitingScrolls[scroll.id] = scroll;
      }
    }
    for (final InputChange input in changes.inputs) {
      if (_sampling.input == InputSampling.all ||
          (!input.isText && !input.isSlider)) {
        _input(input, at);
      } else {
        _waitingInputs[input.id] = _Waiting(input, at);
      }
    }
    for (final int id in changes.blurred) {
      // Editing ended: the last value of the input goes out before the blur.
      final _Waiting? waiting = _waitingInputs.remove(id);
      if (waiting != null && _ids.contains(id)) {
        _input(waiting.change, at);
      }
      if (_ids.contains(id) && _allowed(TouchInteraction.blur)) {
        _incremental(<String, Object?>{
          'source': sourceInteraction,
          'type': TouchInteraction.blur.number,
          'id': id,
        }, at);
      }
    }
    for (final int id in changes.focused) {
      if (_allowed(TouchInteraction.focus)) {
        _incremental(<String, Object?>{
          'source': sourceInteraction,
          'type': TouchInteraction.focus.number,
          'id': id,
        }, at);
      }
    }
    _waiting(at);
    _finish(at);
    _flush();
  }

  /// Called on every tick, also when nothing changed: emits what sampling held back, and a
  /// checkout that is due.
  void tick(int timestamp) {
    if (_tree == null || _closed) {
      return;
    }
    final int at = _clamp(timestamp);
    _waiting(at);
    _finish(at);
    _flush();
  }

  /// A touch interaction, a touch move or a viewport resize: the `data` of an incremental
  /// event. A touch interaction that `sampling.touchInteraction` or
  /// `sampling.touchInteractions` turns off is dropped (specs/format/events.md, Touch
  /// interaction, rule 3), and so is a touch move while `sampling.touchMove` is null. Before
  /// the first snapshot it does nothing.
  void interaction(Map<String, Object?> data, int timestamp) {
    if (_tree == null || _closed) {
      return;
    }
    final Object? source = data['source'];
    if (source == sourceInteraction) {
      final Object? type = data['type'];
      for (final TouchInteraction interaction in TouchInteraction.values) {
        if (interaction.number == type && !_allowed(interaction)) {
          return;
        }
      }
    } else if (source == sourceTouchMove && _sampling.touchMove == null) {
      return;
    }
    final int at = _clamp(timestamp);
    final Object? plain = wholeNumbers(data);
    _incremental(plain is Map<String, Object?> ? plain : data, at);
    _finish(at);
    _flush();
  }

  /// A custom, annotation or plugin event, of [type] [eventCustom], [eventAnnotation] or
  /// [eventPlugin]. These do not count towards a checkout (specs/api/recorder.md, Checkout,
  /// rule 1). Before the first snapshot they are held, and follow it.
  void extra(int type, Map<String, Object?> data, int timestamp) {
    if (_closed || _guest != null) {
      return;
    }
    final RREvent event = RREvent(
      type: type,
      data: data,
      timestamp: _clamp(timestamp),
    );
    if (_tree == null) {
      _held.add(event);
      return;
    }
    _send(event, false);
    _flush();
  }

  /// Ends the pipeline: nothing is emitted after this, also not what is still waiting to be
  /// delivered (specs/api/recorder.md, Stopping, rule 1). It may be called from inside `emit`.
  void close() {
    _closed = true;
    _outbox.clear();
    _held.clear();
    _waitingInputs.clear();
    _waitingScrolls.clear();
  }

  int _clamp(int timestamp) {
    if (timestamp > _lastTimestamp) {
      _lastTimestamp = timestamp;
    }
    return _lastTimestamp;
  }

  void _waiting(int at) {
    if (_waitingScrolls.isNotEmpty) {
      for (final int id in _waitingScrolls.keys.toList()) {
        if (!_ids.contains(id)) {
          _waitingScrolls.remove(id);
        } else if (at - (_lastScrollAt[id] ?? 0) >= _sampling.scroll) {
          // The last position of a scroll is always emitted (specs/format/events.md, Scroll,
          // rule 3).
          _scroll(_waitingScrolls.remove(id)!, at);
        }
      }
    }
    if (_waitingInputs.isNotEmpty) {
      for (final int id in _waitingInputs.keys.toList()) {
        final _Waiting waiting = _waitingInputs[id]!;
        if (!_ids.contains(id)) {
          _waitingInputs.remove(id);
        } else if (waiting.change.isSlider &&
            at - waiting.since >= sliderSettleMs) {
          // A slider has no focus to lose. It is done when it has stopped moving.
          _waitingInputs.remove(id);
          _input(waiting.change, at);
        }
      }
    }
  }

  void _scroll(ScrollChange scroll, int at) {
    _lastScrollAt[scroll.id] = at;
    _incremental(<String, Object?>{
      'source': sourceScroll,
      'id': scroll.id,
      'x': scroll.x,
      'y': scroll.y,
    }, at);
  }

  void _input(InputChange input, int at) {
    _incremental(<String, Object?>{
      'source': sourceInput,
      'id': input.id,
      'text': input.text,
      'isChecked': input.isChecked,
    }, at);
  }

  bool _allowed(TouchInteraction interaction) =>
      _sampling.touchInteraction &&
      _sampling.touchInteractions[interaction] != false;

  void _incremental(Map<String, Object?> data, int at) {
    final GuestSink? guest = _guest;
    if (guest != null) {
      // The host makes the event, with its own clock, and counts it towards its checkouts.
      guest.change(data);
      return;
    }
    _send(RREvent(type: eventIncremental, data: data, timestamp: at), false);
    _incrementalSinceSnapshot++;
    final int? nth = _options.checkoutEveryNth;
    final int? nms = _options.checkoutEveryNms;
    // specs/api/recorder.md, Checkout, rules 1 and 2.
    if ((nth != null && nth > 0 && _incrementalSinceSnapshot >= nth) ||
        (nms != null && at - _lastSnapshotAt > nms)) {
      _checkoutDue = true;
    }
  }

  /// A checkout is written after all the events of one call, never between them: the tree kept
  /// here already holds everything those events say. It has the timestamp of the event that
  /// made it due (specs/platforms/flutter.md, How the UI is observed, rule 7).
  void _finish(int at) {
    if (_checkoutDue) {
      _writeSnapshot(at, true);
    }
  }

  void _writeSnapshot(int at, bool isCheckout) {
    final Node? node = _tree;
    if (node == null) {
      return;
    }
    _incrementalSinceSnapshot = 0;
    _lastSnapshotAt = at;
    _checkoutDue = false;
    _send(RREvent(type: eventMeta, data: _meta, timestamp: at), isCheckout);
    _send(
      RREvent(
        type: eventFullSnapshot,
        data: <String, Object?>{
          'node': node.toMap(),
          'initialOffset': <String, Object?>{'top': 0, 'left': 0},
        },
        timestamp: at,
      ),
      isCheckout,
    );
  }

  void _send(RREvent event, bool isCheckout) {
    _outbox.add(_Outgoing(event, isCheckout));
  }

  /// Delivers what [_send] queued, one event at a time. Every event passes each plugin's event
  /// processor, in order, and then goes to emit (specs/api/plugins.md, Event processor, rule 1).
  /// A processor or an emit that throws is reported and the pipeline carries on
  /// (specs/api/plugins.md, Errors; specs/api/recorder.md, Emit, rule 8).
  void _flush() {
    if (_delivering) {
      return;
    }
    _delivering = true;
    try {
      while (_outbox.isNotEmpty && !_closed) {
        final _Outgoing next = _outbox.removeFirst();
        RREvent event = next.event;
        for (final RecordPlugin plugin in _plugins) {
          final RREvent Function(RREvent)? processor = plugin.eventProcessor;
          if (processor == null) {
            continue;
          }
          try {
            event = processor(event);
          } catch (error) {
            // A failed event processor is skipped for this event.
            _safeReport(error);
          }
        }
        try {
          _emit(event, next.isCheckout);
        } catch (error) {
          _safeReport(error);
        }
      }
    } finally {
      _delivering = false;
    }
  }

  void _safeReport(Object error) {
    try {
      _report(error);
    } catch (_) {
      // The recorder never throws into the app.
    }
  }

  static Set<int> _collect(Node node, Set<int> into) {
    into.add(node.id);
    for (final Node child in node.children) {
      _collect(child, into);
    }
    return into;
  }
}
