import React, { useState } from 'react';
import { Platform, StatusBar, StatusBarStyle, Text } from 'react-native';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
} from '../../components/Element';
import { DemoNativeScreens } from '../../../../modules/demo-native';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import { DemoButton } from '../gfx/parts';
import { Choice, LabeledSwitch, OpenDemo } from '../scr/kit';

// The rows of section NAV. Almost nothing here fits in a row: each row opens a screen on the root
// stack, or a cover over the whole app for a navigator of its own (tabs, a drawer, a stack).

export function TopAppBars() {
  return (
    <Element
      id="NAV-01"
      title="Top app bars"
      note="The native stack's header: a UINavigationBar on iOS, a toolbar on Android. Its screen changes the bar's options with setOptions."
    >
      <OpenDemo
        id="NAV-01-bar"
        title="A bar with buttons, colors and a back button"
      />
    </Element>
  );
}

export function FlexibleTopAppBars() {
  return (
    <Element id="NAV-02" title="Flexible top app bars">
      <OpenDemo
        id="NAV-02-two-lines"
        title="A title of two lines from a component"
      />
      <OpenDemo id="NAV-02-large" title="A large title" />
    </Element>
  );
}

export function ScrollBehaviors() {
  return (
    <Element
      id="NAV-03"
      title="Top app bar scroll behaviors"
      note="The large title collapses into the bar as the list scrolls on iOS only."
    >
      <OpenDemo id="NAV-03-collapse" title="A large title that collapses" />
      <OpenDemo id="NAV-03-hide" title="A header that hides on the way down" />
    </Element>
  );
}

export function OverflowingItems() {
  return (
    <Element
      id="NAV-04"
      title="Toolbar items that overflow"
      note="The native stack has no overflow menu of its own, so the last bar button opens a native menu from @react-native-menu/menu."
    >
      <OpenDemo
        id="NAV-04-overflow"
        title="A crowded bar with a menu of more actions"
      />
    </Element>
  );
}

export function BottomBar() {
  return (
    <Element id="NAV-05" title="The bottom bar">
      <OpenDemo
        id="NAV-05-bottom"
        title="A bottom bar with a floating button"
      />
    </Element>
  );
}

export function TabBars() {
  return (
    <Element
      id="NAV-06"
      title="TabView with a tab bar"
      note="Bottom tabs from Expo Router, with icons from Ionicons, in a cover over the whole app."
    >
      <OpenDemo id="NAV-06-tabs" title="Open four tabs" />
    </Element>
  );
}

export function ModalDrawer() {
  return (
    <Element id="NAV-10" title="ModalNavigationDrawer, ModalDrawerSheet">
      <OpenDemo id="NAV-10-drawer" title="A drawer over a dimmed screen" />
    </Element>
  );
}

export function DismissibleDrawer() {
  return (
    <Element
      id="NAV-11"
      title="DismissibleNavigationDrawer, DismissibleDrawerSheet"
    >
      <OpenDemo id="NAV-11-slide" title="A drawer that pushes the screen" />
      <OpenDemo id="NAV-11-back" title="A drawer behind the screen" />
    </Element>
  );
}

export function PermanentDrawer() {
  return (
    <Element
      id="NAV-12"
      title="PermanentNavigationDrawer, PermanentDrawerSheet"
    >
      <OpenDemo id="NAV-12-permanent" title="A drawer that is always shown" />
    </Element>
  );
}

export function TabRows() {
  return (
    <Element
      id="NAV-13"
      title="PrimaryTabRow, SecondaryTabRow"
      note="Material top tabs over a PagerView. The indicator slides as the pages move."
    >
      <OpenDemo id="NAV-13-tabs" title="Three tabs" />
    </Element>
  );
}

export function ScrollableTabRows() {
  return (
    <Element
      id="NAV-14"
      title="PrimaryScrollableTabRow, SecondaryScrollableTabRow"
    >
      <OpenDemo
        id="NAV-14-scrollable"
        title="Twelve tabs in a strip that scrolls"
      />
    </Element>
  );
}

export function AdaptiveTabs() {
  return (
    <Element
      id="NAV-17"
      title="A tab view that becomes a sidebar"
      note="On a narrow window the tabs are at the bottom; on a wide one they become a rail at the side."
    >
      <OpenDemo id="NAV-17-adaptive" title="Open the adaptive tabs" />
    </Element>
  );
}

