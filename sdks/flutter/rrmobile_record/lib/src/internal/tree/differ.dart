import 'changes.dart';
import 'values.dart';
import 'wireframe.dart';

class _Entry {
  _Entry(this.node, this.parent, this.index);

  final Node node;
  final int parent;
  final int index;
}

/// Compares two wireframe trees and says what a reader has to do to turn the first into the
/// second, in the terms of specs/format/events.md, UI change.
abstract final class Differ {
  static Changes diff(Node old, Node now) {
    final Map<int, _Entry> before = <int, _Entry>{};
    final Map<int, _Entry> after = <int, _Entry>{};
    final Changes changes = Changes();
    final Set<int> wasFocused = <int>{};
    final List<int> isFocused = <int>[];
    _index(old, 0, 0, before, wasFocused.add);
    _index(now, 0, 0, after, isFocused.add);
    changes.ids = after.keys.toSet();

    // A wireframe that changed parent or type, or its place among its siblings, is removed and
    // added again with the same ID (specs/format/events.md, UI change, rules 4 and 5).
    final Set<int> moved = <int>{};
    for (final MapEntry<int, _Entry> item in after.entries) {
      final _Entry? was = before[item.key];
      if (was == null) {
        continue;
      }
      if (was.parent != item.value.parent ||
          was.node.type != item.value.node.type) {
        moved.add(item.key);
      }
    }
    for (final MapEntry<int, _Entry> item in after.entries) {
      if (item.value.node.children.length > 1 && before.containsKey(item.key)) {
        _reordered(item.value.node, before, moved);
      }
    }

    _removes(old, after, moved, changes);
    _walk(now, before, moved, changes);

    final Set<int> focusedNow = isFocused.toSet();
    for (final int id in wasFocused) {
      if (!focusedNow.contains(id)) {
        changes.blurred.add(id);
      }
    }
    for (final int id in isFocused) {
      if (!wasFocused.contains(id)) {
        changes.focused.add(id);
      }
    }
    return changes;
  }

  static void _index(
    Node node,
    int parent,
    int position,
    Map<int, _Entry> into,
    void Function(int id) focused,
  ) {
    into[node.id] = _Entry(node, parent, position);
    if (node.focused) {
      focused(node.id);
    }
    final List<Node> children = node.children;
    for (int i = 0; i < children.length; i++) {
      _index(children[i], node.id, i, into, focused);
    }
  }

  /// Finds the children of [parent] that are not in the order they were in. The longest run
  /// that kept its order stays, so moving one row of a list adds one wireframe again, not all.
  static void _reordered(Node parent, Map<int, _Entry> before, Set<int> moved) {
    final List<Node> stayed = <Node>[];
    for (final Node child in parent.children) {
      final _Entry? was = before[child.id];
      if (was != null && was.parent == parent.id && !moved.contains(child.id)) {
        stayed.add(child);
      }
    }
    if (stayed.length < 2) {
      return;
    }
    final int size = stayed.length;
    final List<int> positions = <int>[
      for (final Node child in stayed) before[child.id]!.index,
    ];
    bool inOrder = true;
    for (int i = 1; i < size; i++) {
      if (positions[i] < positions[i - 1]) {
        inOrder = false;
        break;
      }
    }
    if (inOrder) {
      return;
    }
    // The longest increasing run of old positions.
    final List<int> tails = List<int>.filled(size, 0);
    final List<int> previous = List<int>.filled(size, -1);
    int length = 0;
    for (int i = 0; i < size; i++) {
      int low = 0;
      int high = length;
      while (low < high) {
        final int middle = (low + high) >> 1;
        if (positions[tails[middle]] < positions[i]) {
          low = middle + 1;
        } else {
          high = middle;
        }
      }
      if (low > 0) {
        previous[i] = tails[low - 1];
      }
      tails[low] = i;
      if (low == length) {
        length++;
      }
    }
    final List<bool> keep = List<bool>.filled(size, false);
    int at = length > 0 ? tails[length - 1] : -1;
    while (at >= 0) {
      keep[at] = true;
      at = previous[at];
    }
    for (int i = 0; i < size; i++) {
      if (!keep[i]) {
        moved.add(stayed[i].id);
      }
    }
  }

  /// Lists the wireframes that left. Removing one removes everything inside it.
  static void _removes(
    Node node,
    Map<int, _Entry> after,
    Set<int> moved,
    Changes changes,
  ) {
    for (final Node child in node.children) {
      if (!after.containsKey(child.id) || moved.contains(child.id)) {
        changes.removes.add(<String, Object?>{
          'parentId': node.id,
          'id': child.id,
        });
      } else {
        _removes(child, after, moved, changes);
      }
    }
  }

