// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/recorder/recorder.dart';

Map<String, Object?> _map(Object? value) => value! as Map<String, Object?>;

List<Object?> _list(Object? value) => value as List<Object?>? ?? <Object?>[];

/// Every wireframe in [node], itself included.
List<Map<String, Object?>> _wireframes(Object? node) => <Map<String, Object?>>[
  _map(node),
  for (final Object? child in _list(_map(node)['children']))
    ..._wireframes(child),
];

/// What the inputs show, before and after the change.
class _Values {
  const _Values(this.on, this.level);

  final bool on;
  final double level;
}

typedef _Make = Widget Function(_Values values, TextEditingController text);

/// A range slider with another class name, as every widget has in a build with --obfuscate.
class _Span extends RangeSlider {
  _Span({required super.values, required super.onChanged});
}

/// Ignored inputs (specs/api/privacy.md, Ignore, rule 5), as real controls. Each is shown twice,
/// once ignored and once not. The one with no marker shows that the change would be recorded, so the ignored
/// one is quiet for the right reason.
void main() {
  final Map<String, _Make> inputs = <String, _Make>{
    'a slider': (_Values v, _) => Slider(value: v.level, onChanged: (_) {}),
    'a Cupertino slider': (_Values v, _) =>
        CupertinoSlider(value: v.level, onChanged: (_) {}),
    'a switch': (_Values v, _) => Switch(value: v.on, onChanged: (_) {}),
    'a Cupertino switch': (_Values v, _) =>
        CupertinoSwitch(value: v.on, onChanged: (_) {}),
    'a check box': (_Values v, _) => Checkbox(value: v.on, onChanged: (_) {}),
    'a radio button': (_Values v, _) =>
        Radio<bool>(value: true, groupValue: v.on, onChanged: (_) {}),
    'a range slider': (_Values v, _) =>
        RangeSlider(values: RangeValues(v.level, 1), onChanged: (_) {}),
    'a range slider with another class name': (_Values v, _) =>
        _Span(values: RangeValues(v.level, 1), onChanged: (_) {}),
    'a text field with a hint and a counter': (_, TextEditingController text) =>
        TextField(
          controller: text,
          maxLength: 20,
          decoration: const InputDecoration(hintText: 'City', labelText: 'To'),
        ),
    'a text field with no decoration': (_, TextEditingController text) =>
        TextField(controller: text, decoration: null),
    'a form field': (_, TextEditingController text) => TextFormField(
      controller: text,
      decoration: const InputDecoration(hintText: 'City'),
    ),
    'a search bar': (_, TextEditingController text) =>
        SearchBar(controller: text, hintText: 'City'),
    'a Cupertino text field with a button that clears it':
        (_, TextEditingController text) => CupertinoTextField(
          controller: text,
          placeholder: 'City',
          clearButtonMode: OverlayVisibilityMode.editing,
        ),
    'a Cupertino search field': (_, TextEditingController text) =>
        CupertinoSearchTextField(controller: text, placeholder: 'City'),
  };

  for (final MapEntry<String, _Make> input in inputs.entries) {
    testWidgets('nothing of ${input.key} that is ignored changes', (
      WidgetTester tester,
    ) async {
      final TextEditingController ignored = TextEditingController();
      final TextEditingController free = TextEditingController();
      addTearDown(ignored.dispose);
      addTearDown(free.dispose);
      Widget app(_Values values) => MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              const Text('ignored'),
              RRIgnore(child: input.value(values, ignored)),
              const Text('free'),
              input.value(values, free),
            ],
          ),
        ),
      );
      final List<RREvent> events = <RREvent>[];
      Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
      await tester.pumpWidget(app(const _Values(false, 0.1)));
      await tester.pumpAndSettle();
      final StopHandle stop = RRMobile.record(
        emit: (RREvent event, bool _) => events.add(event),
        options: const RecordOptions(maskAllInputs: false),
      );
      addTearDown(Recorder.resetClock);
      addTearDown(() => stop());
      await tester.pump(const Duration(milliseconds: 10));

      // The IDs of what comes after each of the two texts.
      final Map<String, Set<Object?>> parts = <String, Set<Object?>>{
        'ignored': <Object?>{},
        'free': <Object?>{},
      };
      String? part;
      for (final Map<String, Object?> wireframe in _wireframes(
        events[1].data['node'],
      )) {
        if (parts.containsKey(wireframe['text'])) {
          part = wireframe['text']! as String;
        } else if (part != null) {
          parts[part]!.add(wireframe['id']);
        }
      }
      expect(parts['ignored'], isNotEmpty);

      final int mark = events.length;
      ignored.text = 'Bergen';
      free.text = 'Bergen';
      await tester.pumpWidget(app(const _Values(true, 0.9)));
      for (int frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      final Set<Object?> touched = <Object?>{};
      for (final RREvent event in events.skip(mark)) {
        if (event.type != 3) continue;
        if (event.data['source'] == 5) touched.add(event.data['id']);
        if (event.data['source'] != 0) continue;
        for (final String key in <String>['removes', 'texts', 'attributes']) {
          for (final Object? change in _list(event.data[key])) {
            touched.add(_map(change)['id']);
          }
        }
        for (final Object? change in <Object?>[
          ..._list(event.data['removes']),
          ..._list(event.data['adds']),
        ]) {
          touched.add(_map(change)['parentId']);
        }
      }
      expect(touched.intersection(parts['ignored']!), isEmpty);
      expect(touched.intersection(parts['free']!), isNotEmpty);
    });
  }

  /// Records [app] and gives back what every event after the first picture says, as text.
  Future<String> later(
    WidgetTester tester,
    Widget Function(String text) app,
    Future<void> Function() change, {
    List<Object> ignoreSelector = const <Object>[],
  }) async {
    final List<RREvent> events = <RREvent>[];
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    await tester.pumpWidget(app('before'));
    await tester.pumpAndSettle();
    final StopHandle stop = RRMobile.record(
      emit: (RREvent event, bool _) => events.add(event),
      options: RecordOptions(
        maskAllInputs: false,
        ignoreSelector: ignoreSelector,
      ),
    );
    addTearDown(Recorder.resetClock);
    addTearDown(() => stop());
    await tester.pump(const Duration(milliseconds: 10));
    final int mark = events.length;
    await change();
    await tester.pumpWidget(app('after'));
    for (int frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    return events.skip(mark).map((RREvent e) => jsonEncode(e.data)).join('\n');
  }

  final Map<String, Widget Function(String text, TextEditingController typed)>
  around = <String, Widget Function(String, TextEditingController)>{
    'a form': (String text, TextEditingController typed) => Column(
      children: <Widget>[
        Text(text),
        TextField(
          controller: typed,
          decoration: const InputDecoration(hintText: 'City'),
        ),
      ],
    ),
    'a list tile with a bare field':
        (String text, TextEditingController typed) => ListTile(
          title: Text(text),
          subtitle: TextField(controller: typed, decoration: null),
        ),
    'a tap region of the app': (String text, TextEditingController typed) =>
        TextFieldTapRegion(
          child: Column(
            children: <Widget>[
              Text(text),
              TextField(controller: typed),
            ],
          ),
        ),
  };
  for (final MapEntry<
        String,
        Widget Function(String text, TextEditingController typed)
      >
      form
      in around.entries) {
    testWidgets('a text beside an ignored field in ${form.key} still changes', (
      WidgetTester tester,
    ) async {
      final TextEditingController typed = TextEditingController();
      addTearDown(typed.dispose);
      final String said = await later(
        tester,
        (String text) => MaterialApp(
          home: Scaffold(body: RRIgnore(child: form.value(text, typed))),
        ),
        () async => typed.text = 'Bergen',
      );
      expect(said, contains('after'));
      expect(said, isNot(contains('Bergen')));
    });
  }

  testWidgets(
    'the focus of an ignored field is recorded, and its label stays',
    (WidgetTester tester) async {
      final String said = await later(
        tester,
        (String text) => const MaterialApp(
          home: Scaffold(
            body: RRIgnore(
              child: TextField(decoration: InputDecoration(labelText: 'City')),
            ),
          ),
        ),
        () async => tester.tap(find.byType(TextField)),
      );
      // Mouse interaction 5 is a focus (specs/format/events.md).
      expect(said, contains('"type":5'));
      expect(said, isNot(contains('"source":0')));
    },
  );

  testWidgets('ignoreSelector holds for a whole field and a range slider', (
    WidgetTester tester,
  ) async {
    final TextEditingController typed = TextEditingController();
    addTearDown(typed.dispose);
    final String said = await later(
      tester,
      (String text) => MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TextField(
                key: const Key('city'),
                controller: typed,
                maxLength: 20,
                decoration: const InputDecoration(hintText: 'City'),
              ),
              RangeSlider(
                key: const Key('price'),
                values: RangeValues(text == 'before' ? 0.1 : 0.9, 1),
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
      () async => typed.text = 'Bergen',
      ignoreSelector: <Object>['city', 'price'],
    );
    expect(said, isEmpty);
  });
}
