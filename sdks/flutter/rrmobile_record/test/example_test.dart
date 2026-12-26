// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../example/main.dart' as example;

/// The example that pub.dev shows runs, and records what it says it does.
void main() {
  testWidgets('the example records both of its screens', (tester) async {
    example.main();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField).first, 'sam@example.com');
    await tester.enterText(find.byType(TextField).last, 'Lisbon');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    final String recorded = example.events
        .map((event) => event.toJson().toString())
        .join('\n');
    expect(recorded, contains('/sign-in'));
    expect(recorded, contains('/account'));
    expect(recorded, contains('signed-in'));
    expect(recorded, contains('Lisbon'));
    expect(recorded, isNot(contains('sam@example.com')));
    expect(recorded, isNot(contains('Member 0042')));
    expect(recorded, isNot(contains('120.00')));

    await tester.tap(find.text('Stop recording'));
    await tester.pump();
    final int count = example.events.length;
    expect(find.text('Recorded $count events'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(example.events, hasLength(count));
  });
}
