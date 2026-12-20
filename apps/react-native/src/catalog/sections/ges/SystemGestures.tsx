import React, { useEffect, useState } from 'react';
import {
  BackHandler,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
} from 'react-native';
import { useNavigation } from '@react-navigation/native';
import type { NativeStackNavigationProp } from '@react-navigation/native-stack';
import { Caption, OtherPlatformOnly, Readout } from '../../components/Element';
import type { RootStackParamList } from '../../../navigation/types';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { RunSwitch } from '../gfx/parts';

// The screen of row GES-11: the native stack's swipe back, turned on and off from inside the
// screen, and Android's back button caught with BackHandler.

export function SystemGesturesScreen() {
  const colors = useColors();
  const navigation =
    useNavigation<NativeStackNavigationProp<RootStackParamList>>();
  const [swipeBack, setSwipeBack] = useState(true);
  const [fromAnywhere, setFromAnywhere] = useState(false);
  const [catchBack, setCatchBack] = useState(false);
  const [backPresses, setBackPresses] = useState(0);

  useEffect(() => {
    navigation.setOptions({
      gestureEnabled: swipeBack,
      fullScreenGestureEnabled: fromAnywhere,
    });
  }, [navigation, swipeBack, fromAnywhere]);

  useEffect(() => {
    if (!catchBack) {
      return;
    }
    const subscription = BackHandler.addEventListener(
      'hardwareBackPress',
      () => {
        setBackPresses(value => value + 1);
        // True keeps the screen: the press is handled here.
        return true;
      },
    );
    return () => subscription.remove();
  }, [catchBack]);

  return (
    <ScrollView
      testID="GES-11-edges"
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={styles.page}
      contentInsetAdjustmentBehavior="automatic"
    >
      <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
        Swipe from the leading edge to go back, or use the system's back
        gesture. The switches change what this screen lets the system do.
      </Text>
      <Caption>gestureEnabled: the swipe back</Caption>
      <RunSwitch
        label="Swipe back"
        value={swipeBack}
        onValueChange={setSwipeBack}
        testID="GES-11-swipe"
      />
      <Caption>fullScreenGestureEnabled: the swipe back from anywhere</Caption>
      {Platform.OS === 'ios' ? (
        <RunSwitch
          label="From anywhere on the screen"
          value={fromAnywhere}
          onValueChange={setFromAnywhere}
          testID="GES-11-anywhere"
        />
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
      <Caption>BackHandler: the back button and the back gesture</Caption>
      {Platform.OS === 'android' ? (
        <>
          <RunSwitch
            label="Catch the back button"
            value={catchBack}
            onValueChange={setCatchBack}
            testID="GES-11-catch"
          />
          <Readout testID="GES-11-readout">
            {`Back presses caught: ${backPresses}`}
          </Readout>
        </>
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  page: {
    padding: 20,
    gap: 8,
  },
});