  /// [node] is in both trees, at the same place. Children are visited from the last to the
  /// first, so the sibling an added wireframe names in `nextId` is already there.
  static void _walk(
    Node node,
    Map<int, _Entry> before,
    Set<int> moved,
    Changes changes,
  ) {
    _properties(before[node.id]!.node, node, changes);
    final List<Node> children = node.children;
    for (int i = children.length - 1; i >= 0; i--) {
      final Node child = children[i];
      if (!before.containsKey(child.id) || moved.contains(child.id)) {
        changes.adds.add(<String, Object?>{
          'parentId': node.id,
          'nextId': i + 1 < children.length ? children[i + 1].id : null,
          'node': child.toMap(),
        });
      } else {
        _walk(child, before, moved, changes);
      }
    }
  }

  static void _properties(Node was, Node node, Changes changes) {
    final Map<String, Object?> old = was.props;
    final Map<String, Object?> now = node.props;
    if (identical(old, now)) {
      return;
    }
    Map<String, Object?>? attributes;
    bool scrolled = false;
    void attribute(String key, Object? value) {
      (attributes ??= <String, Object?>{})[key] = value;
    }

    for (final MapEntry<String, Object?> entry in now.entries) {
      final String key = entry.key;
      final Object? value = entry.value;
      final Object? previous = old[key];
      if (old.containsKey(key) && same(previous, value)) {
        continue;
      }
      if (!old.containsKey(key) && value == null) {
        continue;
      }
      if (key == 'text' && node.type == WireframeType.text) {
        changes.texts.add(<String, Object?>{'id': node.id, 'value': value});
      } else if (key == 'value' && node.type == WireframeType.input) {
        // An ignored input produces no input events (specs/format/events.md, Input, rule 3).
        if (!node.ignored) {
          changes.inputs.add(
            InputChange(
              node.id,
              '${value ?? ''}',
              isChecked: false,
              isText: true,
              isSlider: false,
            ),
          );
        }
      } else if (key == 'value' && node.type == WireframeType.slider) {
        if (!node.ignored) {
          changes.inputs.add(
            InputChange(
              node.id,
              numberText(value),
              isChecked: false,
              isText: false,
              isSlider: true,
            ),
          );
        }
      } else if (key == 'checked') {
        if (!node.ignored) {
          changes.inputs.add(
            InputChange(
              node.id,
              '',
              isChecked: value == true,
              isText: false,
              isSlider: false,
            ),
          );
        }
      } else if (key == 'scrollX' || key == 'scrollY') {
        // A scrolling wireframe that moved its content scrolled (specs/format/events.md,
        // Scroll, rule 1). A view that was none and has a scroll position now became one, which
        // is a change to the view itself.
        if (old.containsKey(key)) {
          scrolled = true;
        } else {
          attribute(key, value);
        }
      } else if (key == 'style') {
        attribute('style', _style(_map(previous), _map(value)));
      } else {
        attribute(key, value);
      }
    }
    for (final String key in old.keys) {
      if (now.containsKey(key)) {
        continue;
      }
      if (key == 'style') {
        attribute('style', _style(_map(old[key]), null));
      } else {
        // A property set to null is removed from the wireframe (specs/format/events.md, UI
        // change, rule 3).
        attribute(key, null);
      }
    }
    if (scrolled) {
      changes.scrolls.add(
        ScrollChange(node.id, _number(now['scrollX']), _number(now['scrollY'])),
      );
    }
    final Map<String, Object?>? changed = attributes;
    if (changed != null) {
      changes.attributes.add(<String, Object?>{
        'id': node.id,
        'attributes': changed,
      });
    }
  }

  /// Style is merged one key at a time: only the keys that changed, and null for one that went
  /// away (specs/format/events.md, UI change, rule 3).
  static Map<String, Object?> _style(
    Map<Object?, Object?>? old,
    Map<Object?, Object?>? now,
  ) {
    final Map<String, Object?> changed = <String, Object?>{};
    if (now != null) {
      for (final MapEntry<Object?, Object?> entry in now.entries) {
        if (old == null ||
            !old.containsKey(entry.key) ||
            !same(old[entry.key], entry.value)) {
          changed['${entry.key}'] = entry.value;
        }
      }
    }
    if (old != null) {
      for (final Object? key in old.keys) {
        if (now == null || !now.containsKey(key)) {
          changed['$key'] = null;
        }
      }
    }
    return changed;
  }

  static Map<Object?, Object?>? _map(Object? value) =>
      value is Map<Object?, Object?> ? value : null;

  static num _number(Object? value) => value is num ? value : 0;
}
