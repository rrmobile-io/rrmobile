import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/guest/host_options.dart';
import 'package:rrmobile_record/src/internal/recorder/checked_options.dart';

void main() {
  test('copyWith keeps and changes the limits of pictures and drawings', () {
    const RecordOptions options = RecordOptions();
    expect(options.maxInlineIconLength, 10000);
    expect(options.maxDrawingLength, 10000);
    final RecordOptions changed = options
        .copyWith(maxInlineIconLength: 1, maxDrawingLength: 2)
        .copyWith(includePii: true);
    expect(changed.maxInlineIconLength, 1);
    expect(changed.maxDrawingLength, 2);
  });

  test('a limit below 0 is reported and the default used', () {
    final List<Object> errors = <Object>[];
    const RecordOptions none = RecordOptions(
      maxInlineIconLength: 0,
      maxDrawingLength: 0,
    );
    expect(checkedOptions(none, errors.add), same(none));
    expect(errors, isEmpty);
    final RecordOptions used = checkedOptions(
      const RecordOptions(
        maxInlineIconLength: -1,
        maxDrawingLength: -1,
        includePii: true,
      ),
      errors.add,
    );
    expect(used.maxInlineIconLength, 10000);
    expect(used.maxDrawingLength, 10000);
    expect(used.includePii, isTrue);
    expect(errors, hasLength(2));
  });

  test('a native recording hands its limits over', () {
    final RecordOptions given = optionsFromHost(
      <Object?, Object?>{'maxInlineIconLength': 5, 'maxDrawingLength': 6},
      const AttachOptions(),
      (Object error) => fail('$error'),
    );
    expect(given.maxInlineIconLength, 5);
    expect(given.maxDrawingLength, 6);
    final RecordOptions older = optionsFromHost(
      <Object?, Object?>{},
      const AttachOptions(),
      (Object error) => fail('$error'),
    );
    expect(older.maxInlineIconLength, 10000);
    expect(older.maxDrawingLength, 10000);
  });
}
