import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../settings/app_settings.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'parts.dart';

String _number(double value) => value.toStringAsFixed(2);

/// THM-03: the text scale in force, and samples that follow it.
class Thm03 extends StatelessWidget {
  const Thm03({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final system = View.of(context).platformDispatcher.textScaleFactor;
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChoiceButtons<double?>(
          prefix: 'THM-03-scale',
          value: settings.textScale,
          options: <double?, String>{
            null: 'System',
            0.85: '0.85x',
            1.0: '1x',
            1.3: '1.3x',
            2.0: '2x',
          },
          onChanged: (scale) => settings.textScale = scale,
        ),
        Readout(
          'The system\'s scale ${_number(system)}; the app\'s '
          '${settings.textScale == null ? 'follows it' : _number(settings.textScale!)}; '
          '14 points are drawn at ${_number(scaler.scale(14))}',
          key: const Key('THM-03-now'),
        ),
        const Caption('Samples: MediaQuery.textScalerOf scales each of them'),
        BodyText('Headline', style: AppType.titleLarge),
        BodyText('A title', style: AppType.titleMedium),
        const BodyText(
          'A paragraph of body text that wraps onto a second line when the '
          'text grows.',
        ),
        const SizedBox(height: 8),
        // A box that grows with the text, measured in scaled points.
        Container(
          key: const Key('THM-03-box'),
          width: scaler.scale(80),
          height: scaler.scale(24),
          decoration: BoxDecoration(
            color: palette.accentContainer,
            borderRadius: BorderRadius.circular(AppRadius.extraSmall),
          ),
          alignment: Alignment.center,
          child: Text(
            'Tag',
            style: AppType.labelMedium.copyWith(
              color: palette.onAccentContainer,
            ),
          ),
        ),
        const Caption('A MediaQuery the row sets: TextScaler.noScaling'),
        MediaQuery.withNoTextScaling(
          child: const BodyText('This line keeps its size at any scale.'),
        ),
      ],
    );
  }
}

/// THM-04: the layout direction in force, and samples that mirror with it.
class Thm04 extends StatelessWidget {
  const Thm04({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final direction = Directionality.of(context);
    final locale = Localizations.localeOf(context);
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChoiceButtons<DirectionChoice>(
          prefix: 'THM-04-direction',
          value: settings.direction,
          options: const <DirectionChoice, String>{
            DirectionChoice.system: 'From the locale',
            DirectionChoice.ltr: 'Left to right',
            DirectionChoice.rtl: 'Right to left',
          },
          onChanged: (choice) => settings.direction = choice,
        ),
        Readout(
          'Layout direction: '
          '${direction == TextDirection.rtl ? 'right to left' : 'left to right'}; '
          'locale $locale',
          key: const Key('THM-04-now'),
        ),
        const Caption('Samples: a row, a start-aligned bar and an arrow'),
        Row(
          key: const Key('THM-04-row'),
          children: <Widget>[
            for (final (i, label) in <String>['1', '2', '3'].indexed)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == 0 ? palette.primary : palette.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    label,
                    style: AppType.labelLarge.copyWith(
                      color: i == 0 ? palette.onPrimary : palette.onSurface,
                    ),
                  ),
                ),
              ),
            const Spacer(),
            // An arrow that points toward the end of the line.
            Transform.flip(
              flipX: direction == TextDirection.rtl,
              child: BodyText('→', style: AppType.titleLarge),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: 0.6,
            child: Container(
              key: const Key('THM-04-bar'),
              height: 8,
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: const BorderRadiusDirectional.only(
                  topEnd: Radius.circular(4),
                  bottomEnd: Radius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const Caption('A Directionality the row sets: always right to left'),
        const Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: BodyText('Starts on the right'),
          ),
        ),
      ],
    );
  }
}

/// THM-05: the window's size, orientation and insets, updated as the phone turns or the
/// window is resized; and a folding screen's hinge.
class Thm05 extends StatefulWidget {
  const Thm05({super.key});

  @override
  State<Thm05> createState() => _Thm05State();
}

enum _Lock { any, portrait, landscape }

class _Thm05State extends State<Thm05> {
  _Lock _lock = _Lock.any;

  void _setLock(_Lock lock) {
    setState(() => _lock = lock);
    SystemChrome.setPreferredOrientations(switch (lock) {
      _Lock.any => <DeviceOrientation>[],
      _Lock.portrait => <DeviceOrientation>[DeviceOrientation.portraitUp],
      _Lock.landscape => <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    });
  }

