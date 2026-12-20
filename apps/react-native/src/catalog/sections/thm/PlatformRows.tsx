import React, { useState } from 'react';
import {
  DevMenu,
  PixelRatio,
  Platform,
  StyleSheet,
  Switch,
  Text,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { DemoButton } from '../srf/parts';
import { PlatformTree } from './PlatformTree';

// Rows THM-R01 to THM-R03: trees that differ by platform, pixel density, and the overlays of a
// debug build.

// MARK: THM-R01

export function PlatformBranches() {
  const colors = useColors();
  const [on, setOn] = useState(false);
  return (
    <Element
      id="THM-R01"
      title="Platform-specific branches"
      note="Three ways to build a different tree on each platform. The recording of each phone differs on purpose."
    >
      <Caption>
        {"Platform.OS === 'ios': a switch on iOS, a text on Android"}
      </Caption>
      {Platform.OS === 'ios' ? (
        <View testID="THM-R01-os" style={styles.line}>
          <Text
            style={[type.bodyMedium, styles.fill, { color: colors.onSurface }]}
          >
            iOS: a Switch
          </Text>
          <Switch testID="THM-R01-os-switch" value={on} onValueChange={setOn} />
        </View>
      ) : (
        <Text
          testID="THM-R01-os"
          style={[type.bodyMedium, { color: colors.onSurface }]}
        >
          Android: a Text in place of the iOS switch
        </Text>
      )}
      <Caption>Platform.select: a different icon, and different styles</Caption>
      <View
        testID="THM-R01-select"
        style={[
          styles.selected,
          Platform.select({
            ios: { backgroundColor: colors.surfaceContainerHigh },
            android: { borderColor: colors.outline, borderWidth: 1 },
          }),
        ]}
      >
        {Platform.select({
          ios: (
            <Ionicons name="logo-apple" size={20} color={colors.onSurface} />
          ),
          android: (
            <Ionicons name="logo-android" size={20} color={colors.onSurface} />
          ),
        })}
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          {Platform.select({
            ios: 'Selected for iOS',
            android: 'Selected for Android',
          })}
        </Text>
      </View>
      <Caption>
        A file for each platform: PlatformTree.ios.tsx and
        PlatformTree.android.tsx
      </Caption>
      <PlatformTree />
    </Element>
  );
}

// MARK: THM-R02

export function PixelDensity() {
  const colors = useColors();
  const ratio = PixelRatio.get();
  const widths = [
    { label: 'hairlineWidth', width: StyleSheet.hairlineWidth },
    { label: `1 / ${ratio}`, width: 1 / ratio },
    { label: '0.5', width: 0.5 },
    { label: '1', width: 1 },
    { label: '2', width: 2 },
  ];
  return (
    <Element
      id="THM-R02"
      title="Pixel density"
      note="Layout is in points; the phone draws in pixels. A hairline is one pixel at the density in force."
    >
      <Readout testID="THM-R02-ratio">{`PixelRatio.get(): ${ratio}`}</Readout>
      <Readout testID="THM-R02-round">
        {`roundToNearestPixel(10.3): ${PixelRatio.roundToNearestPixel(10.3)}`}
      </Readout>
      <Readout testID="THM-R02-pixels">
        {`getPixelSizeForLayoutSize(100): ${PixelRatio.getPixelSizeForLayoutSize(
          100,
        )}`}
      </Readout>
      <Readout testID="THM-R02-hairline">
        {`StyleSheet.hairlineWidth: ${StyleSheet.hairlineWidth.toFixed(4)}`}
      </Readout>
      <Caption>Lines of each width</Caption>
      <View testID="THM-R02-lines" style={styles.lines}>
        {widths.map(item => (
          <View key={item.label} style={styles.lineRow}>
            <Text
              style={[
                type.labelSmall,
                styles.lineLabel,
                { color: colors.onSurfaceVariant },
              ]}
            >
              {item.label}
            </Text>
            <View
              style={[
                styles.sampleLine,
                { height: item.width, backgroundColor: colors.onSurface },
              ]}
            />
          </View>
        ))}
      </View>
    </Element>
  );
}

// MARK: THM-R03

export function DevelopmentOverlays() {
  const [count, setCount] = useState(0);
  if (!__DEV__) {
    return (
      <Element
        id="THM-R03"
        title="Development overlays"
        note="A release build has no LogBox, no error screen and no dev menu. Run a debug build to see them."
      >
        <Readout testID="THM-R03-release">This is a release build.</Readout>
      </Element>
    );
  }
  return (
    <Element
      id="THM-R03"
      title="Development overlays"
      note="Drawn by React Native in a debug build only, over the app: a LogBox notice for a warning and an error, a full error screen for an error that is not caught, and the dev menu."
    >
      <SampleRow>
        <DemoButton
          testID="THM-R03-warn"
          label="console.warn"
          onPress={() => {
            setCount(value => value + 1);
            console.warn(`THM-R03: a warning from the catalog (${count + 1})`);
          }}
        />
        <DemoButton
          testID="THM-R03-error"
          label="console.error"
          onPress={() => {
            setCount(value => value + 1);
            console.error(`THM-R03: an error from the catalog (${count + 1})`);
          }}
        />
        <DemoButton
          testID="THM-R03-throw"
          label="Throw an error"
          onPress={() => {
            // Thrown outside the press handler, so nothing catches it and LogBox shows its screen.
            setTimeout(() => {
              throw new Error('THM-R03: an error nothing catches');
            }, 0);
          }}
        />
        <DemoButton
          testID="THM-R03-dev-menu"
          label="Dev menu"
          onPress={() => DevMenu.show()}
        />
      </SampleRow>
      <Readout testID="THM-R03-count">{`messages sent: ${count}`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  line: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    alignItems: 'center',
  },
  selected: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    padding: 10,
    borderRadius: radius.small,
  },
  lines: {
    alignSelf: 'stretch',
    gap: 10,
  },
  lineRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  lineLabel: {
    width: 96,
  },
  sampleLine: {
    flex: 1,
  },
});
