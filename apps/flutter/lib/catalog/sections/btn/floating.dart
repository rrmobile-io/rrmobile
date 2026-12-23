import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/page_frame.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';

// BTN-04 to BTN-07: the toggle buttons and the floating buttons, which Material alone has.
// Every floating button in a row has no hero tag: a section screen holds many of them, and
// buttons that share the default tag break the move to the next screen.

/// BTN-04: groups of toggle buttons, with one choice and with many.
class Btn04 extends StatefulWidget {
  const Btn04({super.key});

  @override
  State<Btn04> createState() => _Btn04State();
}

class _Btn04State extends State<Btn04> {
  final List<bool> _align = <bool>[true, false, false];
  final List<bool> _style = <bool>[false, true, false];

  static const List<String> _alignNames = <String>['start', 'center', 'end'];
  static const List<String> _styleNames = <String>['Bold', 'Italic', 'Strike'];

  @override
  Widget build(BuildContext context) {
    final align = _alignNames[_align.indexOf(true)];
    final styles = <String>[
      for (var i = 0; i < _style.length; i++)
        if (_style[i]) _styleNames[i],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('One choice, with icons'),
        m.ToggleButtons(
          key: const Key('BTN-04-single'),
          isSelected: _align,
          onPressed: (index) => setState(() {
            for (var i = 0; i < _align.length; i++) {
              _align[i] = i == index;
            }
          }),
          children: const <Widget>[
            Icon(m.Icons.format_align_left),
            Icon(m.Icons.format_align_center),
            Icon(m.Icons.format_align_right),
          ],
        ),
        const Caption('Many choices, with text'),
        m.ToggleButtons(
          key: const Key('BTN-04-multi'),
          isSelected: _style,
          onPressed: (index) => setState(() => _style[index] = !_style[index]),
          children: <Widget>[
            for (final name in _styleNames)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(name),
              ),
          ],
        ),
        const Caption('Disabled'),
        m.ToggleButtons(
          key: const Key('BTN-04-disabled'),
          isSelected: const <bool>[false, true],
          onPressed: null,
          children: const <Widget>[
            Icon(m.Icons.grid_view),
            Icon(m.Icons.view_list),
          ],
        ),
        Readout(
          'Align: $align; style: ${styles.isEmpty ? 'none' : styles.join(', ')}',
        ),
      ],
    );
  }
}

/// BTN-05: the floating action button in each size, and a screen with one in a scaffold.
class Btn05 extends StatefulWidget {
  const Btn05({super.key});

  @override
  State<Btn05> createState() => _Btn05State();
}

class _Btn05State extends State<Btn05> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Small, default and large'),
        SampleRow(
          children: <Widget>[
            m.FloatingActionButton.small(
              key: const Key('BTN-05-small'),
              heroTag: null,
              onPressed: _tap,
              child: const Icon(m.Icons.add),
            ),
            m.FloatingActionButton(
              key: const Key('BTN-05-default'),
              heroTag: null,
              onPressed: _tap,
              child: const Icon(m.Icons.add),
            ),
            m.FloatingActionButton.large(
              key: const Key('BTN-05-large'),
              heroTag: null,
              onPressed: _tap,
              child: const Icon(m.Icons.add),
            ),
          ],
        ),
        const Caption('Material 3 Expressive'),
        m.FloatingActionButtonTheme(
          data: const m.FloatingActionButtonThemeData(
            variant: m.StyleVariant.material3Expressive,
          ),
          child: SampleRow(
            children: <Widget>[
              m.FloatingActionButton.small(
                key: const Key('BTN-05-expressive-small'),
                heroTag: null,
                onPressed: _tap,
                child: const Icon(m.Icons.edit),
              ),
              m.FloatingActionButton(
                key: const Key('BTN-05-expressive-default'),
                heroTag: null,
                onPressed: _tap,
                child: const Icon(m.Icons.edit),
              ),
              m.FloatingActionButton.large(
                key: const Key('BTN-05-expressive-large'),
                heroTag: null,
                onPressed: _tap,
                child: const Icon(m.Icons.edit),
              ),
            ],
          ),
        ),
        Readout('Taps: $_taps'),
        const SizedBox(height: 12),
        DemoButton(id: 'BTN-05-scaffold', label: 'Open a scaffold with a FAB'),
      ],
    );
  }
}

