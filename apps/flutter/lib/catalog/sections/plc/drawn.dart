import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';

// PLC-07 and PLC-08: content a package paints on a canvas, frame by frame: a Lottie animation
// and charts. The recorder finds a canvas, not the shapes on it.

/// PLC-07: the shop's order-confirmed animation, still until the switch is on.
class Plc07 extends StatefulWidget {
  const Plc07({super.key});

  @override
  State<Plc07> createState() => _Plc07State();
}

class _Plc07State extends State<Plc07> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this);
  bool _playing = false;
  String _state = 'loading';

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  void _setPlaying(bool playing) {
    setState(() => _playing = playing);
    if (playing && _animation.duration != null) {
      _animation.repeat();
    } else {
      _animation.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('PLC-07-playing'),
          label: 'Play',
          value: _playing,
          onChanged: _setPlaying,
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: ColoredBox(
            color: palette.surfaceContainerLow,
            child: Lottie.asset(
              'assets/catalog/plc/order_confirmed.json',
              key: const Key('PLC-07-animation'),
              controller: _animation,
              width: 200,
              height: 200,
              onLoaded: (composition) {
                _animation.duration = composition.duration;
                if (_playing) {
                  _animation.repeat();
                }
                if (mounted) {
                  setState(() => _state = 'loaded');
                }
              },
              errorBuilder: (context, error, stack) => SizedBox(
                width: 200,
                height: 200,
                child: Center(child: Text('The animation could not be read.')),
              ),
            ),
          ),
        ),
        Readout('animation: $_state'),
      ],
    );
  }
}

// Made-up numbers: the shop's orders on each day of one week, as in the other apps.
const List<(String, int)> _week = <(String, int)>[
  ('Mon', 42),
  ('Tue', 58),
  ('Wed', 51),
  ('Thu', 67),
  ('Fri', 90),
  ('Sat', 124),
  ('Sun', 76),
];

const List<(String, int, Color)> _shares = <(String, int, Color)>[
  ('Dresses', 38, Color(0xFFFF4B1F)),
  ('Shirts', 22, Color(0xFF2F6FEB)),
  ('Bags', 18, Color(0xFF1F6B8A)),
  ('Other', 22, Color(0xFFE0A100)),
];

/// PLC-08: a line chart, a bar chart and a pie chart from fl_chart, with animation off.
class Plc08 extends StatelessWidget {
  const Plc08({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final axis = AppType.labelSmall.copyWith(color: palette.onSurfaceVariant);
    final average =
        _week.fold<int>(0, (sum, day) => sum + day.$2) / _week.length;

    final titles = FlTitlesData(
      topTitles: const AxisTitles(),
      rightTitles: const AxisTitles(),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 32,
          interval: 35,
          getTitlesWidget: (value, meta) =>
              Text(value.toInt().toString(), style: axis),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 22,
          interval: 1,
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (index < 0 || index >= _week.length || value != index) {
              return const SizedBox.shrink();
            }
            return Text(_week[index].$1, style: axis);
          },
        ),
      ),
    );
    final grid = FlGridData(
      drawVerticalLine: false,
      horizontalInterval: 35,
      getDrawingHorizontalLine: (value) =>
          FlLine(color: palette.outlineVariant, strokeWidth: 1),
    );
    final border = FlBorderData(
      show: true,
      border: Border(
        left: BorderSide(color: palette.outline),
        bottom: BorderSide(color: palette.outline),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('LineChart'),
        SizedBox(
          key: const Key('PLC-08-line'),
          height: 160,
          child: LineChart(
            duration: Duration.zero,
            LineChartData(
              minY: 0,
              maxY: 140,
              titlesData: titles,
              gridData: grid,
              borderData: border,
              lineTouchData: const LineTouchData(enabled: false),
              lineBarsData: <LineChartBarData>[
                LineChartBarData(
                  spots: <FlSpot>[
                    for (var index = 0; index < _week.length; index++)
                      FlSpot(index.toDouble(), _week[index].$2.toDouble()),
                  ],
                  color: palette.accent,
                  barWidth: 3,
                ),
              ],
            ),
          ),
        ),
        Caption('BarChart, with a line at the average, ${average.round()}'),
        SizedBox(
          key: const Key('PLC-08-bar'),
          height: 160,
          child: BarChart(
            duration: Duration.zero,
            BarChartData(
              minY: 0,
              maxY: 140,
              titlesData: titles,
              gridData: grid,
              borderData: border,
              barTouchData: BarTouchData(enabled: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: <HorizontalLine>[
                  HorizontalLine(
                    y: average,
                    color: palette.onSurfaceVariant,
                    strokeWidth: 1,
                    dashArray: const <int>[4, 4],
                  ),
                ],
              ),
              barGroups: <BarChartGroupData>[
                for (var index = 0; index < _week.length; index++)
                  BarChartGroupData(
                    x: index,
                    barRods: <BarChartRodData>[
                      BarChartRodData(
                        toY: _week[index].$2.toDouble(),
                        color: _week[index].$2 == 124
                            ? palette.accent
                            : palette.primary,
                        width: 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const Caption('PieChart, a donut: orders by category'),
        Row(
          key: const Key('PLC-08-pie'),
          children: <Widget>[
            SizedBox(
              width: 128,
              height: 128,
              child: PieChart(
                duration: Duration.zero,
                PieChartData(
                  centerSpaceRadius: 36,
                  sectionsSpace: 2,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: <PieChartSectionData>[
                    for (final share in _shares)
                      PieChartSectionData(
                        value: share.$2.toDouble(),
                        color: share.$3,
                        radius: 28,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final share in _shares)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: share.$3,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${share.$1} ${share.$2}%',
                            style: AppType.bodySmall.copyWith(
                              color: palette.onSurface,
                            ),
                          ),
                        ],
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
