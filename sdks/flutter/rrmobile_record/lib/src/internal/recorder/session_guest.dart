import '../screen/reading.dart';
import '../tree/wireframe.dart';
import 'guest_sink.dart';

/// What a guest's session hands to its host.
class SessionGuest implements GuestSink {
  SessionGuest(
    this._tree,
    this._change,
    this.natives,
    this.plugin,
    this.failed,
    this.before,
    this._reading, {
    this.sensitive,
  });

  final void Function(Node root, String toolkit) _tree;
  final void Function(Map<String, Object?> data) _change;

  /// The native views of a reading, after what the reading changed was handed over.
  final void Function(List<NativeView> views) natives;

  /// Whether the app shows a `SensitiveContent` that says so, before anything of a reading is
  /// handed over. What is inside it is masked by the guest.
  final void Function(bool shown)? sensitive;
  final void Function(String plugin, Object? payload) plugin;
  final void Function() failed;

  /// Flutter's ID of the view that was read, the native views of the reading and what a meta
  /// event would say of it, before anything of the reading is handed over. A host on the web
  /// needs them for the hand-over itself.
  final void Function(
    int viewId,
    List<NativeView> views,
    Map<String, Object?> Function() meta,
  )?
  before;
  final bool Function(Node old, Node now)? _reading;

  @override
  bool reading(Node old, Node now) => _reading?.call(old, now) ?? false;

  /// Set by the session: the toolkit of its last reading.
  String Function() toolkit = () => 'flutter';

  @override
  void tree(Node root) => _tree(root, toolkit());

  @override
  void change(Map<String, Object?> data) => _change(data);
}