/// Each place a scaffold can put its floating action button, by name.
const Map<String, m.FloatingActionButtonLocation> _fabLocations =
    <String, m.FloatingActionButtonLocation>{
      'startTop': m.FloatingActionButtonLocation.startTop,
      'miniStartTop': m.FloatingActionButtonLocation.miniStartTop,
      'centerTop': m.FloatingActionButtonLocation.centerTop,
      'miniCenterTop': m.FloatingActionButtonLocation.miniCenterTop,
      'endTop': m.FloatingActionButtonLocation.endTop,
      'miniEndTop': m.FloatingActionButtonLocation.miniEndTop,
      'startFloat': m.FloatingActionButtonLocation.startFloat,
      'miniStartFloat': m.FloatingActionButtonLocation.miniStartFloat,
      'centerFloat': m.FloatingActionButtonLocation.centerFloat,
      'miniCenterFloat': m.FloatingActionButtonLocation.miniCenterFloat,
      'endFloat': m.FloatingActionButtonLocation.endFloat,
      'miniEndFloat': m.FloatingActionButtonLocation.miniEndFloat,
      'startDocked': m.FloatingActionButtonLocation.startDocked,
      'miniStartDocked': m.FloatingActionButtonLocation.miniStartDocked,
      'centerDocked': m.FloatingActionButtonLocation.centerDocked,
      'miniCenterDocked': m.FloatingActionButtonLocation.miniCenterDocked,
      'endDocked': m.FloatingActionButtonLocation.endDocked,
      'miniEndDocked': m.FloatingActionButtonLocation.miniEndDocked,
      'endContained': m.FloatingActionButtonLocation.endContained,
    };

/// The screen of BTN-05: a scaffold with a floating action button, which moves to the place
/// picked in the body.
class Btn05ScaffoldScreen extends StatefulWidget {
  const Btn05ScaffoldScreen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn05ScaffoldScreen> createState() => _Btn05ScaffoldScreenState();
}

