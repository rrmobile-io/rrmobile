import React, { useState } from 'react';
import {
  KeyboardAvoidingView,
  Platform,
  SafeAreaView as CoreSafeAreaView,
  StyleSheet,
  Text,
  TextInput,
  View,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import {
  Edge,
  SafeAreaView,
  useSafeAreaInsets,
} from 'react-native-safe-area-context';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { DemoButton } from '../srf/parts';

// Row LAY-13 and the three screens it opens. The safe area belongs to a whole screen, so each
// sample is a screen of its own: two over the whole window, with no header, and one pushed.

export function WindowInsets() {
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  return (
    <Element
      id="LAY-13"
      title="Window insets"
      note="Android draws edge to edge, so the app's content runs under the system bars unless it keeps out of them. React Native's own SafeAreaView works on iOS only."
    >
      <Readout testID="LAY-13-insets">
        {`useSafeAreaInsets: top ${Math.round(insets.top)}, bottom ${Math.round(
          insets.bottom,
        )}, left ${Math.round(insets.left)}, right ${Math.round(insets.right)}`}
      </Readout>
      <SampleRow>
        <DemoButton
          testID="LAY-13-edge-open"
          label="Edge to edge, and each edges choice"
          onPress={() =>
            navigation.navigate('CatalogDemo', { id: 'LAY-13-edge' })
          }
        />
        <DemoButton
          testID="LAY-13-core-open"
          label="React Native's SafeAreaView"
          onPress={() =>
            navigation.navigate('CatalogDemo', { id: 'LAY-13-core' })
          }
        />
        <DemoButton
          testID="LAY-13-keyboard-open"
          label="KeyboardAvoidingView"
          onPress={() =>
            navigation.navigate('CatalogDemo', { id: 'LAY-13-keyboard' })
          }
        />
      </SampleRow>
    </Element>
  );
}

/** A label at the top or the bottom of the content, so it shows where the safe area ends. */
function EdgeMarker({ text, testID }: { text: string; testID: string }) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[styles.marker, { backgroundColor: colors.primary }]}
    >
      <Text style={[type.labelMedium, { color: colors.onPrimary }]}>
        {text}
      </Text>
    </View>
  );
}

const edgeChoices: { label: string; edges: Edge[] }[] = [
  { label: 'all', edges: ['top', 'right', 'bottom', 'left'] },
  { label: 'top', edges: ['top'] },
  { label: 'bottom', edges: ['bottom'] },
  { label: 'left and right', edges: ['left', 'right'] },
  { label: 'none', edges: [] },
];

/** LAY-13-edge: a background under the system bars, and content inside the chosen edges. */
export function EdgeToEdgeDemo() {
  const colors = useColors();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();
  const [choice, setChoice] = useState(0);
  return (
    <View
      testID="LAY-13-edge-background"
      style={[styles.fill, { backgroundColor: colors.accentContainer }]}
    >
      <SafeAreaView
        testID="LAY-13-edge-safe-area"
        edges={edgeChoices[choice].edges}
        style={[
          styles.fill,
          styles.dashed,
          { borderColor: colors.onAccentContainer },
        ]}
      >
        <EdgeMarker testID="LAY-13-edge-top" text="The top of the content" />
        <View style={styles.middle}>
          <View
            style={[
              styles.card,
              { backgroundColor: colors.surfaceContainerLowest },
            ]}
          >
            <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
              The colored background runs under the status bar and the home
              indicator. The dashed box is the library's SafeAreaView with the
              edges below.
            </Text>
            <Readout testID="LAY-13-edge-insets">
              {`insets: top ${Math.round(insets.top)}, bottom ${Math.round(
                insets.bottom,
              )}, left ${Math.round(insets.left)}, right ${Math.round(
                insets.right,
              )}`}
            </Readout>
            <Caption>edges</Caption>
            <SampleRow>
              {edgeChoices.map((option, index) => (
                <DemoButton
                  key={option.label}
                  testID={`LAY-13-edge-${option.label.replace(/ /g, '-')}`}
                  label={option.label}
                  filled={index === choice}
                  onPress={() => setChoice(index)}
                />
              ))}
            </SampleRow>
            <DemoButton
              testID="LAY-13-edge-close"
              label="Close"
              filled
              onPress={() => navigation.goBack()}
            />
          </View>
        </View>
        <EdgeMarker
          testID="LAY-13-edge-bottom"
          text="The bottom of the content"
        />
      </SafeAreaView>
    </View>
  );
}

