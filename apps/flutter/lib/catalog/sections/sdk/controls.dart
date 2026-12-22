import 'package:flutter/widgets.dart';

import '../../../sdk/markers.dart';
import '../../../sdk/recording.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'parts.dart';

// Rows SDK-01 to SDK-06: the controls of the SDK under test, as in the other apps. Every call
// goes to lib/sdk/recording.dart, the one place that talks to the SDK, and every marker comes
// from lib/sdk/markers.dart.

/// SDK-01: start, pause, resume and stop the recording.
class Sdk01 extends StatelessWidget {
  const Sdk01({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final recording = Recording.instance;
    return ListenableBuilder(
      listenable: recording,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'State: ${recording.phase.name}',
            key: const Key('SDK-01-status'),
            style: AppType.titleMedium.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 10),
          // The settings screen may use SDK-01-start and the like, so the row's buttons take
          // -row-, as in the other apps.
          SampleRow(
            children: <Widget>[
              SetButton(
                key: const Key('SDK-01-row-start'),
                label: 'Start',
                filled: true,
                onPressed: recording.start,
              ),
              SetButton(
                key: const Key('SDK-01-row-pause'),
                label: 'Pause',
                onPressed: recording.pause,
              ),
              SetButton(
                key: const Key('SDK-01-row-resume'),
                label: 'Resume',
                onPressed: recording.resume,
              ),
              SetButton(
                key: const Key('SDK-01-row-stop'),
                label: 'Stop',
                onPressed: recording.stop,
              ),
            ],
          ),
          const Caption('Screen name'),
          Readout(
            recording.screenName.isEmpty ? '—' : recording.screenName,
            key: const Key('SDK-01-screen'),
          ),
          const Caption('Events'),
          Readout(
            '${recording.eventCount} events',
            key: const Key('SDK-01-events'),
          ),
          const Caption('Server'),
          Readout(Recording.serverUrl, key: const Key('SDK-01-server')),
          const Caption('Recording ID'),
          Readout(
            recording.recordingId.isEmpty ? '—' : recording.recordingId,
            key: const Key('SDK-01-recording-id'),
          ),
        ],
      ),
    );
  }
}

/// The three choices of SDK-02.
enum _Marker { none, mask, unmask }

/// SDK-02: one box with a text and a field, with no marker, `RRMask` or `RRUnmask`.
class Sdk02 extends StatefulWidget {
  const Sdk02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sdk02> createState() => _Sdk02State();
}

class _Sdk02State extends State<Sdk02> {
  _Marker _marker = _Marker.none;
  final TextEditingController _note = TextEditingController(
    text: 'Leave it with the neighbor at number 12',
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = MarkedBox(
      key: const Key('SDK-02-view'),
      children: <Widget>[
        const BodyLine('Order 1042 is on its way.', key: Key('SDK-02-text')),
        SetField(
          key: const Key('SDK-02-note'),
          set: widget.set,
          controller: _note,
          placeholder: 'Note for the driver',
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SetChoice<_Marker>(
          key: const Key('SDK-02-marker'),
          value: _marker,
          options: const <_Marker, String>{
            _Marker.none: 'None',
            _Marker.mask: 'Mask',
            _Marker.unmask: 'Unmask',
          },
          onChanged: (value) => setState(() => _marker = value),
        ),
        const SizedBox(height: 12),
        switch (_marker) {
          _Marker.none => box,
          _Marker.mask => RRMask(child: box),
          _Marker.unmask => RRUnmask(child: box),
        },
        Readout(
          'Marker on the box: ${switch (_marker) {
            _Marker.none => 'None',
            _Marker.mask => 'RRMask',
            _Marker.unmask => 'RRUnmask',
          }}',
          key: const Key('SDK-02-result'),
        ),
      ],
    );
  }
}

