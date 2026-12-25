import 'dart:convert' show jsonEncode;

/// Whether two values of a wireframe are the same: numbers by value, maps and lists by what
/// they hold. Dart compares maps and lists by identity, Kotlin by content.
bool same(Object? a, Object? b) {
  if (identical(a, b) || a == b) {
    return true;
  }
  if (a is Map<Object?, Object?> && b is Map<Object?, Object?>) {
    if (a.length != b.length) {
      return false;
    }
    for (final MapEntry<Object?, Object?> entry in a.entries) {
      if (!b.containsKey(entry.key) || !same(entry.value, b[entry.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List<Object?> && b is List<Object?>) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (!same(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }
  return false;
}

/// A slider's value as the text of an input event: a whole number without a fraction
/// (specs/format/events.md, Input).
String numberText(Object? value) {
  if (value is num) {
    if (value is double &&
        value.isFinite &&
        value == value.roundToDouble() &&
        value.abs() < 1e15) {
      return value.toInt().toString();
    }
    if (value is double && !value.isFinite) {
      return '0';
    }
    return value.toString();
  }
  return jsonEncode(value);
}

/// [value] with every whole `double` in it written as an `int`, so `jsonEncode` writes `12` and
/// not `12.0`, as the other SDKs do. A number that is not finite becomes 0: JSON has no NaN.
/// Maps and lists are copied only when something in them changed.
Object? wholeNumbers(Object? value) {
  if (value is double) {
    if (!value.isFinite) {
      return 0;
    }
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toInt();
    }
    return value;
  }
  if (value is Map<String, Object?>) {
    Map<String, Object?>? copy;
    for (final MapEntry<String, Object?> entry in value.entries) {
      final Object? item = wholeNumbers(entry.value);
      if (!identical(item, entry.value)) {
        (copy ??= Map<String, Object?>.of(value))[entry.key] = item;
      }
    }
    return copy ?? value;
  }
  if (value is List<Object?>) {
    List<Object?>? copy;
    for (int i = 0; i < value.length; i++) {
      final Object? item = wholeNumbers(value[i]);
      if (!identical(item, value[i])) {
        (copy ??= List<Object?>.of(value))[i] = item;
      }
    }
    return copy ?? value;
  }
  return value;
}
