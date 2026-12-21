import React, { useState } from 'react';
import {
  Alert,
  I18nManager,
  PixelRatio,
  Platform,
  PlatformColor,
  StyleSheet,
  Text,
  useColorScheme,
  useWindowDimensions,
  View,
} from 'react-native';
import { useTheme } from '@react-navigation/native';
import DateTimePicker, {
  DateTimePickerAndroid,
} from '@react-native-community/datetimepicker';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { ThemeMode, useColors, useSettings } from '../../../settings/Settings';
import type { Palette } from '../../../theme/colors';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { Block, DemoButton, SwitchLine } from '../srf/parts';

// Rows THM-01 to THM-04: the native theme, light and dark, the font scale and the direction.

const majorVersion = Number(String(Platform.Version).split('.')[0]);

// MARK: THM-01

export function NativeTheme() {
  const colors = useColors();
  const [on, setOn] = useState(true);
  const [date, setDate] = useState(new Date(2026, 10, 2));
  const [alertResult, setAlertResult] = useState('not shown yet');

  const look =
    Platform.OS === 'ios'
      ? `iOS ${Platform.Version}: ${
          majorVersion >= 26 ? 'Liquid Glass' : 'the older look'
        }`
      : `Android API ${Platform.Version}: Theme.AppCompat.DayNight.NoActionBar`;

  const showAlert = () =>
    Alert.alert('Remove the item?', 'Linen Button Midi leaves your bag.', [
      { text: 'Keep', style: 'cancel', onPress: () => setAlertResult('Keep') },
      {
        text: 'Remove',
        style: 'destructive',
        onPress: () => setAlertResult('Remove'),
      },
    ]);

  return (
    <Element
      id="THM-01"
      title="MaterialTheme and MaterialExpressiveTheme"
      note="The native theme in force, and the parts native code draws with it. Android uses the AppCompat DayNight theme in styles.xml. iOS draws Liquid Glass from iOS 26, unless the Info.plist key UIDesignRequiresCompatibility is set, which this app does not set. The header above this page is native too."
    >
      <Readout testID="THM-01-look">{look}</Readout>
      {Platform.OS === 'ios' ? (
        <Readout>UIDesignRequiresCompatibility: not set</Readout>
      ) : null}
      <View
        style={[styles.panel, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <SwitchLine
          testID="THM-01-switch"
          label="A Switch"
          value={on}
          onValueChange={setOn}
        />
        <SampleRow>
          <DemoButton
            testID="THM-01-alert"
            label="Show an Alert"
            onPress={showAlert}
          />
          {Platform.OS === 'android' ? (
            <DemoButton
              testID="THM-01-date"
              label="Open the date picker"
              onPress={() =>
                DateTimePickerAndroid.open({
                  value: date,
                  mode: 'date',
                  onValueChange: (_event, picked) => setDate(picked),
                })
              }
            />
          ) : null}
        </SampleRow>
        {Platform.OS === 'ios' ? (
          <View style={styles.pickerLine}>
            <Text style={[type.bodyLarge, { color: colors.onSurface }]}>
              A date picker
            </Text>
            <DateTimePicker
              testID="THM-01-date"
              value={date}
              mode="date"
              display="compact"
              onValueChange={(_event, picked) => setDate(picked)}
            />
          </View>
        ) : null}
      </View>
      <Readout testID="THM-01-result">
        {`alert: ${alertResult}; date: ${date.toDateString()}`}
      </Readout>
    </Element>
  );
}

// MARK: THM-02

const swatchNames: (keyof Palette)[] = [
  'background',
  'surfaceContainer',
  'primary',
  'accent',
  'accentContainer',
  'error',
];

// Colors Android 12 and newer take from the wallpaper.
const wallpaperColors = [
  'system_accent1_500',
  'system_accent1_100',
  'system_accent2_500',
  'system_accent3_500',
  'system_neutral1_500',
  'system_neutral2_100',
];

function Swatch({
  testID,
  name,
  color,
}: {
  testID?: string;
  name: string;
  color: React.ComponentProps<typeof View>['style'];
}) {
  const colors = useColors();
  return (
    <View testID={testID} style={styles.swatch}>
      <View
        style={[
          styles.swatchColor,
          { borderColor: colors.outlineVariant },
          color,
        ]}
      />
      <Text
        numberOfLines={1}
        style={[type.labelSmall, { color: colors.onSurfaceVariant }]}
      >
        {name}
      </Text>
    </View>
  );
}

export function LightAndDark() {
  const colors = useColors();
  const settings = useSettings();
  const scheme = useColorScheme();
  const navigationTheme = useTheme();
  const modes: ThemeMode[] = ['system', 'light', 'dark'];
  const hasWallpaperColors = Platform.OS === 'android' && majorVersion >= 31;
  return (
    <Element
      id="THM-02"
      title="Light, dark and dynamic color"
      note="Appearance.setColorScheme switches the whole app at run time, native views included; the settings sheet has the same three buttons. React Navigation's theme follows."
    >
      <SampleRow>
        {modes.map(mode => (
          <DemoButton
            key={mode}
            testID={`THM-02-theme-${mode}`}
            label={mode[0].toUpperCase() + mode.slice(1)}
            filled={settings.themeMode === mode}
            onPress={() => settings.setThemeMode(mode)}
          />
        ))}
      </SampleRow>
      <Readout testID="THM-02-scheme">
        {`useColorScheme: ${scheme ?? 'unknown'}; the app's setting: ${
          settings.themeMode
        }`}
      </Readout>
      <Readout testID="THM-02-navigation">
        {`React Navigation theme: dark ${
          navigationTheme.dark ? 'true' : 'false'
        }, card ${navigationTheme.colors.card}`}
      </Readout>
      <Caption>Six of the app's colors in this scheme</Caption>
      <View testID="THM-02-swatches" style={styles.swatches}>
        {swatchNames.map(name => (
          <Swatch
            key={name}
            name={name}
            color={{ backgroundColor: colors[name] }}
          />
        ))}
      </View>
      <Caption>
        Wallpaper colors with PlatformColor, Android 12 and newer
      </Caption>
      {hasWallpaperColors ? (
        <View testID="THM-02-wallpaper" style={styles.swatches}>
          {wallpaperColors.map(name => (
            <Swatch
              key={name}
              name={name}
              color={{
                backgroundColor: PlatformColor(`@android:color/${name}`),
              }}
            />
          ))}
        </View>
      ) : Platform.OS === 'android' ? (
        <Readout>{`Android API ${Platform.Version} has no wallpaper colors.`}</Readout>
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
    </Element>
  );
}

// MARK: THM-03

export function FontScale() {
  const colors = useColors();
  const window = useWindowDimensions();
  const body = [type.bodyLarge, { color: colors.onSurface }];
  return (
    <Element
      id="THM-03"
      title="Font scale"
      note="The phone's text size sets the scale, not the app. Every Text follows it, unless it turns allowFontScaling off or caps it with maxFontSizeMultiplier."
    >
      <Readout testID="THM-03-scale">
        {`PixelRatio.getFontScale(): ${PixelRatio.getFontScale().toFixed(2)}`}
      </Readout>
      <Readout testID="THM-03-window">
        {`useWindowDimensions().fontScale: ${window.fontScale.toFixed(2)}`}
      </Readout>
      <Caption>Follows the scale</Caption>
      <Text testID="THM-03-follows" style={body}>
        Order 1042 arrives on Tuesday.
      </Text>
      <Caption>maxFontSizeMultiplier 1.2</Caption>
      <Text testID="THM-03-capped" maxFontSizeMultiplier={1.2} style={body}>
        Order 1042 arrives on Tuesday.
      </Text>
      <Caption>allowFontScaling false: always the same size</Caption>
      <Text testID="THM-03-fixed" allowFontScaling={false} style={body}>
        Order 1042 arrives on Tuesday.
      </Text>
      <Caption>The app's type scale, at the scale in force</Caption>
      <View testID="THM-03-steps" style={styles.steps}>
        {(
          [
            'headlineSmall',
            'titleMedium',
            'bodyLarge',
            'bodySmall',
            'labelSmall',
          ] as const
        ).map(name => (
          <Text key={name} style={[type[name], { color: colors.onSurface }]}>
            {name}
          </Text>
        ))}
      </View>
    </Element>
  );
}

// MARK: THM-04

function DirectionCard() {
  const colors = useColors();
  return (
    <View
      testID="THM-04-card"
      style={[styles.card, { backgroundColor: colors.surfaceContainerLow }]}
    >
      <View style={styles.cardRow}>
        <Ionicons name="cube" size={20} color={colors.accent} />
        <View style={styles.fill}>
          <Text style={[type.titleSmall, { color: colors.onSurface }]}>
            Order 1042
          </Text>
          <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
            Arrives on Tuesday
          </Text>
        </View>
        <Text style={[type.titleSmall, { color: colors.onSurface }]}>
          $77.50
        </Text>
        <Ionicons
          name="chevron-forward"
          size={16}
          color={colors.onSurfaceVariant}
          style={styles.forward}
        />
      </View>
      <View
        style={[
          styles.track,
          { backgroundColor: colors.surfaceContainerHighest },
        ]}
      >
        <View style={[styles.progress, { backgroundColor: colors.primary }]} />
      </View>
      <View style={styles.cardRow}>
        <Text style={[type.labelMedium, { color: colors.onSurface }]}>
          Track the parcel
        </Text>
        <Ionicons
          name="arrow-forward"
          size={14}
          color={colors.onSurface}
          style={styles.forward}
        />
      </View>
    </View>
  );
}

export function LayoutDirection() {
  const settings = useSettings();
  return (
    <Element
      id="THM-04"
      title="Layout direction"
      note="I18nManager.forceRTL changes the direction from the next start, so the app reloads. Rows turn around and text starts on the right; the arrows here are turned by the app."
    >
      <Readout testID="THM-04-direction">
        {`I18nManager.isRTL: ${I18nManager.isRTL ? 'true' : 'false'}`}
      </Readout>
      <SwitchLine
        testID="THM-04-rtl"
        label="Right to left, for the whole app"
        value={settings.rightToLeft}
        onValueChange={settings.setRightToLeft}
      />
      {settings.directionPending ? (
        <Readout testID="THM-04-pending">
          Close the app and open it again to lay it out in the new direction.
        </Readout>
      ) : null}
      <Caption>A card that follows the direction</Caption>
      <DirectionCard />
      <Caption>
        A row of three, first to last, in the direction in force
      </Caption>
      <SampleRow>
        <Block testID="THM-04-first" label="1 first" tone="strong" />
        <Block label="2" tone="accent" />
        <Block label="3 last" />
      </SampleRow>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  panel: {
    alignSelf: 'stretch',
    gap: 12,
    padding: 12,
    borderRadius: radius.small,
  },
  pickerLine: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  swatches: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  swatch: {
    width: 104,
    gap: 4,
  },
  swatchColor: {
    height: 40,
    borderRadius: radius.extraSmall,
    borderWidth: 1,
  },
  steps: {
    gap: 6,
  },
  card: {
    alignSelf: 'stretch',
    gap: 10,
    padding: 12,
    borderRadius: radius.small,
  },
  cardRow: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  forward: {
    transform: [{ scaleX: I18nManager.isRTL ? -1 : 1 }],
  },
  track: {
    height: 4,
    borderRadius: 2,
    overflow: 'hidden',
  },
  progress: {
    width: '30%',
    height: '100%',
  },
});