/// SDK-03: a marker inside the other marker, both ways round.
class Sdk03 extends StatefulWidget {
  const Sdk03({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sdk03> createState() => _Sdk03State();
}

class _Sdk03State extends State<Sdk03> {
  final TextEditingController _inMasked = TextEditingController(
    text: 'Blue, size M',
  );
  final TextEditingController _inUnmasked = TextEditingController(
    text: 'Gift wrap, please',
  );

  @override
  void dispose() {
    _inMasked.dispose();
    _inUnmasked.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Mask outside, Unmask inside'),
        RRMask(
          key: const Key('SDK-03-masked'),
          child: MarkedBox(
            children: <Widget>[
              const BodyLine('Masked: this line is to be hidden.'),
              RRUnmask(
                key: const Key('SDK-03-masked-unmasked'),
                child: MarkedBox(
                  inner: true,
                  children: <Widget>[
                    const BodyLine(
                      'Unmasked inside: this line is to be recorded as it is.',
                    ),
                    SetField(
                      key: const Key('SDK-03-unmasked-input'),
                      set: widget.set,
                      controller: _inMasked,
                      placeholder: 'Unmasked input',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Caption('Unmask outside, Mask inside'),
        RRUnmask(
          key: const Key('SDK-03-unmasked'),
          child: MarkedBox(
            children: <Widget>[
              const BodyLine('Unmasked: this line is to be recorded as it is.'),
              SetField(
                key: const Key('SDK-03-outer-input'),
                set: widget.set,
                controller: _inUnmasked,
                placeholder: 'Unmasked input',
              ),
              const RRMask(
                key: Key('SDK-03-unmasked-masked'),
                child: MarkedBox(
                  inner: true,
                  children: <Widget>[
                    BodyLine('Masked inside: this line is to be hidden.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const StatusLine(),
      ],
    );
  }
}

/// SDK-04: a custom event, a timeline marker and a full snapshot.
class Sdk04 extends StatefulWidget {
  const Sdk04({super.key});

  @override
  State<Sdk04> createState() => _Sdk04State();
}

class _Sdk04State extends State<Sdk04> {
  String _result = 'Nothing sent yet';

  void _sendCustomEvent() {
    final recording = Recording.instance;
    recording.addCustomEvent('demo-event', <String, Object?>{
      'source': 'catalog',
      'row': 'SDK-04',
    });
    setState(() {
      _result = recording.phase == RecordingPhase.recording
          ? 'Sent: custom event demo-event'
          : 'Nothing sent: there is no recording to send it to.';
    });
  }

  void _send(String what, void Function(Recording recording) call) {
    final recording = Recording.instance;
    call(recording);
    setState(() {
      _result = recording.phase == RecordingPhase.recording
          ? 'Sent: $what'
          : 'Nothing sent: there is no recording to send it to.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            SetButton(
              key: const Key('SDK-04-custom-event'),
              label: 'Custom event',
              filled: true,
              onPressed: _sendCustomEvent,
            ),
            SetButton(
              key: const Key('SDK-04-marker'),
              label: 'Timeline marker',
              onPressed: () => _send(
                'timeline marker',
                (recording) => recording.addTimelineMarker('Catalog marker'),
              ),
            ),
            SetButton(
              key: const Key('SDK-04-snapshot'),
              label: 'Full snapshot',
              onPressed: () => _send(
                'full snapshot',
                (recording) => recording.takeFullSnapshot(),
              ),
            ),
          ],
        ),
        Readout(_result, key: const Key('SDK-04-result')),
      ],
    );
  }
}

/// SDK-05: the newest calls to the recorder, inside `RRBlock`.
class Sdk05 extends StatelessWidget {
  const Sdk05({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return RRBlock(
      key: const Key('SDK-05-log'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 120),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ListenableBuilder(
              listenable: Recording.instance,
              builder: (context, _) {
                final recording = Recording.instance;
                final recent = recording.recent.take(12).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      '${recording.eventCount} events',
                      key: const Key('SDK-05-total'),
                      style: AppType.labelLarge.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recent.isEmpty ? 'No events yet.' : recent.join('\n'),
                      style: AppType.monospace.copyWith(
                        color: palette.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// SDK-06: writes the events of the recording to a file. The SDK has no export yet.
class Sdk06 extends StatelessWidget {
  const Sdk06({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: Key('SDK-06-export'),
          label: 'Export',
          filled: true,
          onPressed: null,
        ),
        Readout('Not exported yet', key: Key('SDK-06-result')),
        SizedBox(height: 10),
        PlatformNote(
          'Export is off: the Flutter SDK cannot write a recording to a file yet. When it '
          'can, the file is shared with the share sheet, or downloaded on the web.',
        ),
      ],
    );
  }
}
