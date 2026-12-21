import React, { useState } from 'react';
import { StyleSheet, Text, TextInput, View, ViewProps } from 'react-native';
import { useNavigation } from '@react-navigation/native';
import SegmentedControl from '@react-native-segmented-control/segmented-control';
import { Recording, serverUrl, useRecording } from '../../../sdk/Recording';
import { RRBlock, RRMask, RRUnmask } from '../../../sdk/Markers';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { DemoButton } from '../srf/parts';

// Rows SDK-01 to SDK-07: the controls of the SDK under test, as in apps/android and apps/ios.
// Every call goes to src/sdk/Recording.ts, the one file that talks to the SDK, and every marker
// comes from src/sdk/Markers.tsx.

/** The state of the recording, in one line. */
export function StatusLine({ testID }: { testID?: string }) {
  const colors = useColors();
  const recording = useRecording();
  return (
    <Text
      testID={testID}
      style={[type.bodySmall, { color: colors.onSurfaceVariant }]}
    >
      {Recording.statusText(recording)}
    </Text>
  );
}

/** A text field in the app's style. */
export function Field({
  testID,
  value,
  onChangeText,
  placeholder,
}: {
  testID: string;
  value: string;
  onChangeText: (text: string) => void;
  placeholder: string;
}) {
  const colors = useColors();
  return (
    <TextInput
      testID={testID}
      value={value}
      onChangeText={onChangeText}
      placeholder={placeholder}
      placeholderTextColor={colors.onSurfaceVariant}
      style={[
        type.bodyLarge,
        styles.field,
        { color: colors.onSurface, borderColor: colors.outline },
      ]}
    />
  );
}

/** A bordered box that holds one marker's content. */
function useBox() {
  const colors = useColors();
  return [styles.box, { borderColor: colors.outline }];
}

// MARK: SDK-01

export function SessionControl() {
  const colors = useColors();
  const recording = useRecording();
  return (
    <Element
      id="SDK-01"
      title="Start, pause, resume, stop"
      note="Pause closes the recording for now, and Resume carries on under the same recording. After Stop, the next Start begins a new recording. The settings sheet has the same four buttons."
    >
      <Text
        testID="SDK-01-status"
        style={[type.titleSmall, { color: colors.onSurface }]}
      >
        {Recording.statusText(recording)}
      </Text>
      {/* The settings sheet uses SDK-01-start and the like, so the row's buttons take -row-. */}
      <SampleRow>
        <DemoButton
          testID="SDK-01-row-start"
          label="Start"
          filled
          onPress={Recording.start}
        />
        <DemoButton
          testID="SDK-01-row-pause"
          label="Pause"
          onPress={Recording.pause}
        />
        <DemoButton
          testID="SDK-01-row-resume"
          label="Resume"
          onPress={Recording.resume}
        />
        <DemoButton
          testID="SDK-01-row-stop"
          label="Stop"
          onPress={Recording.stop}
        />
      </SampleRow>
      <Caption>Recordings are sent to</Caption>
      <Readout testID="SDK-01-server">{serverUrl()}</Readout>
      <Caption>Recording ID</Caption>
      <Readout testID="SDK-01-recording-id">
        {recording.recordingId || 'none yet'}
      </Readout>
      <Caption>Screen name</Caption>
      <Readout testID="SDK-01-screen">{recording.screenName || '—'}</Readout>
    </Element>
  );
}

// MARK: SDK-02

type Marker = 'None' | 'Mask' | 'Unmask';
const markers: Marker[] = ['None', 'Mask', 'Unmask'];

/** The plain View the box gets when it carries no marker. */
function NoMarker(props: ViewProps) {
  return <View collapsable={false} {...props} />;
}

export function MarkerOnOneView() {
  const colors = useColors();
  const box = useBox();
  const [marker, setMarker] = useState<Marker>('None');
  const [note, setNote] = useState('Leave it with the neighbor at number 12');
  const Box = { None: NoMarker, Mask: RRMask, Unmask: RRUnmask }[marker];
  return (
    <Element
      id="SDK-02"
      title="Mask this view, unmask this view"
      note="A marker tells the recorder what to do with one view and everything in it: RRMask hides its text and what is typed, RRUnmask records both as they are."
    >
      <SegmentedControl
        testID="SDK-02-marker"
        style={styles.segments}
        values={markers}
        selectedIndex={markers.indexOf(marker)}
        onValueChange={value => setMarker(value as Marker)}
      />
      <Box testID="SDK-02-view" style={box}>
        <Text
          testID="SDK-02-text"
          style={[type.bodyLarge, { color: colors.onSurface }]}
        >
          Order 1042 is on its way.
        </Text>
        <Field
          testID="SDK-02-note"
          value={note}
          onChangeText={setNote}
          placeholder="Note for the driver"
        />
      </Box>
      <Readout testID="SDK-02-result">{`marker on the box: ${marker}`}</Readout>
    </Element>
  );
}

// MARK: SDK-03

