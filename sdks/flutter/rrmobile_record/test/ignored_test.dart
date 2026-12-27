// ignore_for_file: deprecated_member_use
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

typedef _Make = Widget Function(_Values values);

/// Ignored inputs (specs/api/privacy.md, Ignore, rule 5), as real controls. Each is shown twice,
/// once ignored and once not. The one with no marker shows that the change would be recorded, so the ignored
/// one is quiet for the right reason.
void main() {
  final Map<String, _Make> inputs = <String, _Make>{
    'a slider': (_Values v) => Slider(value: v.level, onChanged: (_) {}),
    'a Cupertino slider': (_Values v) =>
        CupertinoSlider(value: v.level, onChanged: (_) {}),
    'a switch': (_Values v) => Switch(value: v.on, onChanged: (_) {}),
    'a Cupertino switch': (_Values v) =>
        CupertinoSwitch(value: v.on, onChanged: (_) {}),
    'a check box': (_Values v) => Checkbox(value: v.on, onChanged: (_) {}),
    'a radio button': (_Values v) =>
        Radio<bool>(value: true, groupValue: v.on, onChanged: (_) {}),
  };

  for (final MapEntry<String, _Make> input in inputs.entries) {
    testWidgets('nothing of ${input.key} that is ignored changes', (
      WidgetTester tester,
    ) async {
      Widget app(_Values values) => MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              const Text('ignored'),
              RRIgnore(child: input.value(values)),
              const Text('free'),
              input.value(values),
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
}
