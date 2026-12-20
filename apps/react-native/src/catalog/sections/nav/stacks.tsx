import React, { useState } from 'react';
import { Linking, Platform, StyleSheet, Text, View } from 'react-native';
import { CommonActions } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import {
  createNativeStackNavigator,
  NativeStackNavigationOptions,
  NativeStackScreenProps,
} from '@react-navigation/native-stack';
import {
  CardStyleInterpolators,
  createStackNavigator,
  StackNavigationOptions,
  StackScreenProps,
  TransitionPresets,
} from '@react-navigation/stack';
import type { CatalogDemo } from '../../sections';
import { Caption, Readout, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { Choice, DemoButton, LabeledSwitch } from '../scr/kit';
import { Cover, renderClose, ScreenBody, tabIcon } from './parts';

// The demos of the rows that move between screens: NAV-19 with two native stacks in tabs,
// NAV-20 with each animation of the native stack, and NAV-R01 with the JS stack.

// MARK: NAV-19

type StackPages = {
  NavPage: { level: number; from?: string };
};

type StackTabs = {
  NavFirst: undefined;
  NavSecond: undefined;
};

const PageStack = createNativeStackNavigator<StackPages>();
const StackTabNavigator = createBottomTabNavigator<StackTabs>();

function pathOf(routes: readonly { params?: StackPages['NavPage'] }[]): string {
  return routes.map(route => route.params?.level ?? 0).join(' › ');
}

function StackPage({
  navigation,
  route,
}: NativeStackScreenProps<StackPages, 'NavPage'>) {
  const { level, from } = route.params;
  const state = navigation.getState();
  const atRoot = state.index === 0;
  return (
    <ScreenBody
      testID={`NAV-19-page-${level}`}
      note="Each tab has a native stack of its own, and keeps its path while the other one changes."
      rows={0}
    >
      <Readout testID="NAV-19-path">{`path: ${pathOf(state.routes)}`}</Readout>
      <Readout testID="NAV-19-params">{`params: level ${level}${
        from ? `, from ${from}` : ''
      }`}</Readout>
      <Caption>Go forward</Caption>
      <SampleRow>
        <DemoButton
          testID="NAV-19-push"
          title="push"
          onPress={() => navigation.push('NavPage', { level: level + 1 })}
        />
        <DemoButton
          testID="NAV-19-navigate"
          title="navigate: new params here"
          onPress={() =>
            navigation.navigate('NavPage', {
              level: level + 1,
              from: `screen ${level}`,
            })
          }
        />
        <DemoButton
          testID="NAV-19-deep-link"
          title="Set the path to 0 › 1 › 2 › 3"
          onPress={() =>
            navigation.dispatch(
              CommonActions.reset({
                index: 3,
                routes: [0, 1, 2, 3].map(n => ({
                  name: 'NavPage',
                  params: { level: n },
                })),
              }),
            )
          }
        />
      </SampleRow>
      <Caption>Go back</Caption>
      <SampleRow>
        <DemoButton
          testID="NAV-19-pop"
          title="pop"
          disabled={atRoot}
          onPress={() => navigation.pop()}
        />
        <DemoButton
          testID="NAV-19-root"
          title="popToTop"
          disabled={atRoot}
          onPress={() => navigation.popToTop()}
        />
        <DemoButton
          testID="NAV-19-replace"
          title={`replace with screen ${level + 10}`}
          disabled={atRoot}
          onPress={() => navigation.replace('NavPage', { level: level + 10 })}
        />
      </SampleRow>
      <Caption>A deep link through the app's linking config</Caption>
      <DemoButton
        testID="NAV-19-link"
        title="Open rrmobiledemo://demo/NAV-20-transitions"
        onPress={() =>
          Linking.openURL('rrmobiledemo://demo/NAV-20-transitions')
        }
      />
    </ScreenBody>
  );
}

function pageStack(name: string) {
  return function PageStackScreen() {
    const colors = useColors();
    return (
      <PageStack.Navigator
        screenOptions={{
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
        }}
      >
        <PageStack.Screen
          name="NavPage"
          component={StackPage}
          initialParams={{ level: 0 }}
          options={({ route }) => ({
            title:
              route.params.level === 0
                ? `${name} stack`
                : `Screen ${route.params.level}`,
            headerLeft: route.params.level === 0 ? renderClose : undefined,
          })}
        />
      </PageStack.Navigator>
    );
  };
}

const firstStack = pageStack('First');
const secondStack = pageStack('Second');

function TwoStacksDemo() {
  const colors = useColors();
  return (
    <Cover id="NAV-19-stacks">
      <StackTabNavigator.Navigator
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainer },
        }}
      >
        <StackTabNavigator.Screen
          name="NavFirst"
          component={firstStack}
          options={{
            title: 'First stack',
            tabBarIcon: tabIcon('albums-outline'),
            tabBarButtonTestID: 'NAV-19-tab-first',
          }}
        />
        <StackTabNavigator.Screen
          name="NavSecond"
          component={secondStack}
          options={{
            title: 'Second stack',
            tabBarIcon: tabIcon('copy-outline'),
            tabBarButtonTestID: 'NAV-19-tab-second',
          }}
        />
      </StackTabNavigator.Navigator>
    </Cover>
  );
}