export function NestedMarkers() {
  const colors = useColors();
  const box = useBox();
  const [inMasked, setInMasked] = useState('Blue, size M');
  const [inUnmasked, setInUnmasked] = useState('Gift wrap, please');
  const line = (text: string) => (
    <Text style={[type.bodyMedium, { color: colors.onSurface }]}>{text}</Text>
  );
  return (
    <Element
      id="SDK-03"
      title="Nested overrides"
      note="A marker holds for everything inside its view, until a view inside carries the other marker."
    >
      <Caption>Mask outside, Unmask inside</Caption>
      <RRMask testID="SDK-03-masked" style={box}>
        {line('Masked: this line is to be hidden.')}
        <RRUnmask testID="SDK-03-masked-unmasked" style={[box, styles.inner]}>
          {line('Unmasked inside: this line is to be recorded as it is.')}
          <Field
            testID="SDK-03-unmasked-input"
            value={inMasked}
            onChangeText={setInMasked}
            placeholder="Unmasked input"
          />
        </RRUnmask>
      </RRMask>
      <Caption>Unmask outside, Mask inside</Caption>
      <RRUnmask testID="SDK-03-unmasked" style={box}>
        {line('Unmasked: this line is to be recorded as it is.')}
        <Field
          testID="SDK-03-outer-input"
          value={inUnmasked}
          onChangeText={setInUnmasked}
          placeholder="Unmasked input"
        />
        <RRMask testID="SDK-03-unmasked-masked" style={[box, styles.inner]}>
          {line('Masked inside: this line is to be hidden.')}
        </RRMask>
      </RRUnmask>
      <StatusLine />
    </Element>
  );
}

// MARK: SDK-04

export function CustomEvents() {
  const recording = useRecording();
  const [result, setResult] = useState('Nothing sent yet');
  const send = (name: string, action: () => void) => {
    action();
    setResult(
      recording.phase === 'recording'
        ? `Sent: ${name}`
        : 'Nothing sent: there is no recording to send it to.',
    );
  };
  return (
    <Element
      id="SDK-04"
      title="Send custom event"
      note="A custom event carries a tag and a payload of the app's own. A timeline marker is an annotation, which a player shows on its timeline. A full snapshot can be asked for at any time."
    >
      <SampleRow>
        <DemoButton
          testID="SDK-04-custom-event"
          label="Custom event"
          filled
          onPress={() =>
            send('custom event demo-event', () =>
              Recording.addCustomEvent('demo-event', {
                source: 'catalog',
                row: 'SDK-04',
              }),
            )
          }
        />
        <DemoButton
          testID="SDK-04-marker"
          label="Timeline marker"
          onPress={() =>
            send('timeline marker', () =>
              Recording.addTimelineMarker('SDK-04 marker'),
            )
          }
        />
        <DemoButton
          testID="SDK-04-snapshot"
          label="Full snapshot"
          onPress={() =>
            send('request for a full snapshot', Recording.takeFullSnapshot)
          }
        />
      </SampleRow>
      <Readout testID="SDK-04-result">{result}</Readout>
    </Element>
  );
}

// MARK: SDK-05

export function LiveEventLog() {
  const colors = useColors();
  const recording = useRecording();
  return (
    <Element
      id="SDK-05"
      title="Live event log"
      note="The newest calls to the recorder, newest first. The log is inside RRBlock, so that it is recorded as a placeholder: without that, every new line would be a change to record, and the log would record itself without end."
    >
      <RRBlock
        testID="SDK-05-log"
        style={[styles.log, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Text
          testID="SDK-05-total"
          style={[type.labelLarge, { color: colors.onSurface }]}
        >
          {`${recording.eventCount} events`}
        </Text>
        <Text
          style={[
            monospace,
            styles.logText,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {recording.recent.length
            ? recording.recent.slice(0, 12).join('\n')
            : 'No events yet.'}
        </Text>
      </RRBlock>
    </Element>
  );
}

// MARK: SDK-06

export function ExportSession() {
  return (
    <Element
      id="SDK-06"
      title="Export session"
      note="Writes the events of the current recording to a file, one wireframe-format event per line. That is what the converter reads. Not built in this app: the React Native SDK keeps no events in JavaScript, and every recording is in the collector service."
    >
      <DemoButton testID="SDK-06-export" label="Export" filled disabled />
      <Readout testID="SDK-06-result">
        Not exported: see the recording in the collector service
      </Readout>
    </Element>
  );
}

// MARK: SDK-07

export function StressTestRow() {
  const navigation = useNavigation();
  return (
    <Element
      id="SDK-07"
      title="Stress test"
      note="A screen where everything moves at once: loops, a spinner, an endless bar and a list that scrolls by itself. With the SDK, it shows how many events the recorder emits."
    >
      <DemoButton
        testID="SDK-07-open"
        label="Open the stress test"
        filled
        onPress={() =>
          navigation.navigate('CatalogDemo', { id: 'SDK-07-stress' })
        }
      />
    </Element>
  );
}

const styles = StyleSheet.create({
  segments: {
    alignSelf: 'stretch',
  },
  box: {
    alignSelf: 'stretch',
    gap: 8,
    padding: 16,
    borderWidth: 1,
    borderStyle: 'dashed',
    borderRadius: radius.small,
  },
  inner: {
    padding: 12,
  },
  field: {
    alignSelf: 'stretch',
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderWidth: 1,
    borderRadius: radius.small,
  },
  log: {
    alignSelf: 'stretch',
    minHeight: 120,
    gap: 6,
    padding: 12,
    borderRadius: radius.small,
  },
  logText: {
    fontSize: 12,
  },
});