export function ScreenNavigation() {
  return (
    <Element
      id="NAV-19"
      title="Screen navigation"
      note="Two tabs, each with a native stack of its own. Every screen can push, navigate with params, pop, pop to the top, replace itself, set its whole path, and open a deep link."
    >
      <OpenDemo id="NAV-19-stacks" title="Open the two stacks" />
    </Element>
  );
}

export function Transitions() {
  return (
    <Element id="NAV-20" title="Navigation transitions">
      <OpenDemo
        id="NAV-20-transitions"
        title="Each animation of the native stack"
      />
    </Element>
  );
}

export function ForeignScreen() {
  const [result, setResult] = useState('Not opened yet.');
  const screen =
    Platform.OS === 'android' ? 'SecondActivity' : 'SecondViewController';
  const open = async () => {
    const closed = await DemoNativeScreens.openSecondScreen();
    setResult(
      `Closed by ${closed.closedBy}, after ${closed.taps} ${
        closed.taps === 1 ? 'tap' : 'taps'
      }.`,
    );
  };
  return (
    <Element
      id="NAV-21"
      title="A screen React Native does not own"
      note={
        Platform.OS === 'android'
          ? "An Activity written in Kotlin, with a window of its own, opened by a local Expo module of the app's own. Expo Router knows nothing about it: its screen does not change while the activity shows. The module reports how it was closed."
          : "A UIViewController written in Swift, presented over the app by a local Expo module of the app's own. Expo Router knows nothing about it: its screen does not change while the controller shows. The module reports how it was closed."
      }
    >
      <DemoButton
        testID="NAV-21-open"
        title={`Open ${screen}`}
        onPress={open}
      />
      <Readout testID="NAV-21-result">{result}</Readout>
    </Element>
  );
}

export function JsStack() {
  return (
    <Element
      id="NAV-R01"
      title="The JS stack"
      note="The flow of NAV-19 with the JS stack, expo-router/js-stack: no native navigation bar and no native screens, only React Native views."
    >
      <OpenDemo id="NAV-R01-stack" title="Open the JS stack" />
    </Element>
  );
}

export function KeptScreens() {
  return (
    <Element
      id="NAV-R02"
      title="Screens kept off screen"
      note="Tabs and stacked screens stay mounted behind the one shown. A frozen one (freezeOnBlur) does not render until it is shown again; each screen counts its renders."
    >
      <OpenDemo id="NAV-R02-tabs" title="Tabs, frozen and not" />
    </Element>
  );
}

const barStyles: readonly StatusBarStyle[] = [
  'auto',
  'default',
  'light-content',
  'dark-content',
];

export function StatusBars() {
  const colors = useColors();
  const [applied, setApplied] = useState(false);
  const [barStyle, setBarStyle] = useState<StatusBarStyle>('auto');
  const [hidden, setHidden] = useState(false);
  const [animated, setAnimated] = useState(true);

  return (
    <Element
      id="NAV-R03"
      title="The status bar"
      note="The StatusBar component sets the status bar for the whole app, from wherever it is mounted. The native stack can set it for one screen instead, with statusBarStyle (the screen below). React Native 0.88 draws edge to edge, so StatusBar has no backgroundColor or translucent any more."
    >
      {/* Only mounted while the switch is on, so leaving it off keeps the app's own status bar. */}
      {applied ? (
        <StatusBar barStyle={barStyle} hidden={hidden} animated={animated} />
      ) : null}
      <LabeledSwitch
        testID="NAV-R03-apply"
        label="A StatusBar with the settings below"
        value={applied}
        onValueChange={setApplied}
      />
      <Caption>barStyle</Caption>
      <Choice
        testID="NAV-R03-style"
        options={barStyles}
        value={barStyle}
        onChange={setBarStyle}
      />
      <LabeledSwitch
        testID="NAV-R03-hidden"
        label="hidden"
        value={hidden}
        onValueChange={setHidden}
      />
      <LabeledSwitch
        testID="NAV-R03-animated"
        label="animated"
        value={animated}
        onValueChange={setAnimated}
      />
      <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
        The native stack's own options, for one screen:
      </Text>
      <OpenDemo id="NAV-R03-screen" title="statusBarStyle on a screen" />
    </Element>
  );
}

export function AndroidDrawer() {
  return (
    <Element
      id="NAV-R04"
      title="DrawerLayoutAndroid"
      note="Android's own drawer, from React Native's core, in a cover. drawerPosition left and right."
    >
      {Platform.OS === 'android' ? (
        <OpenDemo id="NAV-R04-drawer" title="Open DrawerLayoutAndroid" />
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
    </Element>
  );
}
