import React from 'react';
import {
  PixelRatio,
  Pressable,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  View,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Recording, useRecording } from '../sdk/Recording';
import { radius } from '../theme/colors';
import { monospace, type } from '../theme/type';
import { ThemeMode, useColors, useSettings } from './Settings';

/** The settings sheet, which opens from the button at the top of every screen. */
export function SettingsScreen() {
  const colors = useColors();
  const settings = useSettings();
  const recording = useRecording();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();

  return (
    <ScrollView
      testID="SETTINGS"
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.page,
        { paddingBottom: 24 + insets.bottom },
      ]}
    >
      <Heading>Theme</Heading>
      <View
        style={[
          styles.segments,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        {(['system', 'light', 'dark'] as ThemeMode[]).map(mode => {
          const selected = settings.themeMode === mode;
          return (
            <Pressable
              key={mode}
              testID={`SETTINGS-theme-${mode}`}
              accessibilityRole="button"
              accessibilityState={{ selected }}
              onPress={() => settings.setThemeMode(mode)}
              style={[
                styles.segment,
                selected && { backgroundColor: colors.primary },
              ]}
            >
              <Text
                style={[
                  type.labelLarge,
                  { color: selected ? colors.onPrimary : colors.onSurface },
                ]}
              >
                {mode[0].toUpperCase() + mode.slice(1)}
              </Text>
            </Pressable>
          );
        })}
      </View>

      <Heading>Layout</Heading>
      <View style={styles.line}>
        <Text
          style={[type.bodyLarge, styles.lineText, { color: colors.onSurface }]}
        >
          Right to left
        </Text>
        <Switch
          testID="SETTINGS-rtl"
          value={settings.rightToLeft}
          onValueChange={settings.setRightToLeft}
        />
      </View>
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        {settings.directionPending
          ? 'Close the app and open it again to lay it out in the new direction.'
          : 'React Native lays out in a new direction from its next start, so the app starts again.'}
      </Text>

      <Heading>Text size</Heading>
      <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
        {`The phone's font scale: ${PixelRatio.getFontScale().toFixed(2)}`}
      </Text>
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        React Native follows the phone's text size, and an app cannot set its
        own. Change it in the phone's settings.
      </Text>

      <Heading>Recording</Heading>
      <Text
        testID="SETTINGS-status"
        style={[type.bodyMedium, { color: colors.onSurface }]}
      >
        {Recording.statusText(recording)}
      </Text>
      <Text
        style={[
          monospace,
          styles.screenName,
          { color: colors.onSurfaceVariant },
        ]}
      >
        {`Screen: ${recording.screenName || '—'}`}
      </Text>
      <View style={styles.buttons}>
        <SmallButton
          testID="SDK-01-start"
          label="Start"
          onPress={Recording.start}
        />
        <SmallButton
          testID="SDK-01-pause"
          label="Pause"
          onPress={Recording.pause}
        />
        <SmallButton
          testID="SDK-01-resume"
          label="Resume"
          onPress={Recording.resume}
        />
        <SmallButton
          testID="SDK-01-stop"
          label="Stop"
          onPress={Recording.stop}
        />
      </View>
      <View style={styles.buttons}>
        <SmallButton
          testID="SETTINGS-custom-event"
          label="Send a custom event"
          onPress={() =>
            Recording.addCustomEvent('settings-button', { from: 'settings' })
          }
        />
      </View>

      <Pressable
        testID="SETTINGS-done"
        accessibilityRole="button"
        onPress={() => navigation.goBack()}
        style={[styles.done, { backgroundColor: colors.primary }]}
      >
        <Text style={[type.labelLarge, { color: colors.onPrimary }]}>Done</Text>
      </Pressable>
    </ScrollView>
  );
}

function Heading({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  return (
    <Text
      style={[
        type.titleSmall,
        styles.heading,
        { color: colors.onSurfaceVariant },
      ]}
    >
      {children}
    </Text>
  );
}

function SmallButton({
  testID,
  label,
  onPress,
}: {
  testID: string;
  label: string;
  onPress: () => void;
}) {
  const colors = useColors();
  return (
    <Pressable
      testID={testID}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        styles.smallButton,
        { borderColor: colors.outline },
        pressed && { backgroundColor: colors.surfaceContainerHigh },
      ]}
    >
      <Text style={[type.labelLarge, { color: colors.onSurface }]}>
        {label}
      </Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  page: {
    padding: 24,
    gap: 8,
  },
  heading: {
    marginTop: 16,
    textTransform: 'uppercase',
    letterSpacing: 1,
  },
  segments: {
    flexDirection: 'row',
    borderRadius: radius.small,
    padding: 3,
  },
  segment: {
    flex: 1,
    alignItems: 'center',
    paddingVertical: 8,
    borderRadius: radius.small - 3,
  },
  line: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  lineText: {
    flex: 1,
  },
  screenName: {
    fontSize: 13,
  },
  buttons: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  smallButton: {
    paddingHorizontal: 14,
    paddingVertical: 8,
    borderRadius: radius.extraLarge,
    borderWidth: 1,
  },
  done: {
    marginTop: 24,
    alignItems: 'center',
    paddingVertical: 14,
    borderRadius: radius.extraLarge,
  },
});
