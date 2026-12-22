// The date of birth on the sign-up screen is kept as a key such as "2000-01-31" and shown as
// "31 January 2000", as the other example apps write it.

const List<String> _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The dates the sign-up screen accepts: born between 1926 and 2012. The calendar opens on
/// 1 January 2000.
abstract final class BirthDateRange {
  static final DateTime min = DateTime(1926, 1, 1);
  static final DateTime max = DateTime(2012, 12, 31);
  static final DateTime start = DateTime(2000, 1, 1);
}

String dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime dateFromKey(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

/// A date key written out, such as "31 January 2000".
String longDate(String key) {
  final date = dateFromKey(key);
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}
