/// What changed between two readings of the UI, sorted by the event each change goes into.
class Changes {
  final List<Map<String, Object?>> removes = <Map<String, Object?>>[];
  final List<Map<String, Object?>> adds = <Map<String, Object?>>[];
  final List<Map<String, Object?>> texts = <Map<String, Object?>>[];
  final List<Map<String, Object?>> attributes = <Map<String, Object?>>[];
  final List<InputChange> inputs = <InputChange>[];
  final List<ScrollChange> scrolls = <ScrollChange>[];

  /// Inputs that gained focus, in the order of the new reading.
  final List<int> focused = <int>[];

  /// Inputs that lost focus, in the order of the old reading. One that left the tree is here
  /// too; the pipeline emits no blur for it.
  final List<int> blurred = <int>[];

  /// The ID of every wireframe in the new reading.
  Set<int> ids = const <int>{};

  bool get hasMutation =>
      removes.isNotEmpty ||
      adds.isNotEmpty ||
      texts.isNotEmpty ||
      attributes.isNotEmpty;

  /// The `data` of a UI change event. All four lists are always present
  /// (specs/format/events.md, UI change, rule 1).
  Map<String, Object?> mutation() => <String, Object?>{
    'source': 0,
    'removes': removes,
    'adds': adds,
    'texts': texts,
    'attributes': attributes,
  };
}

/// A new value of an input or a control.
class InputChange {
  const InputChange(
    this.id,
    this.text, {
    required this.isChecked,
    required this.isText,
    required this.isSlider,
  });

  final int id;
  final String text;
  final bool isChecked;

  /// True for a text input, whose editing ends when it loses focus. False for a control.
  final bool isText;

  /// True for a slider, which passes through many values while it is dragged.
  final bool isSlider;
}

/// A new position of a scrolling wireframe's content.
class ScrollChange {
  const ScrollChange(this.id, this.x, this.y);

  final int id;
  final num x;
  final num y;
}