class _Btn05ScaffoldScreenState extends State<Btn05ScaffoldScreen> {
  String _location = 'endFloat';
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.set == CatalogSet.cupertino) {
      return const PageFrame(
        title: 'BTN-05',
        child: Padding(
          padding: EdgeInsets.all(20),
          child: PlatformNote('This screen is in the Material catalog.'),
        ),
      );
    }
    return m.Scaffold(
      key: const Key('BTN-05-scaffold'),
      appBar: m.AppBar(title: const Text('FloatingActionButtonLocation')),
      floatingActionButton: m.FloatingActionButton(
        key: const Key('BTN-05-fab'),
        onPressed: () => setState(() => _taps++),
        child: const Icon(m.Icons.add),
      ),
      floatingActionButtonLocation: _fabLocations[_location],
      bottomNavigationBar: const m.BottomAppBar(
        child: Row(
          children: <Widget>[
            Icon(m.Icons.menu),
            SizedBox(width: 24),
            Icon(m.Icons.search),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 120),
        children: <Widget>[
          Readout('Location: $_location; taps: $_taps'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final name in _fabLocations.keys)
                m.ChoiceChip(
                  key: Key('BTN-05-location-$name'),
                  label: Text(name),
                  selected: name == _location,
                  onSelected: (_) => setState(() => _location = name),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// BTN-06: the extended floating action button, which can fold to a plain one.
class Btn06 extends StatefulWidget {
  const Btn06({super.key});

  @override
  State<Btn06> createState() => _Btn06State();
}

class _Btn06State extends State<Btn06> {
  bool _extended = true;
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('With an icon, and without'),
        SampleRow(
          children: <Widget>[
            m.FloatingActionButton.extended(
              key: const Key('BTN-06-icon'),
              heroTag: null,
              isExtended: _extended,
              onPressed: _tap,
              icon: const Icon(m.Icons.edit),
              label: const Text('Compose'),
            ),
            m.FloatingActionButton.extended(
              key: const Key('BTN-06-text'),
              heroTag: null,
              onPressed: _tap,
              label: const Text('Add to bag'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            m.Switch(
              key: const Key('BTN-06-extended'),
              value: _extended,
              onChanged: (value) => setState(() => _extended = value),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Text('isExtended')),
          ],
        ),
        Readout('Extended: ${_extended ? 'yes' : 'no'}; taps: $_taps'),
      ],
    );
  }
}

/// BTN-07: a floating button that fans out three small ones. Material in Flutter has no FAB
/// menu, so the app builds it with a Flow, which places its children when it paints.
class Btn07 extends StatefulWidget {
  const Btn07({super.key});

  @override
  State<Btn07> createState() => _Btn07State();
}

class _Btn07State extends State<Btn07> with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  String _picked = 'none';

  static const List<(String, IconData)> _actions = <(String, IconData)>[
    ('Camera', m.Icons.photo_camera),
    ('Gallery', m.Icons.photo_library),
    ('File', m.Icons.attach_file),
  ];

  bool get _open =>
      _progress.status == AnimationStatus.forward ||
      _progress.status == AnimationStatus.completed;

  void _toggle() {
    setState(() {
      if (_open) {
        _progress.reverse();
      } else {
        _progress.forward();
      }
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          key: const Key('BTN-07-menu'),
          width: 200,
          height: 180,
          child: Flow(
            delegate: _FanDelegate(_progress, Directionality.of(context)),
            children: <Widget>[
              for (final action in _actions)
                m.FloatingActionButton.small(
                  key: Key('BTN-07-${action.$1.toLowerCase()}'),
                  heroTag: null,
                  tooltip: action.$1,
                  onPressed: () {
                    setState(() => _picked = action.$1);
                    _toggle();
                  },
                  child: Icon(action.$2),
                ),
              m.FloatingActionButton(
                key: const Key('BTN-07-toggle'),
                heroTag: null,
                onPressed: _toggle,
                child: Icon(_open ? m.Icons.close : m.Icons.add),
              ),
            ],
          ),
        ),
        Readout('Open: ${_open ? 'yes' : 'no'}; picked: $_picked'),
      ],
    );
  }
}

/// Puts the last child, the main button, at the bottom start corner, and the others on an arc
/// around it, as far out as the animation says.
class _FanDelegate extends FlowDelegate {
  _FanDelegate(this.progress, this.textDirection) : super(repaint: progress);

  final Animation<double> progress;
  final TextDirection textDirection;

  @override
  void paintChildren(FlowPaintingContext context) {
    final last = context.childCount - 1;
    final main = context.getChildSize(last)!;
    final rtl = textDirection == TextDirection.rtl;
    final mainX = rtl ? context.size.width - main.width : 0.0;
    final mainY = context.size.height - main.height;
    final center = Offset(mainX + main.width / 2, mainY + main.height / 2);
    final radius = 100 * progress.value;
    for (var i = 0; i < last; i++) {
      final size = context.getChildSize(i)!;
      // From straight up to straight toward the end side, in equal steps.
      final angle = (math.pi / 2) * i / math.max(1, last - 1);
      final dx = math.sin(angle) * radius * (rtl ? -1 : 1);
      final dy = -math.cos(angle) * radius;
      context.paintChild(
        i,
        transform: Matrix4.translationValues(
          center.dx + dx - size.width / 2,
          center.dy + dy - size.height / 2,
          0,
        ),
        opacity: progress.value,
      );
    }
    context.paintChild(
      last,
      transform: Matrix4.translationValues(mainX, mainY, 0),
    );
  }

  /// Each button takes its own size, not the size of the whole Flow.
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) {
    return constraints.loosen();
  }

  @override
  bool shouldRepaint(_FanDelegate oldDelegate) {
    return progress != oldDelegate.progress ||
        textDirection != oldDelegate.textDirection;
  }
}
