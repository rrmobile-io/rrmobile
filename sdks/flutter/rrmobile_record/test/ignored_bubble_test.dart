// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/recorder/recorder.dart';

/// A range slider with another class name, as every widget has in a build with --obfuscate.
class _Span extends RangeSlider {
  _Span({
    required super.values,
    required super.onChanged,
    super.max,
    super.divisions,
    super.labels,
  });
}

typedef _Make = Widget Function(double value, ValueChanged<double> change);

RangeLabels _labels(double value) => RangeLabels('from $value', 'to 9');

/// The bubble with its value that a Material slider shows over the page while it is dragged. It
/// stands where the value puts it, so that of an ignored slider is not recorded
/// (specs/platforms/flutter.md, Markers, rule 4).
void main() {
  final Map<String, _Make> sliders = <String, _Make>{
    'a slider': (double value, ValueChanged<double> change) => Slider(
      value: value,
      max: 10,
      divisions: 10,
      label: '$value',
      onChanged: change,
    ),
    'a range slider': (double value, ValueChanged<double> change) =>
        RangeSlider(
          values: RangeValues(value, 9),
          max: 10,
          divisions: 10,
          labels: _labels(value),
          onChanged: (RangeValues values) => change(values.start),
        ),
    'a range slider with another class name':
        (double value, ValueChanged<double> change) => _Span(
          values: RangeValues(value, 9),
          max: 10,
          divisions: 10,
          labels: _labels(value),
          onChanged: (RangeValues values) => change(values.start),
        ),
  };

  final List<RREvent> events = <RREvent>[];
  setUp(events.clear);

  Future<void> record(WidgetTester tester, Widget body) async {
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: body)),
      ),
    );
    await tester.pumpAndSettle();
    final StopHandle stop = RRMobile.record(
      emit: (RREvent event, bool _) => events.add(event),
      options: const RecordOptions(maskAllInputs: false),
    );
    addTearDown(Recorder.resetClock);
    addTearDown(() => stop());
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// The changes of the UI and of input values since [mark].
  List<RREvent> changes(int mark) => events
      .skip(mark)
      .where(
        (RREvent event) =>
            event.type == 3 &&
            (event.data['source'] == 0 || event.data['source'] == 5),
      )
      .toList();

  /// Drags the thumb that stands at 2 of 10 to the right, and holds it there.
  Future<TestGesture> drag(WidgetTester tester, Finder slider) async {
    final Rect box = tester.getRect(slider);
    final TestGesture finger = await tester.startGesture(
      Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
    );
    for (int step = 0; step < 8; step++) {
      await finger.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 80));
    }
    return finger;
  }

  Finder thumb() => find.byWidgetPredicate(
    (Widget widget) => widget is Slider || widget is RangeSlider,
  );

  for (final MapEntry<String, _Make> slider in sliders.entries) {
    for (final bool ignored in <bool>[true, false]) {
      testWidgets('the bubble of ${slider.key} is '
          '${ignored ? 'left out when it is ignored' : 'recorded'}', (
        WidgetTester tester,
      ) async {
        double value = 2;
        await record(
          tester,
          StatefulBuilder(
            builder: (_, StateSetter set) => RRIgnore(
              enabled: ignored,
              child: slider.value(
                value,
                (double next) => set(() => value = next),
              ),
            ),
          ),
        );
        final String before = jsonEncode(events[1].data['node']);
        final int mark = events.length;
        final TestGesture finger = await drag(tester, thumb());
        expect(value, greaterThan(3));
        expect(changes(mark), ignored ? isEmpty : isNotEmpty);

        // A full snapshot while the finger is down has no more in it than the slider.
        RRMobile.takeFullSnapshot();
        await tester.pump(const Duration(milliseconds: 20));
        final RREvent full = events.lastWhere((RREvent e) => e.type == 2);
        int images(String node) => '"type":"image"'.allMatches(node).length;
        final int more = images(jsonEncode(full.data['node'])) - images(before);
        expect(more, ignored ? lessThanOrEqualTo(0) : greaterThan(0));
        await finger.up();
        await tester.pumpAndSettle();
      });
    }
  }

  testWidgets('a tooltip around an ignored slider is still recorded', (
    WidgetTester tester,
  ) async {
    await record(
      tester,
      RRIgnore(
        child: Tooltip(
          message: 'How loud',
          triggerMode: TooltipTriggerMode.manual,
          child: Slider(value: 0.2, label: '2', onChanged: (_) {}),
        ),
      ),
    );
    final int mark = events.length;
    tester.state<TooltipState>(find.byType(Tooltip)).ensureTooltipVisible();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    final String said = changes(
      mark,
    ).map((RREvent e) => jsonEncode(e.data)).join();
    expect(said, contains('How loud'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets('a menu inside an ignore marker is still recorded', (
    WidgetTester tester,
  ) async {
    await record(
      tester,
      RRIgnore(
        child: MenuAnchor(
          menuChildren: <Widget>[
            MenuItemButton(onPressed: () {}, child: const Text('Loud')),
          ],
          builder: (_, MenuController menu, _) =>
              TextButton(onPressed: menu.open, child: const Text('Volume')),
        ),
      ),
    );
    final int mark = events.length;
    await tester.tap(find.text('Volume'));
    for (int frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    final String said = changes(
      mark,
    ).map((RREvent e) => jsonEncode(e.data)).join();
    expect(said, contains('Loud'));
  });
}