  @override
  void dispose() {
    // Leave the app free to turn again, once the row is gone.
    if (_lock != _Lock.any) {
      SystemChrome.setPreferredOrientations(<DeviceOrientation>[]);
    }
    super.dispose();
  }

  String _insets(EdgeInsets insets) =>
      '${insets.left.round()}, ${insets.top.round()}, '
      '${insets.right.round()}, ${insets.bottom.round()}';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final orientation = MediaQuery.orientationOf(context);
    final padding = MediaQuery.paddingOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final features = MediaQuery.displayFeaturesOf(context);
    final palette = Palette.of(context);
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final widthClass = size.width < 600
        ? 'compact'
        : size.width < 840
        ? 'medium'
        : 'expanded';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'Window: ${size.width.round()} by ${size.height.round()} points, '
          '${orientation.name}, $widthClass',
          key: const Key('THM-05-window'),
        ),
        Readout('Safe area padding: ${_insets(padding)}'),
        Readout('View insets, such as the keyboard: ${_insets(viewInsets)}'),
        Readout(
          features.isEmpty
              ? 'Display features: none'
              : 'Display features: ${features.map((f) => '${f.type.name} ${f.state.name}').join(', ')}',
          key: const Key('THM-05-fold'),
        ),
        const Caption('OrientationBuilder reads this row\'s own box'),
        OrientationBuilder(
          builder: (context, rowOrientation) =>
              Readout('This row is ${rowOrientation.name}'),
        ),
        const Caption('DeviceOrientationBuilder reads the window'),
        DeviceOrientationBuilder(
          builder: (context, deviceOrientation) => Readout(
            'The device is ${deviceOrientation.name}',
            key: const Key('THM-05-device'),
          ),
        ),
        const Caption('SystemChrome.setPreferredOrientations'),
        ChoiceButtons<_Lock>(
          prefix: 'THM-05-lock',
          value: _lock,
          options: const <_Lock, String>{
            _Lock.any: 'Any',
            _Lock.portrait: 'Portrait',
            _Lock.landscape: 'Landscape',
          },
          onChanged: _setLock,
        ),
        if (!mobile)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PlatformNote(
              'On $platformLabel the window does not turn, so the lock does nothing.',
            ),
          ),
        const Caption(
          'DisplayFeatureSubScreen keeps its child to one side of a hinge',
        ),
        SizedBox(
          height: 56,
          child: DisplayFeatureSubScreen(
            child: Container(
              key: const Key('THM-05-sub-screen'),
              alignment: Alignment.center,
              color: palette.surfaceContainerHigh,
              child: BodyText(
                features.isEmpty ? 'No hinge: the whole width' : 'One side',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// THM-06: the app's lifecycle, as seen while this row is on screen.
class Thm06 extends StatefulWidget {
  const Thm06({super.key});

  @override
  State<Thm06> createState() => _Thm06State();
}

class _Thm06State extends State<Thm06> with WidgetsBindingObserver {
  late final AppLifecycleListener _listener;
  final List<String> _events = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listener = AppLifecycleListener(
      onResume: () => _log('resumed'),
      onInactive: () => _log('inactive'),
      onHide: () => _log('hidden'),
      onShow: () => _log('shown'),
      onPause: () => _log('paused'),
      onRestart: () => _log('restarted'),
      onDetach: () => _log('detached'),
      onExitRequested: () async {
        _log('a request to quit, allowed');
        return ui.AppExitResponse.exit;
      },
    );
  }

  @override
  void didHaveMemoryPressure() => _log('memory pressure');

  void _log(String event) {
    if (!mounted) {
      return;
    }
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
    setState(() {
      _events.insert(0, '$time $event');
      if (_events.length > 8) {
        _events.removeLast();
      }
    });
  }

  @override
  void dispose() {
    _listener.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = WidgetsBinding.instance.lifecycleState;
    return Column(
      key: const Key('THM-06-events'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout('Now: ${state?.name ?? 'not known yet'}'),
        const Caption(
          'Events, newest first. Leave the app and come back to add some',
        ),
        if (_events.isEmpty)
          const Readout('None yet')
        else
          for (final event in _events) Readout(event),
        const SizedBox(height: 8),
        PlatformNote(
          'On $platformLabel some of these never come: phones send no request '
          'to quit, and the web sends no memory pressure.',
        ),
      ],
    );
  }
}
