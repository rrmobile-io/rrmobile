import 'wireframe.dart';

/// Keeps an ignored input as it was recorded (specs/api/privacy.md, Ignore, rule 5). Changes to
/// the value of an ignored input are not recorded, and its value shows in more than its
/// `value`: a slider's thumb, a switch's thumb, a check box's mark, a hint that goes when
/// something is typed. So an ignored wireframe that was in the last tree keeps everything it was
/// recorded with, inside it included, and takes only its new place and size, and the focus of
/// what is inside it. A full snapshot records it as it is then.
abstract final class Ignored {
  static const List<String> _place = <String>['x', 'y', 'width', 'height'];

  /// [now], with each ignored wireframe that [old] has, of the same type, as it is in [old].
  static Node freeze(Node old, Node now) {
    final Map<int, Node> was = <int, Node>{};
    _collect(old, was);
    if (was.isEmpty) {
      return now;
    }
    final Map<int, Node> keep = <int, Node>{};
    final Set<int> elsewhere = <int>{};
    _scan(now, was, keep, elsewhere);
    if (keep.isEmpty) {
      return now;
    }
    return _rebuild(now, keep, elsewhere);
  }

  static void _collect(Node node, Map<int, Node> into) {
    if (node.ignored) {
      into[node.id] = node;
    }
    for (final Node child in node.children) {
      _collect(child, into);
    }
  }

  /// Finds the wireframes of [node] that are kept as they were, and the IDs of every other
  /// wireframe of the new tree: a part kept from before must not stand beside one of those.
  static void _scan(
    Node node,
    Map<int, Node> was,
    Map<int, Node> keep,
    Set<int> elsewhere,
  ) {
    final Node? before = was[node.id];
    if (node.ignored && before != null && before.type == node.type) {
      keep[node.id] = before;
      return;
    }
    elsewhere.add(node.id);
    for (final Node child in node.children) {
      _scan(child, was, keep, elsewhere);
    }
  }

  static Node _rebuild(Node node, Map<int, Node> keep, Set<int> elsewhere) {
    final Node? kept = keep[node.id];
    if (kept != null) {
      return _kept(node, kept, elsewhere);
    }
    List<Node>? children;
    for (int i = 0; i < node.children.length; i++) {
      final Node child = node.children[i];
      final Node next = _rebuild(child, keep, elsewhere);
      if (!identical(next, child)) {
        (children ??= List<Node>.of(node.children))[i] = next;
      }
    }
    if (children == null) {
      return node;
    }
    return Node(
      id: node.id,
      type: node.type,
      props: node.props,
      children: children,
      ignored: node.ignored,
      focused: node.focused,
    );
  }

  /// [before] in the place of [now], with the focus of what is inside [now].
  static Node _kept(Node now, Node before, Set<int> elsewhere) {
    final Map<String, Object?> props = Map<String, Object?>.of(before.props);
    for (final String key in _place) {
      final Object? value = now.props[key];
      if (value != null) {
        props[key] = value;
      } else {
        props.remove(key);
      }
    }
    final Set<int> focused = <int>{};
    _focus(now, focused);
    final List<Node> children = <Node>[
      for (final Node child in before.children)
        if (!_anyIn(child, elsewhere)) _refocus(child, focused),
    ];
    return Node(
      id: now.id,
      type: now.type,
      props: props,
      children: children,
      ignored: true,
      focused: now.focused,
    );
  }

  static void _focus(Node node, Set<int> into) {
    for (final Node child in node.children) {
      if (child.focused) {
        into.add(child.id);
      }
      _focus(child, into);
    }
  }

  /// [node] with the focus the new reading gives each wireframe in it.
  static Node _refocus(Node node, Set<int> focused) {
    final bool now = focused.contains(node.id);
    List<Node>? children;
    for (int i = 0; i < node.children.length; i++) {
      final Node child = node.children[i];
      final Node next = _refocus(child, focused);
      if (!identical(next, child)) {
        (children ??= List<Node>.of(node.children))[i] = next;
      }
    }
    if (now == node.focused && children == null) {
      return node;
    }
    return Node(
      id: node.id,
      type: node.type,
      props: node.props,
      children: children ?? node.children,
      ignored: node.ignored,
      focused: now,
    );
  }

  static bool _anyIn(Node node, Set<int> ids) {
    if (ids.contains(node.id)) {
      return true;
    }
    for (final Node child in node.children) {
      if (_anyIn(child, ids)) {
        return true;
      }
    }
    return false;
  }
}