// MARK: NAV-20

type Animation = NonNullable<NativeStackNavigationOptions['animation']>;

const animations: Animation[] = [
  'default',
  'fade',
  'fade_from_bottom',
  'slide_from_right',
  'slide_from_left',
  'slide_from_bottom',
  'ios_from_right',
  'ios_from_left',
  'flip',
  'simple_push',
  'none',
];

type TransitionPages = {
  NavTransitions: undefined;
  NavPushed: { animation: Animation; fullScreenGesture: boolean };
};

const TransitionStack = createNativeStackNavigator<TransitionPages>();

function TransitionsMenu({
  navigation,
}: NativeStackScreenProps<TransitionPages, 'NavTransitions'>) {
  const colors = useColors();
  const [fullScreenGesture, setFullScreenGesture] = useState(false);
  return (
    <ScreenBody
      testID="NAV-20-transitions-screen"
      note="Each button pushes a screen with that animation. To hold the swipe back half-way, drag from the leading edge of a pushed screen and stop: both screens are on screen. Some animations exist on one platform only; there the platform's default plays."
      rows={0}
    >
      <LabeledSwitch
        testID="NAV-20-full-screen-gesture"
        label="fullScreenGestureEnabled: swipe back from anywhere (iOS)"
        value={fullScreenGesture}
        onValueChange={setFullScreenGesture}
      />
      <View style={styles.wrap}>
        {animations.map(animation => (
          <DemoButton
            key={animation}
            testID={`NAV-20-${animation.replace(/_/g, '-')}`}
            title={animation}
            onPress={() =>
              navigation.push('NavPushed', { animation, fullScreenGesture })
            }
          />
        ))}
      </View>
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        {`Platform: ${Platform.OS}`}
      </Text>
    </ScreenBody>
  );
}

function PushedScreen({
  route,
}: NativeStackScreenProps<TransitionPages, 'NavPushed'>) {
  return (
    <ScreenBody
      testID={`NAV-20-pushed-${route.params.animation.replace(/_/g, '-')}`}
      note={`Pushed with animation ${route.params.animation}. Go back to see it played the other way.`}
    />
  );
}

function TransitionsDemo() {
  const colors = useColors();
  return (
    <Cover id="NAV-20-transitions">
      <TransitionStack.Navigator
        screenOptions={{
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
        }}
      >
        <TransitionStack.Screen
          name="NavTransitions"
          component={TransitionsMenu}
          options={{ title: 'Transitions', headerLeft: renderClose }}
        />
        <TransitionStack.Screen
          name="NavPushed"
          component={PushedScreen}
          options={({ route }) => ({
            title: route.params.animation,
            animation: route.params.animation,
            fullScreenGestureEnabled: route.params.fullScreenGesture,
          })}
        />
      </TransitionStack.Navigator>
    </Cover>
  );
}

