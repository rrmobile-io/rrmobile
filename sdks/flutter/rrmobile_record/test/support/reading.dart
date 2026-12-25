import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/src/internal/fonts/icons.dart';
import 'package:rrmobile_record/src/internal/tree/ids.dart';
import 'package:rrmobile_record/src/internal/privacy/masker.dart';
import 'package:rrmobile_record/src/internal/privacy/privacy_rules.dart';
import 'package:rrmobile_record/src/internal/screen/reading.dart';
import 'package:rrmobile_record/src/internal/screen/screen_reader.dart';
import 'package:rrmobile_record/src/internal/tree/wireframe.dart';
import 'package:rrmobile_record/src/options.dart';

/// Reads what the tester shows, as the recorder would, and keeps its IDs between readings.
class TestReader {
  TestReader([this.options = const RecordOptions(), IconFonts? icons])
    : reader = ScreenReader(
        options: options,
        rules: PrivacyRules(options, (Object error) => errors.add(error)),
        ids: IdRegistry(),
        icons: icons ?? IconFonts(),
      );

  static final List<Object> errors = <Object>[];

  final RecordOptions options;
  final ScreenReader reader;
  int now = 0;

  Reading reading(WidgetTester tester) => reader.read(
    tester.binding.renderViews.first,
    tester.binding.rootElement,
    now,
  );

  /// The screen as it goes into an event: a JSON map, after masking.
  Map<String, Object?> read(WidgetTester tester) {
    final Wireframe root = reading(tester).root;
    final Node node = Masker(
      options,
      (Object error) => errors.add(error),
    ).node(root);
    return jsonDecode(jsonEncode(node.toMap())) as Map<String, Object?>;
  }
}

/// Every wireframe of [node], itself included, in the order it is painted.
List<Map<String, Object?>> all(Map<String, Object?> node) {
  final List<Map<String, Object?>> found = <Map<String, Object?>>[node];
  final Object? children = node['children'];
  if (children is List<Object?>) {
    for (final Object? child in children) {
      found.addAll(all(child! as Map<String, Object?>));
    }
  }
  return found;
}

/// The wireframes of [node] of one type.
List<Map<String, Object?>> ofType(Map<String, Object?> node, String type) =>
    all(node).where((Map<String, Object?> w) => w['type'] == type).toList();

/// The style of a wireframe, empty when it has none.
Map<String, Object?> styleOf(Map<String, Object?> wireframe) =>
    (wireframe['style'] as Map<String, Object?>?) ?? const <String, Object?>{};

/// A screen with a direction and nothing else around [child].
Widget screen(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(alignment: Alignment.topLeft, child: child),
);
