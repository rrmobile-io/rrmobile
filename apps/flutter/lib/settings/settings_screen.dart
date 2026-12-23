import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog_set.dart';
import '../catalog/row.dart';
import '../sdk/recording.dart';
import '../shell/controls.dart';
import '../shell/page_frame.dart';
import '../theme/palette.dart';
import '../theme/type.dart';
import 'app_settings.dart';

/// The app's settings: the widget set, the theme, the text size, the layout direction, and the
/// state of the recording. Every one changes at run time.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final palette = Palette.of(context);
    final systemScale = MediaQuery.textScalerOf(context).scale(1);
    return PageFrame(
      title: 'Settings',
      child: SingleChildScrollView(
        key: const Key('SETTINGS'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _Heading('Widget set'),
            SetChoice<CatalogSet>(
              key: const Key('SETTINGS-set'),
              value: settings.set,
              options: <CatalogSet, String>{
                for (final option in CatalogSet.values) option: option.label,
              },
              onChanged: (chosen) {
                settings.set = chosen;
                context.go('/${chosen.name}/settings');
              },
            ),
            const _Heading('Theme'),
            SetChoice<ThemeChoice>(
              key: const Key('SETTINGS-theme'),
              value: settings.theme,
              options: const <ThemeChoice, String>{
                ThemeChoice.system: 'System',
                ThemeChoice.light: 'Light',
                ThemeChoice.dark: 'Dark',
              },
              onChanged: (chosen) => settings.theme = chosen,
            ),
            const _Heading('Layout direction'),
            SetChoice<DirectionChoice>(
              key: const Key('SETTINGS-direction'),
              value: settings.direction,
              options: const <DirectionChoice, String>{
                DirectionChoice.system: 'System',
                DirectionChoice.ltr: 'Left to right',
                DirectionChoice.rtl: 'Right to left',
              },
              onChanged: (chosen) => settings.direction = chosen,
            ),
            const _Heading('Text size'),
            RowSwitch(
              key: const Key('SETTINGS-textScale-own'),
              label: 'Set the text size here, not in the system',
              value: settings.textScale != null,
              onChanged: (own) => settings.textScale = own ? 1 : null,
            ),
            if (settings.textScale != null)
              SetSlider(
                key: const Key('SETTINGS-textScale'),
                value: settings.textScale!,
                min: 0.8,
                max: 2,
                divisions: 12,
                onChanged: (scale) => settings.textScale = scale,
              ),
            Readout('Text scale in force: ${systemScale.toStringAsFixed(2)}'),
            const _Heading('Recording'),
            ListenableBuilder(
              listenable: Recording.instance,
              builder: (context, _) {
                final recording = Recording.instance;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recording.problem ??
                          'Recordings go to the collector service at ${Recording.collectorUrl}.',
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    Readout(
                      'State: ${recording.phase.name}',
                      key: const Key('SETTINGS-phase'),
                    ),
                    Readout(
                      'Screen: ${recording.screenName}',
                      key: const Key('SETTINGS-screen'),
                    ),
                    Readout(
                      'Events: ${recording.countsEvents ? recording.eventCount : recording.eventsText}',
                    ),
                    Readout(
                      'Recording ID: ${recording.recordingId.isEmpty ? '—' : recording.recordingId}',
                      key: const Key('SETTINGS-recording-id'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: AppType.labelMedium.copyWith(
          color: Palette.of(context).onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