// MARK: NAV-R01

const presets = [
  'Platform default',
  'Slide from the right (iOS)',
  'Modal from the bottom (iOS)',
  'Reveal from the bottom (Android)',
  'Scale from the center (Android)',
  'Fade from the bottom',
] as const;

type Preset = (typeof presets)[number];

function presetOptions(preset: Preset): StackNavigationOptions {
  switch (preset) {
    case 'Slide from the right (iOS)':
      return TransitionPresets.SlideFromRightIOS;
    case 'Modal from the bottom (iOS)':
      return TransitionPresets.ModalSlideFromBottomIOS;
    case 'Reveal from the bottom (Android)':
      return TransitionPresets.RevealFromBottomAndroid;
    case 'Scale from the center (Android)':
      return TransitionPresets.ScaleFromCenterAndroid;
    case 'Fade from the bottom':
      return {
        cardStyleInterpolator: CardStyleInterpolators.forFadeFromBottomAndroid,
      };
    default:
      return {};
  }
}

type JsPages = {
  NavJsPage: { level: number; preset: Preset };
};

const JsStack = createStackNavigator<JsPages>();

function JsStackPage({
  navigation,
  route,
}: StackScreenProps<JsPages, 'NavJsPage'>) {
  const { level } = route.params;
  const [preset, setPreset] = useState<Preset>(route.params.preset);
  const atRoot = navigation.getState().index === 0;
  return (
    <ScreenBody
      testID={`NAV-R01-page-${level}`}
      note="The JS stack: its header and its cards are React Native views, its animations run in Reanimated and its swipe back in Gesture Handler. Pick the next screen's animation, then push."
      rows={0}
    >
      <Readout testID="NAV-R01-path">{`path: ${navigation
        .getState()
        .routes.map(r => r.params?.level ?? 0)
        .join(' › ')}`}</Readout>
      <Choice
        testID="NAV-R01-preset"
        options={presets}
        value={preset}
        onChange={setPreset}
      />
      <SampleRow>
        <DemoButton
          testID="NAV-R01-push"
          title="push"
          onPress={() =>
            navigation.push('NavJsPage', { level: level + 1, preset })
          }
        />
        <DemoButton
          testID="NAV-R01-pop"
          title="pop"
          disabled={atRoot}
          onPress={() => navigation.pop()}
        />
        <DemoButton
          testID="NAV-R01-root"
          title="popToTop"
          disabled={atRoot}
          onPress={() => navigation.popToTop()}
        />
        <DemoButton
          testID="NAV-R01-replace"
          title={`replace with screen ${level + 10}`}
          disabled={atRoot}
          onPress={() =>
            navigation.replace('NavJsPage', { level: level + 10, preset })
          }
        />
      </SampleRow>
    </ScreenBody>
  );
}

function JsStackDemo() {
  const colors = useColors();
  return (
    <Cover id="NAV-R01-stack">
      <JsStack.Navigator
        screenOptions={{
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
          cardStyle: { backgroundColor: colors.background },
          gestureEnabled: true,
        }}
      >
        <JsStack.Screen
          name="NavJsPage"
          component={JsStackPage}
          initialParams={{ level: 0, preset: 'Platform default' }}
          options={({ route }) => ({
            title:
              route.params.level === 0
                ? 'The JS stack'
                : `Screen ${route.params.level}`,
            headerLeft: route.params.level === 0 ? renderClose : undefined,
            ...presetOptions(route.params.preset),
          })}
        />
      </JsStack.Navigator>
    </Cover>
  );
}

const cover = { presentation: 'fullScreenModal', headerShown: false } as const;

export const stackDemos: Record<string, CatalogDemo> = {
  'NAV-19-stacks': { title: 'Two stacks', screen: TwoStacksDemo, ...cover },
  'NAV-20-transitions': {
    title: 'Transitions',
    screen: TransitionsDemo,
    ...cover,
  },
  'NAV-R01-stack': { title: 'The JS stack', screen: JsStackDemo, ...cover },
};

const styles = StyleSheet.create({
  wrap: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
});
