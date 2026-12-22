/// The widget set a screen is built with. The home screen picks one, and the app's root is then
/// a MaterialApp or a CupertinoApp, never both.
enum CatalogSet {
  material('Material'),
  cupertino('Cupertino');

  const CatalogSet(this.label);

  /// The name shown in the app.
  final String label;

  /// The set a path segment names, such as `material`, or null.
  static CatalogSet? named(String? name) {
    for (final set in values) {
      if (set.name == name) {
        return set;
      }
    }
    return null;
  }
}
