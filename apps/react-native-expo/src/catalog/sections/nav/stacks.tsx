import React, { useState } from 'react';
import { Linking, Platform, StyleSheet, Text, View } from 'react-native';
import {
  CommonActions,
  RouteProp,
  useNavigationState,
} from 'expo-router/react-navigation';
import {
  NativeStackNavigationOptions,
  NativeStackNavigationProp,
  Stack,
  useNavigation,
  useRoute,
} from 'expo-router';
import { Tabs } from 'expo-router/js-tabs';
import {
  CardStyleInterpolators,
  Stack as JsStack,
  StackNavigationOptions,
  StackNavigationProp,
  TransitionPresets,
} from 'expo-router/js-stack';
import type { CatalogDemo } from '../../sections';
import { Caption, Readout, SampleRow } from '../../components/Element';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { Choice, DemoButton, LabeledSwitch } from '../scr/kit';
import { Cover, levelOf, renderClose, ScreenBody, tabIcon } from './parts';

// The demos of the rows that move between screens: NAV-19 with two native stacks in tabs,
// NAV-20 with each animation of the native stack, and NAV-R01 with the JS stack. Expo Router's
// navigators are layouts, so each demo is a folder of routes in src/app/demo/<demo ID>: its
// _layout.tsx is one of the layouts below, and each of its other files is one of the screens.

// MARK: NAV-19

type StackPages = {
  NavPage: { level: number; from?: string };
};

function pathOf(routes: readonly { params?: object }[]): string {
  return routes.map(route => levelOf(route.params)).join(' › ');
}

