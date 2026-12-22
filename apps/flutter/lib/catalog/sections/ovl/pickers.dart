import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The picker rows: dates, times and wheels. The dates are fixed, so a recording is the same
// on every day.

final DateTime _today = DateTime(2026, 12, 23);
final DateTime _first = DateTime(2020);
final DateTime _last = DateTime(2030, 12, 31);

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _time(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// OVL-08: pickers for dates. Under Material, a calendar and a year list in the row, the
/// dialogs in calendar and input mode, a range, and a field; under Cupertino, the wheel in
/// date and month-year modes.
class Ovl08 extends StatefulWidget {
  const Ovl08({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl08> createState() => _Ovl08State();
}

class _Ovl08State extends State<Ovl08> {
  DateTime _picked = DateTime(2026, 12, 23);
  String _result = 'Picked: 2026-12-23';

  void _report(String text) {
    if (mounted) {
      setState(() => _result = text);
    }
  }

  Future<void> _dialog(m.DatePickerEntryMode mode) async {
    final picked = await m.showDatePicker(
      context: context,
      initialDate: _picked,
      firstDate: _first,
      lastDate: _last,
      currentDate: _today,
      initialEntryMode: mode,
      builder: (context, child) =>
          KeyedSubtree(key: const Key('OVL-08-dialog'), child: child!),
    );
    if (picked != null) {
      _picked = picked;
    }
    _report(
      picked == null
          ? 'Closed with: $closedOutside or Cancel'
          : 'Picked: ${_date(picked)}',
    );
  }

  Future<void> _ownDialog() async {
    final picked = await m.showDialog<DateTime>(
      context: context,
      builder: (_) => m.DatePickerDialog(
        key: const Key('OVL-08-dialog'),
        initialDate: _picked,
        firstDate: _first,
        lastDate: _last,
        currentDate: _today,
        helpText: 'DatePickerDialog in showDialog',
      ),
    );
    if (picked != null) {
      _picked = picked;
    }
    _report(
      picked == null
          ? 'Closed with: $closedOutside or Cancel'
          : 'Picked: ${_date(picked)}',
    );
  }

  Future<void> _range() async {
    final range = await m.showDateRangePicker(
      context: context,
      firstDate: _first,
      lastDate: _last,
      currentDate: _today,
      initialDateRange: m.DateTimeRange(
        start: _today,
        end: _today.add(const Duration(days: 4)),
      ),
      builder: (context, child) =>
          KeyedSubtree(key: const Key('OVL-08-dialog'), child: child!),
    );
    _report(
      range == null
          ? 'Closed with: $closedOutside or Cancel'
          : 'Range: ${_date(range.start)} to ${_date(range.end)}',
    );
  }

  Future<void> _wheel(c.CupertinoDatePickerMode mode) async {
    var chosen = _picked;
    final done = await showCupertinoPanelPopup(
      context,
      id: 'OVL-08',
      title: mode == c.CupertinoDatePickerMode.date ? 'Date' : 'Month and year',
      child: c.CupertinoDatePicker(
        key: const Key('OVL-08-wheel'),
        mode: mode,
        initialDateTime: _picked,
        minimumDate: _first,
        maximumDate: _last,
        onDateTimeChanged: (value) => chosen = value,
      ),
    );
    if (done ?? false) {
      _picked = chosen;
      _report(
        mode == c.CupertinoDatePickerMode.date
            ? 'Picked: ${_date(chosen)}'
            : 'Picked: ${chosen.year}-${chosen.month.toString().padLeft(2, '0')}',
      );
    } else {
      _report('Closed with: $closedOutside');
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Caption('CalendarDatePicker, in the row'),
          m.CalendarDatePicker(
            key: const Key('OVL-08-calendar'),
            initialDate: _picked,
            firstDate: _first,
            lastDate: _last,
            currentDate: _today,
            onDateChanged: (value) => setState(() {
              _picked = value;
              _result = 'Picked: ${_date(value)}';
            }),
          ),
          const Caption('YearPicker'),
          SizedBox(
            height: 160,
            child: m.YearPicker(
              key: const Key('OVL-08-years'),
              firstDate: _first,
              lastDate: _last,
              currentDate: _today,
              selectedDate: _picked,
              onChanged: (value) => setState(() {
                _picked = DateTime(value.year, _picked.month, _picked.day);
                _result = 'Year: ${value.year}';
              }),
            ),
          ),
          const Caption('InputDatePickerFormField'),
          m.InputDatePickerFormField(
            key: const Key('OVL-08-input'),
            firstDate: _first,
            lastDate: _last,
            initialDate: _picked,
            fieldLabelText: 'Delivery date',
            onDateSubmitted: (value) =>
                setState(() => _result = 'Typed: ${_date(value)}'),
          ),
          const Caption('The dialogs'),
          SampleRow(
            spacing: 8,
            children: <Widget>[
              OpenButton(
                id: 'OVL-08',
                label: 'Calendar',
                onPressed: () => _dialog(m.DatePickerEntryMode.calendar),
              ),
              OpenButton(
                id: 'OVL-08',
                name: 'input',
                label: 'Input',
                onPressed: () => _dialog(m.DatePickerEntryMode.input),
              ),
              OpenButton(
                id: 'OVL-08',
                name: 'range',
                label: 'A range',
                onPressed: _range,
              ),
              OpenButton(
                id: 'OVL-08',
                name: 'dialog',
                label: 'DatePickerDialog',
                onPressed: _ownDialog,
              ),
            ],
          ),
          Readout(_result, key: const Key('OVL-08-result')),
        ],
      ),
      CatalogSet.cupertino => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SampleRow(
            spacing: 8,
            children: <Widget>[
              OpenButton(
                id: 'OVL-08',
                label: 'Date',
                onPressed: () => _wheel(c.CupertinoDatePickerMode.date),
              ),
              OpenButton(
                id: 'OVL-08',
                name: 'month',
                label: 'Month and year',
                onPressed: () => _wheel(c.CupertinoDatePickerMode.monthYear),
              ),
            ],
          ),
          Readout(_result, key: const Key('OVL-08-result')),
        ],
      ),
    };
  }
}

