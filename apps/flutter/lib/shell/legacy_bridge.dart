// The two bridges are marked deprecated from their first day, to say they are temporary. The
// app needs them for as long as a package it shows still uses the widget sets built into
// Flutter.
// ignore_for_file: deprecated_member_use

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoUiCompatibilityBridge;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialUiCompatibilityBridge;

import '../catalog/catalog_set.dart';

/// Lets packages that still use the widget sets built into Flutter find their theme and their
/// words. From Flutter 3.47 the sets are the packages `material_ui` and `cupertino_ui`, and a
/// widget of the built-in copy does not see the theme of the package's copy without this.
class LegacyBridge extends StatelessWidget {
  const LegacyBridge({super.key, required this.set, required this.child});

  final CatalogSet set;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => MaterialUiCompatibilityBridge(child: child),
      CatalogSet.cupertino => CupertinoUiCompatibilityBridge(child: child),
    };
  }
}
