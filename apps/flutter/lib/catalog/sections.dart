import 'package:flutter/widgets.dart';

import 'catalog_set.dart';

/// One of the catalog's sixteen sections, with the same code and title as the other apps.
class CatalogSection {
  const CatalogSection(this.code, this.title);

  final String code;
  final String title;
}

const List<CatalogSection> catalogSections = <CatalogSection>[
  CatalogSection('TXT', 'Text'),
  CatalogSection('INP', 'Text input'),
  CatalogSection('BTN', 'Buttons'),
  CatalogSection('SEL', 'Selection controls'),
  CatalogSection('SRF', 'Surfaces and containers'),
  CatalogSection('LAY', 'Layout'),
  CatalogSection('SCR', 'Lists and scrolling'),
  CatalogSection('NAV', 'Navigation and bars'),
  CatalogSection('OVL', 'Overlays'),
  CatalogSection('PRG', 'Progress and loading'),
  CatalogSection('GFX', 'Images and graphics'),
  CatalogSection('ANI', 'Animation'),
  CatalogSection('GES', 'Gestures and input'),
  CatalogSection('PLC', 'Content with no structure'),
  CatalogSection('THM', 'Theme and conditions'),
  CatalogSection('SDK', 'SDK controls'),
];

/// The section with this code, or null.
CatalogSection? sectionWithCode(String code) {
  for (final section in catalogSections) {
    if (section.code == code) {
      return section;
    }
  }
  return null;
}

/// Builds a row's sample, or a row's own screen, with the widgets of one set.
typedef SetWidgetBuilder = Widget Function(
  BuildContext context,
  CatalogSet set,
);

/// Which catalogs a row is in.
enum RowSets {
  both,
  materialOnly,
  cupertinoOnly;

  bool has(CatalogSet set) {
    return switch (this) {
      RowSets.both => true,
      RowSets.materialOnly => set == CatalogSet.material,
      RowSets.cupertinoOnly => set == CatalogSet.cupertino,
    };
  }
}

/// One row of a section: an element of the catalog list, with its ID and title.
class CatalogRow {
  const CatalogRow({
    required this.id,
    required this.title,
    this.note,
    this.sets = RowSets.both,
    required this.builder,
  });

  /// The row's ID, such as `TXT-01`. It is the row's key.
  final String id;
  final String title;
  final String? note;
  final RowSets sets;
  final SetWidgetBuilder builder;
}

/// A screen that one catalog row opens. Its ID starts with the row's ID, such as
/// `SCR-01-list`, and its screen name is `catalog/SCR/SCR-01-list`.
class CatalogDemo {
  const CatalogDemo({
    required this.title,
    required this.builder,
    this.framed = true,
  });

  final String title;
  final SetWidgetBuilder builder;

  /// Whether the app puts its own bar and back button around the screen. A demo that shows a
  /// bar or a scaffold of its own is not framed.
  final bool framed;
}

/// What a built section holds: its rows, and the screens its rows open.
class SectionContent {
  const SectionContent({
    required this.rows,
    this.demos = const <String, CatalogDemo>{},
  });

  final List<CatalogRow> rows;
  final Map<String, CatalogDemo> demos;

  /// The rows that are in one set's catalog.
  List<CatalogRow> rowsIn(CatalogSet set) {
    return <CatalogRow>[
      for (final row in rows)
        if (row.sets.has(set)) row,
    ];
  }
}
