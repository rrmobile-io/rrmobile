import React, { useState } from 'react';
import { Platform, Pressable, StyleSheet, Text, View } from 'react-native';
import { Caption, Element, Readout } from '../../components/Element';
import DemoNativeCircles from '../../../native/DemoNativeCirclesNativeComponent';
import DemoNativeLabel from '../../../native/DemoNativeLabelNativeComponent';
import DemoNativeScreens from '../../../native/NativeDemoNativeScreens';
import { SettingsProvider, useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { DemoButton } from '../gfx/parts';

// Rows PLC-01 and PLC-09: native code of the app's own, in android/ and ios/. PLC-01 places two
// native views in a React Native screen; PLC-09 places a second React Native root in a native
// screen.

/** The name a second React Native root is registered under, in index.js (PLC-09). */
export const embeddedRootName = 'RRMobileDemoEmbedded';

const isAndroid = Platform.OS === 'android';

export function NativeViewsRow() {
  const colors = useColors();
  const [shift, setShift] = useState(0);
  return (
    <Element
      id="PLC-01"
      title="AndroidView"
      note={
        isAndroid
          ? "Two views written in the app's Kotlin and used from TypeScript through codegen: a TextView, and a View that draws five circles in onDraw. A tap on the circles moves their colors along and sends an event. Inside the second there are no views to read, only what onDraw paints."
          : "Two views written in the app's own native code and used from TypeScript through codegen: a UILabel, and a UIView in Swift that draws five circles in draw(_:). A tap on the circles moves their colors along and sends an event. Inside the second there are no views to read, only what draw(_:) paints."
      }
    >
      <Caption>{isAndroid ? 'A TextView' : 'A UILabel'}</Caption>
      <DemoNativeLabel
        testID="PLC-01-text"
        text="This text is drawn by a native text view of the app's own."
        textColor={colors.onSurface}
        fontSize={16}
        style={styles.label}
      />
      <Caption>
        {isAndroid
          ? 'A View that overrides onDraw'
          : 'A UIView that overrides draw(_:)'}
      </Caption>
      <DemoNativeCircles
        testID="PLC-01-canvas"
        colors={[
          colors.accent,
          colors.primary,
          colors.outline,
          colors.accentContainer,
          colors.secondary,
        ]}
        onShift={event => setShift(event.nativeEvent.shift)}
        style={styles.circles}
      />
      <Readout testID="PLC-01-shift">
        {shift === 0
          ? 'Not tapped yet'
          : `Colors moved ${shift} ${shift === 1 ? 'place' : 'places'}`}
      </Readout>
    </Element>
  );
}

export function EmbeddingRow() {
  const [result, setResult] = useState('not opened yet');
  const open = async () => {
    const closed = await DemoNativeScreens.openEmbeddingScreen();
    setResult(`closed by ${closed.closedBy}`);
  };
  return (
    <Element
      id="PLC-09"
      title="React Native inside a native screen"
      note={
        isAndroid
          ? 'An Activity written in Kotlin, with a Toolbar, a TextView and a Button around a second React Native root. React Navigation knows nothing of the screen; the root inside it is React Native again.'
          : 'A UIViewController written in Swift, with a navigation bar, a UILabel and a UIButton around a second React Native root. React Navigation knows nothing of the screen; the root inside it is React Native again.'
      }
    >
      <DemoButton
        testID="PLC-09-open"
        title="Open the native screen"
        onPress={open}
      />
      <Readout testID="PLC-09-result">{`Screen: ${result}`}</Readout>
    </Element>
  );
}

/**
 * The second React Native root of PLC-09, which native code starts inside its own screen. It
 * shares the JavaScript runtime with the app but not its React tree, so it has a settings
 * provider of its own; the color scheme still follows the app's.
 */
export function EmbeddedRoot() {
  return (
    <SettingsProvider>
      <EmbeddedCard />
    </SettingsProvider>
  );
}

function EmbeddedCard() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <View
      testID="PLC-09-root"
      style={[styles.root, { backgroundColor: colors.surfaceContainer }]}
    >
      <Text style={[type.titleMedium, { color: colors.onSurface }]}>
        A second React Native root
      </Text>
      <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
        {`Registered as ${embeddedRootName} with AppRegistry and started by native code. It runs in the app's JavaScript, in a React tree of its own.`}
      </Text>
      <Pressable
        testID="PLC-09-root-count"
        accessibilityRole="button"
        onPress={() => setTaps(count => count + 1)}
        style={({ pressed }) => [
          styles.rootButton,
          {
            backgroundColor: pressed ? colors.primaryContainer : colors.primary,
          },
        ]}
      >
        <Text style={[type.labelLarge, { color: colors.onPrimary }]}>
          Count a tap
        </Text>
      </Pressable>
      <Readout testID="PLC-09-root-taps">{`taps: ${taps}`}</Readout>
    </View>
  );
}

// Fabric cannot measure these native views, and the row lines its samples up at the start, so
// each one is stretched across the row and given a height.
const styles = StyleSheet.create({
  label: {
    alignSelf: 'stretch',
    height: 48,
  },
  circles: {
    alignSelf: 'stretch',
    height: 64,
  },
  root: {
    flex: 1,
    gap: 12,
    padding: 16,
    borderRadius: radius.medium,
  },
  rootButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 20,
    paddingVertical: 12,
    borderRadius: 999,
  },
});
