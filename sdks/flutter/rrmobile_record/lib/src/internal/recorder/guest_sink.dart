import '../tree/wireframe.dart';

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
