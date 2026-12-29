// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/reading.dart';

/// What the inputs of [fields] say of their keyboard: the keys, and the return key.
Future<List<(Object?, Object?)>> keys(
  WidgetTester tester,
  List<Widget> fields,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: Column(children: fields)),
      ),
    ),
  );
  return ofType(TestReader().read(tester), 'input')
      .map(
        (Map<String, Object?> input) => (input['keyboard'], input['enterKey']),
      )
      .toList();
}

const TargetPlatformVariant phones = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
});

void main() {
  // Feature spec 017, rules 39 and 44.
  testWidgets('an input says what its return key does', (
    WidgetTester tester,
  ) async {
    const Map<TextInputAction, String?> expected = <TextInputAction, String?>{
      TextInputAction.done: 'done',
      TextInputAction.go: 'go',
      TextInputAction.send: 'send',
      TextInputAction.search: 'search',
      TextInputAction.next: 'next',
      TextInputAction.newline: null,
    };
    expect(
      await keys(tester, <Widget>[
        for (final TextInputAction action in expected.keys)
          TextField(textInputAction: action),
      ]),
      <(Object?, Object?)>[
        for (final String? name in expected.values) (null, name),
      ],
    );
  }, variant: phones);

  testWidgets('without an action the return key is the one Flutter chooses', (
    WidgetTester tester,
  ) async {
    expect(
      await keys(tester, const <Widget>[
        TextField(),
        CupertinoTextField(),
        TextField(maxLines: 3),
        TextField(maxLines: 3, textInputAction: TextInputAction.done),
      ]),
      <(Object?, Object?)>[
        (null, 'done'),
        (null, 'done'),
        (null, null),
        (null, 'done'),
      ],
    );
  }, variant: phones);

  testWidgets('an input says which keys it has, where its kind does not', (
    WidgetTester tester,
  ) async {
    final bool ios = defaultTargetPlatform == TargetPlatform.iOS;
    expect(
      await keys(tester, const <Widget>[
        TextField(keyboardType: TextInputType.datetime),
        TextField(keyboardType: TextInputType.numberWithOptions(signed: true)),
        TextField(keyboardType: TextInputType.webSearch),
        TextField(keyboardType: TextInputType.numberWithOptions(decimal: true)),
        TextField(keyboardType: TextInputType.name),
      ]),
      <(Object?, Object?)>[
        (ios ? 'numbers-and-signs' : 'date', 'done'),
        (ios ? 'numbers-and-signs' : null, 'done'),
        (ios ? 'web-search' : null, 'done'),
        (null, 'done'),
        (null, 'done'),
      ],
    );
  }, variant: phones);

  // Feature spec 017, rule 42.
  testWidgets('a password says nothing of its keyboard', (
    WidgetTester tester,
  ) async {
    expect(
      await keys(tester, const <Widget>[
        TextField(obscureText: true, textInputAction: TextInputAction.go),
        TextField(
          obscureText: true,
          keyboardType: TextInputType.numberWithOptions(signed: true),
        ),
        TextField(keyboardType: TextInputType.visiblePassword),
      ]),
      <(Object?, Object?)>[(null, null), (null, null), (null, null)],
    );
  }, variant: phones);

  testWidgets(
    'an input on a computer says nothing of a keyboard',
    (WidgetTester tester) async {
      expect(
        await keys(tester, const <Widget>[
          TextField(textInputAction: TextInputAction.next),
          TextField(keyboardType: TextInputType.datetime),
        ]),
        <(Object?, Object?)>[(null, null), (null, null)],
      );
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );
}