/** LAY-13-core: React Native's own SafeAreaView, which pads on iOS only. */
export function CoreSafeAreaDemo() {
  const colors = useColors();
  const navigation = useNavigation();
  return (
    <View style={[styles.fill, { backgroundColor: colors.accentContainer }]}>
      <CoreSafeAreaView testID="LAY-13-core-safe-area" style={styles.fill}>
        <EdgeMarker testID="LAY-13-core-top" text="The top of the content" />
        <View style={styles.middle}>
          <View
            style={[
              styles.card,
              { backgroundColor: colors.surfaceContainerLowest },
            ]}
          >
            <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
              {Platform.OS === 'ios'
                ? "React Native's SafeAreaView (deprecated) pads its content by the safe area."
                : "React Native's SafeAreaView (deprecated) does nothing on Android: the two labels run under the system bars."}
            </Text>
            <DemoButton
              testID="LAY-13-core-close"
              label="Close"
              filled
              onPress={() => navigation.goBack()}
            />
          </View>
        </View>
        <EdgeMarker
          testID="LAY-13-core-bottom"
          text="The bottom of the content"
        />
      </CoreSafeAreaView>
    </View>
  );
}

const behaviors = ['padding', 'height', 'position'] as const;

/** LAY-13-keyboard: a field at the bottom that KeyboardAvoidingView keeps above the keyboard. */
export function KeyboardAvoidingDemo() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const [behavior, setBehavior] =
    useState<(typeof behaviors)[number]>('padding');
  const [note, setNote] = useState('');
  return (
    <KeyboardAvoidingView
      // A new behavior needs a new view: the one in place keeps the padding it added.
      key={behavior}
      testID="LAY-13-keyboard-view"
      behavior={behavior}
      // On iOS the screen starts below the status bar and the 44-point native header.
      keyboardVerticalOffset={Platform.OS === 'ios' ? insets.top + 44 : 0}
      style={[styles.fill, { backgroundColor: colors.background }]}
      contentContainerStyle={styles.fill}
    >
      <View style={[styles.fill, styles.keyboardPage]}>
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          Tap the field at the bottom. KeyboardAvoidingView keeps it above the
          keyboard, by the behavior chosen here.
        </Text>
        <Caption>behavior</Caption>
        <SampleRow>
          {behaviors.map(option => (
            <DemoButton
              key={option}
              testID={`LAY-13-keyboard-${option}`}
              label={option}
              filled={option === behavior}
              onPress={() => setBehavior(option)}
            />
          ))}
        </SampleRow>
        <View style={styles.fill} />
        <View
          style={[
            styles.bottomBar,
            {
              paddingBottom: 12 + insets.bottom,
              backgroundColor: colors.surfaceContainerLow,
            },
          ]}
        >
          <TextInput
            testID="LAY-13-keyboard-field"
            value={note}
            onChangeText={setNote}
            placeholder="A note for the driver"
            placeholderTextColor={colors.onSurfaceVariant}
            style={[
              type.bodyLarge,
              styles.field,
              {
                color: colors.onSurface,
                backgroundColor: colors.surfaceContainerHigh,
              },
            ]}
          />
        </View>
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  dashed: {
    borderWidth: 1,
    borderStyle: 'dashed',
  },
  marker: {
    alignItems: 'center',
    paddingVertical: 6,
  },
  middle: {
    flex: 1,
    justifyContent: 'center',
    padding: 24,
  },
  card: {
    padding: 16,
    gap: 8,
    borderRadius: radius.medium,
    alignItems: 'flex-start',
  },
  keyboardPage: {
    paddingTop: 16,
    paddingHorizontal: 20,
    gap: 8,
  },
  bottomBar: {
    marginHorizontal: -20,
    paddingTop: 12,
    paddingHorizontal: 20,
  },
  field: {
    paddingHorizontal: 12,
    paddingVertical: 10,
    borderRadius: radius.small,
  },
});
