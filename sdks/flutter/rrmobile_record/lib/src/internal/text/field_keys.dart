import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show TextInputAction, TextInputType;

/// What the phone's keyboard looks like for a text field, where the field's kind does not say it
/// (feature spec 017, rules 39, 40 and 44). Both follow what Flutter asks the system for.
abstract final class FieldKeys {
  /// The properties to record for a field, or null when there is nothing to say: there is no
  /// keyboard to draw in a browser or on a computer.
  static Map<String, Object?>? of(
    TextInputType? type,
    TextInputAction? action,
  ) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return null;
    }
    final String? keyboard = _keyboard(type);
    final String? enterKey = _enterKey(
      // What EditableText asks for when the app chose nothing.
      action ??
          (type?.index == TextInputType.multiline.index
              ? TextInputAction.newline
              : TextInputAction.done),
    );
    return <String, Object?>{'keyboard': ?keyboard, 'enterKey': ?enterKey};
  }

  /// The keys of a keyboard that has others than those of the field's kind.
  static String? _keyboard(TextInputType? type) {
    final bool ios = defaultTargetPlatform == TargetPlatform.iOS;
    final int? index = type?.index;
    if (index == TextInputType.datetime.index) {
      return ios ? 'numbers-and-signs' : 'date';
    }
    if (!ios) {
      return null;
    }
    if (index == TextInputType.number.index && (type?.signed ?? false)) {
      return 'numbers-and-signs';
    }
    return index == TextInputType.webSearch.index ? 'web-search' : null;
  }

  /// What the return key does. Null for a plain one.
  static String? _enterKey(TextInputAction action) => switch (action) {
    TextInputAction.done => 'done',
    TextInputAction.go => 'go',
    TextInputAction.send => 'send',
    TextInputAction.search => 'search',
    TextInputAction.next => 'next',
    TextInputAction.join => 'join',
    TextInputAction.route => 'route',
    TextInputAction.continueAction => 'continue',
    TextInputAction.none ||
    TextInputAction.unspecified ||
    TextInputAction.previous ||
    TextInputAction.emergencyCall ||
    TextInputAction.newline => null,
  };
}
