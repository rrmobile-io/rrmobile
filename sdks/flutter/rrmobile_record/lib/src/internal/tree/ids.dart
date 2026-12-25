/// Gives every wireframe its ID, and keeps it for as long as the object it stands for lives
/// (feature spec 011, rules 17 to 19).
///
/// IDs are held on the objects themselves through an [Expando], so an object that goes away
/// takes its IDs with it, and an ID is never given out twice.
class IdRegistry {
  /// [base] is added to every ID. A guest of a native recorder gets one, so its IDs never meet
  /// the host's (feature spec 012, rule 21).
  IdRegistry({int base = 0}) : rootId = base + root, _next = base + root + 1;

  /// The root wireframe of a recording that Dart makes.
  static const int root = 1;

  /// The ID of this registry's root wireframe.
  final int rootId;

  int _next;
  final Expando<int> _ids = Expando<int>('rrmobile id');
  final Expando<Map<Object, int>> _parts = Expando<Map<Object, int>>(
    'rrmobile parts',
  );

  /// The ID of the wireframe that stands for [object], a render object.
  int of(Object object) => _ids[object] ??= _next++;

  /// The ID [object] has, if it was given one.
  int? peek(Object object) => _ids[object];

  /// The ID of one of several wireframes that [object] becomes, such as the drawing behind its
  /// children. [slot] names the part.
  int part(Object object, Object slot) {
    final Map<Object, int> parts = _parts[object] ??= <Object, int>{};
    return parts[slot] ??= _next++;
  }

  /// An ID that belongs to nothing that lives on, such as a window of native content.
  int fresh() => _next++;
}
