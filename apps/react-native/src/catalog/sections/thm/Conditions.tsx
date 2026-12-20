import React, { useEffect, useState } from 'react';
import {
  AccessibilityActionEvent,
  AccessibilityInfo,
  AppState,
  Dimensions,
  ScaledSize,
  Platform,
  Pressable,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace, type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { Block, DemoButton } from '../srf/parts';

// Rows THM-05, THM-06, THM-07, THM-51 and THM-52: the window, the app's state, accessibility
// and the locale.

function clock(): string {
  return new Date().toTimeString().slice(0, 8);
}

// MARK: THM-05

export function WindowSize() {
  const window = useWindowDimensions();
  const [screen, setScreen] = useState(Dimensions.get('screen'));
  useEffect(() => {
    const subscription = Dimensions.addEventListener(
      'change',
      (change: { window: ScaledSize; screen: ScaledSize }) =>
        setScreen(change.screen),
    );
    return () => subscription.remove();
  }, []);
  const landscape = window.width > window.height;
  const pad = Platform.OS === 'ios' && Platform.isPad;
  return (
    <Element
      id="THM-05"
      title="Rotation and window size"
      note="The window's size changes as the phone turns, in split screen on Android and in a window of its own on an iPad. The screen's size changes only as the phone turns."
    >
      <Readout testID="THM-05-window">
        {`window: ${Math.round(window.width)} × ${Math.round(
          window.height,
        )}, scale ${window.scale}`}
      </Readout>
      <Readout testID="THM-05-screen">
        {`screen: ${Math.round(screen.width)} × ${Math.round(screen.height)}`}
      </Readout>
      <Readout testID="THM-05-orientation">
        {`orientation: ${landscape ? 'landscape' : 'portrait'}${
          pad ? ', on an iPad' : ''
        }`}
      </Readout>
      <Caption>
        Three blocks: in a column, and in a row when the window is wider than
        tall
      </Caption>
      <View
        testID="THM-05-blocks"
        style={[styles.blocks, landscape ? styles.row : styles.column]}
      >
        <Block label="Photo" />
        <Block label="Title" tone="accent" />
        <Block label="Price" tone="strong" />
      </View>
    </Element>
  );
}

// MARK: THM-06

export function Lifecycle() {
  const colors = useColors();
  const [state, setState] = useState<string>(
    AppState.currentState ?? 'unknown',
  );
  const [log, setLog] = useState<string[]>([]);
  useEffect(() => {
    const add = (line: string) =>
      setLog(current => [`${clock()} ${line}`, ...current].slice(0, 20));
    const subscriptions = [
      AppState.addEventListener('change', next => {
        setState(next);
        add(next);
      }),
      AppState.addEventListener('memoryWarning', () => add('memory warning')),
    ];
    // Android also reports when the app's window gains and loses focus.
    if (Platform.OS === 'android') {
      subscriptions.push(
        AppState.addEventListener('focus', () => add('focus')),
        AppState.addEventListener('blur', () => add('blur')),
      );
    }
    return () => subscriptions.forEach(subscription => subscription.remove());
  }, []);
  return (
    <Element
      id="THM-06"
      title="App lifecycle"
      note="AppState. Send the app to the background and back, or pull down the notifications: iOS reports inactive, Android only active and background."
    >
      <Readout testID="THM-06-state">{`AppState.currentState: ${state}`}</Readout>
      <Caption>The last changes, newest first</Caption>
      <View
        testID="THM-06-log"
        style={[styles.log, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Text
          style={[
            monospace,
            styles.logText,
            { color: colors.onSurfaceVariant },
          ]}
        >
          {log.length ? log.join('\n') : 'Nothing yet.'}
        </Text>
      </View>
      <DemoButton
        testID="THM-06-clear"
        label="Clear"
        onPress={() => setLog([])}
      />
    </Element>
  );
}

// MARK: THM-07

export function ScreenReader() {
  const colors = useColors();
  const [reader, setReader] = useState<boolean | null>(null);
  const [lastAction, setLastAction] = useState('none');
  const [rating, setRating] = useState(3);
  useEffect(() => {
    AccessibilityInfo.isScreenReaderEnabled().then(setReader);
    const subscription = AccessibilityInfo.addEventListener(
      'screenReaderChanged',
      setReader,
    );
    return () => subscription.remove();
  }, []);

  const onAction = (event: AccessibilityActionEvent) => {
    const name = event.nativeEvent.actionName;
    if (name === 'increment') {
      setRating(value => Math.min(5, value + 1));
    } else if (name === 'decrement') {
      setRating(value => Math.max(1, value - 1));
    }
    setLastAction(name);
  };

  return (
    <Element
      id="THM-07"
      title="Accessibility services"
      note="What a screen reader finds: names, roles, custom actions and views grouped with accessible. Turn on VoiceOver or TalkBack to try them."
    >
      <Readout testID="THM-07-reader">
        {`screen reader: ${
          reader === null ? 'checking' : reader ? 'on' : 'off'
        }`}
      </Readout>
      <DemoButton
        testID="THM-07-announce"
        label="Announce"
        onPress={() =>
          AccessibilityInfo.announceForAccessibility(
            'Order 1042 is on its way.',
          )
        }
      />
      <Caption>A heading, with accessibilityRole header</Caption>
      <Text
        testID="THM-07-heading"
        accessibilityRole="header"
        style={[type.titleMedium, { color: colors.onSurface }]}
      >
        Delivery
      </Text>
      <Caption>
        A button with an icon and no text: accessibilityLabel names it
      </Caption>
      <Pressable
        testID="THM-07-save"
        accessibilityRole="button"
        accessibilityLabel="Save for later"
        accessibilityHint="Adds the item to your saved list"
        onPress={() => setLastAction('save button')}
        style={[styles.iconButton, { borderColor: colors.outline }]}
      >
        <Ionicons name="heart-outline" size={22} color={colors.onSurface} />
      </Pressable>
      <Caption>
        Three views read as one, with accessible on their parent
      </Caption>
      <View
        testID="THM-07-grouped"
        accessible
        style={[styles.group, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Ionicons name="cube-outline" size={20} color={colors.onSurface} />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          Order 1042
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Arrives on Tuesday
        </Text>
      </View>
      <Caption>The same three, each read on its own</Caption>
      <View
        testID="THM-07-ungrouped"
        style={[styles.group, { backgroundColor: colors.surfaceContainerLow }]}
      >
        <Ionicons name="cube-outline" size={20} color={colors.onSurface} />
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          Order 1042
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          Arrives on Tuesday
        </Text>
      </View>
      <Caption>
        An adjustable rating with custom actions: swipe up and down, or pick an
        action
      </Caption>
      <View
        testID="THM-07-rating"
        accessible
        accessibilityRole="adjustable"
        accessibilityLabel="Rating"
        accessibilityValue={{
          min: 1,
          max: 5,
          now: rating,
          text: `${rating} of 5 stars`,
        }}
        accessibilityActions={[
          { name: 'increment' },
          { name: 'decrement' },
          { name: 'activate' },
          { name: 'reset', label: 'Reset the rating' },
        ]}
        onAccessibilityAction={event => {
          if (event.nativeEvent.actionName === 'reset') {
            setRating(3);
          }
          onAction(event);
        }}
        style={styles.stars}
      >
        {[1, 2, 3, 4, 5].map(star => (
          <Ionicons
            key={star}
            name={star <= rating ? 'star' : 'star-outline'}
            size={24}
            color={colors.accent}
          />
        ))}
      </View>
      <Readout testID="THM-07-result">{`last action: ${lastAction}; rating ${rating}`}</Readout>
    </Element>
  );
}

// MARK: THM-51

type DisplaySetting = {
  key: string;
  label: string;
  platform: 'ios' | 'android' | 'both';
  read: () => Promise<boolean>;
};

const displaySettings: DisplaySetting[] = [
  {
    key: 'bold',
    label: 'Bold text',
    platform: 'ios',
    read: () => AccessibilityInfo.isBoldTextEnabled(),
  },
  {
    key: 'grayscale',
    label: 'Grayscale',
    platform: 'ios',
    read: () => AccessibilityInfo.isGrayscaleEnabled(),
  },
  {
    key: 'invert',
    label: 'Inverted colors',
    platform: 'ios',
    read: () => AccessibilityInfo.isInvertColorsEnabled(),
  },
  {
    key: 'transparency',
    label: 'Reduced transparency',
    platform: 'ios',
    read: () => AccessibilityInfo.isReduceTransparencyEnabled(),
  },
  {
    key: 'motion',
    label: 'Reduced motion',
    platform: 'both',
    read: () => AccessibilityInfo.isReduceMotionEnabled(),
  },
  {
    key: 'contrast',
    label: 'High text contrast',
    platform: 'android',
    read: () => AccessibilityInfo.isHighTextContrastEnabled(),
  },
  {
    key: 'darker',
    label: 'Darker system colors',
    platform: 'ios',
    read: () => AccessibilityInfo.isDarkerSystemColorsEnabled(),
  },
  {
    key: 'cross-fade',
    label: 'Prefer cross-fade transitions',
    platform: 'ios',
    read: () => AccessibilityInfo.prefersCrossFadeTransitions(),
  },
];

export function DisplaySettings() {
  const [values, setValues] = useState<Record<string, boolean>>({});
  useEffect(() => {
    let live = true;
    const readAll = () => {
      displaySettings
        .filter(
          setting =>
            setting.platform === 'both' || setting.platform === Platform.OS,
        )
        .forEach(setting =>
          setting
            .read()
            .then(value => {
              if (live) {
                setValues(current => ({ ...current, [setting.key]: value }));
              }
            })
            .catch(() => undefined),
        );
    };
    readAll();
    // A setting may change while the app is in the background, so read them all again on return.
    const subscription = AppState.addEventListener('change', next => {
      if (next === 'active') {
        readAll();
      }
    });
    return () => {
      live = false;
      subscription.remove();
    };
  }, []);
  return (
    <Element
      id="THM-51"
      title="Accessibility display settings"
      note="Each setting as the phone has it. Most of them exist on one platform only; they are read again whenever the app comes back to the front."
    >
      {displaySettings.map(setting => {
        const here =
          setting.platform === 'both' || setting.platform === Platform.OS;
        const value = values[setting.key];
        const text = !here
          ? `${setting.platform === 'ios' ? 'iOS' : 'Android'} only`
          : value === undefined
          ? 'checking'
          : value
          ? 'on'
          : 'off';
        return (
          <Readout key={setting.key} testID={`THM-51-${setting.key}`}>
            {`${setting.label}: ${text}`}
          </Readout>
        );
      })}
    </Element>
  );
}

// MARK: THM-52

// One moment in time and two amounts, shown in each locale.
const sampleDate = new Date(2026, 10, 2, 14, 30);
const sampleNumber = 1234567.891;
const samplePrice = 1299.5;

function formatted(locale: string | undefined) {
  return {
    date: new Intl.DateTimeFormat(locale, { dateStyle: 'full' }).format(
      sampleDate,
    ),
    time: new Intl.DateTimeFormat(locale, { timeStyle: 'short' }).format(
      sampleDate,
    ),
    number: new Intl.NumberFormat(locale).format(sampleNumber),
    price: new Intl.NumberFormat(locale, {
      style: 'currency',
      currency: 'USD',
    }).format(samplePrice),
    euros: new Intl.NumberFormat(locale, {
      style: 'currency',
      currency: 'EUR',
    }).format(samplePrice),
    percent: new Intl.NumberFormat(locale, { style: 'percent' }).format(0.256),
  };
}

export function Locale() {
  const device = Intl.DateTimeFormat().resolvedOptions();
  const here = formatted(undefined);
  const others = ['en-US', 'de-DE', 'ar-EG', 'ja-JP'];
  return (
    <Element
      id="THM-52"
      title="Locale"
      note="Dates, numbers and prices from Intl, in the device's locale, then the same in four other locales for comparison."
    >
      <Readout testID="THM-52-locale">
        {`locale: ${device.locale}; time zone: ${device.timeZone}`}
      </Readout>
      <Readout testID="THM-52-date">{`${here.date}, ${here.time}`}</Readout>
      <Readout testID="THM-52-number">{`${here.number}; ${here.percent}`}</Readout>
      <Readout testID="THM-52-price">{`${here.price}; ${here.euros}`}</Readout>
      <Caption>Other locales</Caption>
      {others.map(locale => {
        const sample = formatted(locale);
        return (
          <Readout key={locale} testID={`THM-52-${locale}`}>
            {`${locale}: ${sample.date} · ${sample.number} · ${sample.price}`}
          </Readout>
        );
      })}
    </Element>
  );
}

const styles = StyleSheet.create({
  blocks: {
    gap: 8,
  },
  row: {
    flexDirection: 'row',
  },
  column: {
    flexDirection: 'column',
  },
  log: {
    alignSelf: 'stretch',
    minHeight: 80,
    padding: 12,
    borderRadius: radius.small,
  },
  logText: {
    fontSize: 12,
  },
  iconButton: {
    width: 44,
    height: 44,
    borderRadius: 22,
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  group: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    padding: 10,
    borderRadius: radius.small,
  },
  stars: {
    flexDirection: 'row',
    gap: 4,
  },
});
