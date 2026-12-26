import '../../options.dart';

/// [options] with the default in place of a limit that is below 0, which is reported.
RecordOptions checkedOptions(
  RecordOptions options,
  void Function(Object error) report,
) {
  int checked(String name, int value, int standard) {
    if (value >= 0) {
      return value;
    }
    report(RRMobileError('Invalid value for $name; using the default'));
    return standard;
  }

  const RecordOptions standard = RecordOptions();
  final int icon = checked(
    'maxInlineIconLength',
    options.maxInlineIconLength,
    standard.maxInlineIconLength,
  );
  final int drawing = checked(
    'maxDrawingLength',
    options.maxDrawingLength,
    standard.maxDrawingLength,
  );
  return icon == options.maxInlineIconLength &&
          drawing == options.maxDrawingLength
      ? options
      : options.copyWith(maxInlineIconLength: icon, maxDrawingLength: drawing);
}