/** A screen of NAV-19's stacks: the route NavPage in NavFirst and in NavSecond. */
export function Nav19Page() {
  const navigation =
    useNavigation<NativeStackNavigationProp<StackPages, 'NavPage'>>();
  const route = useRoute<RouteProp<StackPages, 'NavPage'>>();
  const level = levelOf(route.params);
  const from = route.params?.from;
  // A hook, so the readout follows the stack: a screen that a reset puts on top renders before the
  // stack holds its new state.
  const state = useNavigationState(s => s);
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
              // Expo Router takes a reset only with the stack's whole state, stale: false; the
              // routes come without keys, and the stack gives them theirs.
              CommonActions.reset({
                ...navigation.getState(),
                stale: false,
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
        title="Open rrmobiledemoexpo://demo/NAV-20-transitions"
        onPress={() =>
          Linking.openURL('rrmobiledemoexpo://demo/NAV-20-transitions')
        }
      />
    </ScreenBody>
  );
}

/** The stack of one tab. Its first screen has no params, which levelOf reads as level 0. */
function PageStackLayout({ name }: { name: string }) {
  const colors = useColors();
  return (
    <Stack
      screenOptions={{
        headerStyle: { backgroundColor: colors.background },
        headerTintColor: colors.onSurface,
      }}
    >
      <Stack.Screen
        name="NavPage"
        options={({ route }) => {
          const level = levelOf(route.params);
          return {
            title: level === 0 ? `${name} stack` : `Screen ${level}`,
            headerLeft: level === 0 ? renderClose : undefined,
          };
        }}
      />
    </Stack>
  );
}

/** The layout of src/app/demo/NAV-19-stacks/NavFirst. */
export function Nav19FirstStackLayout() {
  return <PageStackLayout name="First" />;
}

/** The layout of src/app/demo/NAV-19-stacks/NavSecond. */
export function Nav19SecondStackLayout() {
  return <PageStackLayout name="Second" />;
}

/** The layout of src/app/demo/NAV-19-stacks. */
export function Nav19Layout() {
  const colors = useColors();
  return (
    <Cover id="NAV-19-stacks">
      <Tabs
        // The same as React Navigation's default, firstRoute: the anchor is the first tab.
        backBehavior="initialRoute"
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.accent,
          tabBarInactiveTintColor: colors.onSurfaceVariant,
          tabBarStyle: { backgroundColor: colors.surfaceContainer },
        }}
      >
        <Tabs.Screen
          name="NavFirst"
          options={{
            title: 'First stack',
            tabBarIcon: tabIcon('albums-outline'),
            tabBarButtonTestID: 'NAV-19-tab-first',
          }}
        />
        <Tabs.Screen
          name="NavSecond"
          options={{
            title: 'Second stack',
            tabBarIcon: tabIcon('copy-outline'),
            tabBarButtonTestID: 'NAV-19-tab-second',
          }}
        />
      </Tabs>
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

/** The first screen of NAV-20. */
export function Nav20Transitions() {
  const navigation =
    useNavigation<
      NativeStackNavigationProp<TransitionPages, 'NavTransitions'>
    >();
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

/** The screen NAV-20 pushes with each animation. */
export function Nav20Pushed() {
  const route = useRoute<RouteProp<TransitionPages, 'NavPushed'>>();
  return (
    <ScreenBody
      testID={`NAV-20-pushed-${route.params.animation.replace(/_/g, '-')}`}
      note={`Pushed with animation ${route.params.animation}. Go back to see it played the other way.`}
    />
  );
}

/** The layout of src/app/demo/NAV-20-transitions. */
export function Nav20Layout() {
  const colors = useColors();
  return (
    <Cover id="NAV-20-transitions">
      <Stack
        screenOptions={{
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
        }}
      >
        <Stack.Screen
          name="NavTransitions"
          options={{ title: 'Transitions', headerLeft: renderClose }}
        />
        <Stack.Screen
          name="NavPushed"
          options={({ route }) => {
            const params = route.params as TransitionPages['NavPushed'];
            return {
              title: params.animation,
              animation: params.animation,
              fullScreenGestureEnabled: params.fullScreenGesture,
            };
          }}
        />
      </Stack>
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

/** The preset a screen of the JS stack was pushed with. Its first screen has no params. */
function presetOf(params: object | undefined): Preset {
  return (
    (params as Partial<JsPages['NavJsPage']> | undefined)?.preset ??
    'Platform default'
  );
}

/** A screen of NAV-R01's JS stack: the route NavJsPage. */
export function NavR01Page() {
  const navigation = useNavigation<StackNavigationProp<JsPages, 'NavJsPage'>>();
  const route = useRoute<RouteProp<JsPages, 'NavJsPage'>>();
  const level = levelOf(route.params);
  const [preset, setPreset] = useState<Preset>(presetOf(route.params));
  const state = useNavigationState(s => s);
  const atRoot = state.index === 0;
  return (
    <ScreenBody
      testID={`NAV-R01-page-${level}`}
      note="The JS stack: its header and its cards are React Native views, its animations run in Reanimated and its swipe back in Gesture Handler. Pick the next screen's animation, then push."
      rows={0}
    >
      <Readout testID="NAV-R01-path">{`path: ${pathOf(state.routes)}`}</Readout>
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

/** The layout of src/app/demo/NAV-R01-stack. */
export function NavR01Layout() {
  const colors = useColors();
  return (
    <Cover id="NAV-R01-stack">
      <JsStack
        screenOptions={{
          headerStyle: { backgroundColor: colors.background },
          headerTintColor: colors.onSurface,
          cardStyle: { backgroundColor: colors.background },
          gestureEnabled: true,
        }}
      >
        <JsStack.Screen
          name="NavJsPage"
          options={({
            route,
          }: {
            route: { params?: object };
          }): StackNavigationOptions => {
            const level = levelOf(route.params);
            return {
              title: level === 0 ? 'The JS stack' : `Screen ${level}`,
              headerLeft: level === 0 ? renderClose : undefined,
              ...presetOptions(presetOf(route.params)),
            };
          }}
        />
      </JsStack>
    </Cover>
  );
}

const cover = { presentation: 'fullScreenModal', headerShown: false } as const;

// Each demo's screens are routes in src/app/demo/<demo ID>, so the demos have no screen here.
export const stackDemos: Record<string, CatalogDemo> = {
  'NAV-19-stacks': { title: 'Two stacks', ...cover },
  'NAV-20-transitions': { title: 'Transitions', ...cover },
  'NAV-R01-stack': { title: 'The JS stack', ...cover },
};

const styles = StyleSheet.create({
  wrap: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
});