/// OVL-09: pickers for times. Under Material, the dial, the input mode, and 12 and 24 hours;
/// under Cupertino, the wheel in time mode in 12 and 24 hours, and the timer wheel.
class Ovl09 extends StatefulWidget {
  const Ovl09({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl09> createState() => _Ovl09State();
}

class _Ovl09State extends State<Ovl09> {
  m.TimeOfDay _picked = const m.TimeOfDay(hour: 9, minute: 30);
  String _result = 'Picked: 09:30';

  void _report(String text) {
    if (mounted) {
      setState(() => _result = text);
    }
  }

  Future<void> _dialog(
    m.TimePickerEntryMode mode, {
    bool twentyFour = false,
  }) async {
    final picked = await m.showTimePicker(
      context: context,
      initialTime: _picked,
      initialEntryMode: mode,
      builder: (context, child) => KeyedSubtree(
        key: const Key('OVL-09-dialog'),
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(alwaysUse24HourFormat: twentyFour),
          child: child!,
        ),
      ),
    );
    if (picked != null) {
      _picked = picked;
    }
    _report(
      picked == null
          ? 'Closed with: $closedOutside or Cancel'
          : 'Picked: ${_time(picked.hour, picked.minute)}',
    );
  }

  Future<void> _wheel({required bool twentyFour}) async {
    var chosen = DateTime(2026, 12, 23, _picked.hour, _picked.minute);
    final done = await showCupertinoPanelPopup(
      context,
      id: 'OVL-09',
      title: twentyFour ? 'Time, 24 hours' : 'Time, 12 hours',
      child: c.CupertinoDatePicker(
        key: const Key('OVL-09-wheel'),
        mode: c.CupertinoDatePickerMode.time,
        use24hFormat: twentyFour,
        initialDateTime: chosen,
        onDateTimeChanged: (value) => chosen = value,
      ),
    );
    if (done ?? false) {
      _picked = m.TimeOfDay(hour: chosen.hour, minute: chosen.minute);
      _report('Picked: ${_time(chosen.hour, chosen.minute)}');
    } else {
      _report('Closed with: $closedOutside');
    }
  }

  Future<void> _timer() async {
    var chosen = const Duration(minutes: 25);
    final done = await showCupertinoPanelPopup(
      context,
      id: 'OVL-09',
      title: 'Timer',
      child: c.CupertinoTimerPicker(
        key: const Key('OVL-09-timer'),
        initialTimerDuration: chosen,
        onTimerDurationChanged: (value) => chosen = value,
      ),
    );
    _report(
      done ?? false
          ? 'Timer: ${chosen.inHours}h ${chosen.inMinutes % 60}m ${chosen.inSeconds % 60}s'
          : 'Closed with: $closedOutside',
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = switch (widget.set) {
      CatalogSet.material => <Widget>[
        OpenButton(
          id: 'OVL-09',
          label: 'Dial',
          onPressed: () => _dialog(m.TimePickerEntryMode.dial),
        ),
        OpenButton(
          id: 'OVL-09',
          name: 'input',
          label: 'Input',
          onPressed: () => _dialog(m.TimePickerEntryMode.input),
        ),
        OpenButton(
          id: 'OVL-09',
          name: '24',
          label: 'Dial, 24 hours',
          onPressed: () =>
              _dialog(m.TimePickerEntryMode.dial, twentyFour: true),
        ),
      ],
      CatalogSet.cupertino => <Widget>[
        OpenButton(
          id: 'OVL-09',
          label: 'Time, 12 hours',
          onPressed: () => _wheel(twentyFour: false),
        ),
        OpenButton(
          id: 'OVL-09',
          name: '24',
          label: 'Time, 24 hours',
          onPressed: () => _wheel(twentyFour: true),
        ),
        OpenButton(
          id: 'OVL-09',
          name: 'timer',
          label: 'Timer',
          onPressed: _timer,
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(spacing: 8, children: buttons),
        Readout(_result, key: const Key('OVL-09-result')),
      ],
    );
  }
}

/// OVL-10: wheels for a number, a date and a time. Under Material they are ListWheelScrollViews
/// in a bottom sheet; under Cupertino, a CupertinoPicker with its selection overlay and a
/// CupertinoDatePicker in date-and-time mode, in a popup.
class Ovl10 extends StatefulWidget {
  const Ovl10({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ovl10> createState() => _Ovl10State();
}

class _Ovl10State extends State<Ovl10> {
  int _number = 2;
  int _day = 0;
  int _hour = 14;
  int _minute = 2;
  DateTime _dateTime = DateTime(2026, 12, 23, 14, 30);
  String _result = 'Picked: nothing yet';

  static final List<String> _numbers = <String>[
    for (var i = 1; i <= 20; i++) '$i',
  ];
  static final List<String> _days = <String>[
    for (var i = 0; i < 30; i++)
      _date(DateTime(2026, 12, 23).add(Duration(days: i))),
  ];
  static final List<String> _hours = <String>[
    for (var i = 0; i < 24; i++) i.toString().padLeft(2, '0'),
  ];
  static final List<String> _minutes = <String>[
    for (var i = 0; i < 60; i += 15) i.toString().padLeft(2, '0'),
  ];

  void _report(String text) {
    if (mounted) {
      setState(() => _result = text);
    }
  }

  Future<void> _materialWheels(
    String name,
    String title,
    List<List<String>> columns,
    List<int> initial,
  ) async {
    final chosen = List<int>.of(initial);
    final done = await showMaterialPanelSheet(
      context,
      id: 'OVL-10',
      title: title,
      child: _Wheels(
        columns: columns,
        initial: initial,
        onChanged: (column, index) => chosen[column] = index,
      ),
    );
    if (!(done ?? false)) {
      _report('Closed with: $closedOutside');
      return;
    }
    switch (name) {
      case 'number':
        _number = chosen[0];
        _report('Quantity: ${_numbers[_number]}');
      case 'date':
        _day = chosen[0];
        _report('Date: ${_days[_day]}');
      default:
        _hour = chosen[0];
        _minute = chosen[1];
        _report('Time: ${_hours[_hour]}:${_minutes[_minute]}');
    }
  }

  Future<void> _cupertinoNumber() async {
    var chosen = _number;
    final done = await showCupertinoPanelPopup(
      context,
      id: 'OVL-10',
      title: 'Quantity',
      child: _NumberWheel(
        initial: _number,
        onChanged: (index) => chosen = index,
      ),
    );
    if (done ?? false) {
      _number = chosen;
      _report('Quantity: ${_numbers[_number]}');
    } else {
      _report('Closed with: $closedOutside');
    }
  }

  Future<void> _cupertinoDateTime() async {
    var chosen = _dateTime;
    final done = await showCupertinoPanelPopup(
      context,
      id: 'OVL-10',
      title: 'Date and time',
      child: c.CupertinoDatePicker(
        key: const Key('OVL-10-wheel'),
        initialDateTime: _dateTime,
        minuteInterval: 15,
        onDateTimeChanged: (value) => chosen = value,
      ),
    );
    if (done ?? false) {
      _dateTime = chosen;
      _report('Picked: ${_date(chosen)} ${_time(chosen.hour, chosen.minute)}');
    } else {
      _report('Closed with: $closedOutside');
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttons = switch (widget.set) {
      CatalogSet.material => <Widget>[
        OpenButton(
          id: 'OVL-10',
          label: 'A number',
          onPressed: () => _materialWheels(
            'number',
            'Quantity',
            <List<String>>[_numbers],
            <int>[_number],
          ),
        ),
        OpenButton(
          id: 'OVL-10',
          name: 'date',
          label: 'A date',
          onPressed: () => _materialWheels(
            'date',
            'Date',
            <List<String>>[_days],
            <int>[_day],
          ),
        ),
        OpenButton(
          id: 'OVL-10',
          name: 'time',
          label: 'A time',
          onPressed: () => _materialWheels(
            'time',
            'Time',
            <List<String>>[_hours, _minutes],
            <int>[_hour, _minute],
          ),
        ),
      ],
      CatalogSet.cupertino => <Widget>[
        OpenButton(
          id: 'OVL-10',
          label: 'A number',
          onPressed: _cupertinoNumber,
        ),
        OpenButton(
          id: 'OVL-10',
          name: 'date',
          label: 'A date and a time',
          onPressed: _cupertinoDateTime,
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(spacing: 8, children: buttons),
        Readout(_result, key: const Key('OVL-10-result')),
      ],
    );
  }
}

/// The Cupertino wheel of OVL-10 for a number. It owns its controller.
class _NumberWheel extends StatefulWidget {
  const _NumberWheel({required this.initial, required this.onChanged});

  final int initial;
  final ValueChanged<int> onChanged;

  @override
  State<_NumberWheel> createState() => _NumberWheelState();
}

class _NumberWheelState extends State<_NumberWheel> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return c.CupertinoPicker(
      key: const Key('OVL-10-wheel'),
      itemExtent: 36,
      scrollController: _controller,
      selectionOverlay: const c.CupertinoPickerDefaultSelectionOverlay(),
      onSelectedItemChanged: widget.onChanged,
      children: <Widget>[
        for (final number in _Ovl10State._numbers) Center(child: Text(number)),
      ],
    );
  }
}

/// Wheels side by side, made with ListWheelScrollView. It owns their controllers.
class _Wheels extends StatefulWidget {
  const _Wheels({
    required this.columns,
    required this.initial,
    required this.onChanged,
  });

  final List<List<String>> columns;
  final List<int> initial;
  final void Function(int column, int index) onChanged;

  @override
  State<_Wheels> createState() => _WheelsState();
}

class _WheelsState extends State<_Wheels> {
  late final List<FixedExtentScrollController> _controllers =
      <FixedExtentScrollController>[
        for (final index in widget.initial)
          FixedExtentScrollController(initialItem: index),
      ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Stack(
      key: const Key('OVL-10-wheel'),
      alignment: Alignment.center,
      children: <Widget>[
        Container(
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: palette.secondaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
        ),
        Row(
          children: <Widget>[
            for (var column = 0; column < widget.columns.length; column++)
              Expanded(
                child: ListWheelScrollView(
                  controller: _controllers[column],
                  itemExtent: 40,
                  diameterRatio: 1.6,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (index) =>
                      widget.onChanged(column, index),
                  children: <Widget>[
                    for (final label in widget.columns[column])
                      Center(
                        child: Text(
                          label,
                          style: AppType.titleMedium.copyWith(
                            color: palette.onSurface,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
