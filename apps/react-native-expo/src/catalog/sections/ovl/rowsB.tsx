import React, { useEffect, useRef, useState } from 'react';
import {
  ActionSheetIOS,
  Keyboard,
  Modal,
  PermissionsAndroid,
  Platform,
  Share,
  StyleSheet,
  Text,
  TextInput,
  ToastAndroid,
  View,
} from 'react-native';
import Animated, { FadeOut, SlideInDown } from 'react-native-reanimated';
import DateTimePicker, {
  DateTimePickerAndroid,
} from '@react-native-community/datetimepicker';
import { Picker } from '@react-native-picker/picker';
import { useCameraPermissions } from 'expo-camera';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
  SampleRow,
} from '../../components/Element';
import { useColors, useSettings } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Choice, DemoButton, LabeledSwitch, OpenDemo } from '../scr/kit';
import { sheetAnswer } from './demos';
import { useValue } from '../nav/parts';

// Rows OVL-08 to OVL-53: the pickers, snackbars, the system's own overlays and the ways a
// screen is presented.

const isIOS = Platform.OS === 'ios';

/** A fixed date, so a recording of the page is the same each time: 12 March 2027, 10:30. */
const firstDate = new Date(2027, 2, 12, 10, 30);
const lastDay = new Date(2027, 3, 11);

function formatDate(date: Date) {
  return date.toLocaleDateString('en-GB', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  });
}

function formatTime(date: Date) {
  return `${String(date.getHours()).padStart(2, '0')}:${String(
    date.getMinutes(),
  ).padStart(2, '0')}`;
}

// MARK: OVL-08

const androidDateDisplays = ['default', 'calendar', 'spinner'] as const;

export function DatePickers() {
  const { colors, isDark } = useSettings();
  const [date, setDate] = useState(firstDate);
  const [limited, setLimited] = useState(firstDate);
  const [last, setLast] = useState('none');

  const openAndroid = (display: (typeof androidDateDisplays)[number]) =>
    DateTimePickerAndroid.open({
      value: date,
      mode: 'date',
      display,
      minimumDate: firstDate,
      maximumDate: lastDay,
      onValueChange: (_event, picked) => {
        setDate(picked);
        setLast(`${display}: ${formatDate(picked)}`);
      },
      onDismiss: () => setLast(`${display}: dismissed`),
    });

  return (
    <Element
      id="OVL-08"
      title="DatePicker for dates"
      note="DateTimePicker from @react-native-community/datetimepicker. iOS shows it in the page; Android opens a dialog. Every picker here allows 12 March to 11 April 2027 only (minimumDate and maximumDate)."
    >
      {isIOS ? (
        <>
          <Caption>
            display compact: the date opens a calendar in a popup
          </Caption>
          <DateTimePicker
            testID="OVL-08-compact"
            value={limited}
            mode="date"
            display="compact"
            minimumDate={firstDate}
            maximumDate={lastDay}
            accentColor={colors.accent}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setLimited(picked)}
          />
          <Caption>display inline: the calendar is in the page</Caption>
          <DateTimePicker
            testID="OVL-08-inline"
            style={styles.stretch}
            value={date}
            mode="date"
            display="inline"
            minimumDate={firstDate}
            maximumDate={lastDay}
            accentColor={colors.accent}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setDate(picked)}
          />
          <Caption>display spinner</Caption>
          <DateTimePicker
            testID="OVL-08-spinner"
            value={date}
            mode="date"
            display="spinner"
            minimumDate={firstDate}
            maximumDate={lastDay}
            textColor={colors.onSurface}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setDate(picked)}
          />
          <Readout testID="OVL-08-result">{`compact: ${formatDate(
            limited,
          )} · inline and spinner: ${formatDate(date)}`}</Readout>
        </>
      ) : (
        <>
          <Caption>The date dialog, with each display</Caption>
          <SampleRow>
            {androidDateDisplays.map(display => (
              <DemoButton
                key={display}
                testID={`OVL-08-${display}`}
                title={display}
                onPress={() => openAndroid(display)}
              />
            ))}
          </SampleRow>
          <Readout testID="OVL-08-result">{`picked: ${formatDate(
            date,
          )} · last: ${last}`}</Readout>
        </>
      )}
    </Element>
  );
}

// MARK: OVL-09

const androidTimeDisplays = ['clock', 'spinner'] as const;

export function TimePickers() {
  const { colors, isDark } = useSettings();
  const [time, setTime] = useState(firstDate);
  const [countdown, setCountdown] = useState(new Date(2027, 2, 12, 0, 45));
  const [is24Hour, setIs24Hour] = useState(true);
  const [last, setLast] = useState('none');

  const openAndroid = (display: (typeof androidTimeDisplays)[number]) =>
    DateTimePickerAndroid.open({
      value: time,
      mode: 'time',
      display,
      is24Hour,
      onValueChange: (_event, picked) => {
        setTime(picked);
        setLast(`${display}: ${formatTime(picked)}`);
      },
      onDismiss: () => setLast(`${display}: dismissed`),
    });

  return (
    <Element
      id="OVL-09"
      title="DatePicker for times"
      note="The time picker. iOS takes the 12 or 24 hour clock from the phone's settings; Android follows is24Hour. The countdown is iOS only."
    >
      {isIOS ? (
        <>
          <Caption>mode time, display compact</Caption>
          <DateTimePicker
            testID="OVL-09-compact"
            value={time}
            mode="time"
            display="compact"
            accentColor={colors.accent}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setTime(picked)}
          />
          <Caption>mode time, display spinner, every 5 minutes</Caption>
          <DateTimePicker
            testID="OVL-09-spinner"
            value={time}
            mode="time"
            display="spinner"
            minuteInterval={5}
            textColor={colors.onSurface}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setTime(picked)}
          />
          <Caption>mode countdown: hours and minutes</Caption>
          <DateTimePicker
            testID="OVL-09-countdown"
            value={countdown}
            mode="countdown"
            textColor={colors.onSurface}
            themeVariant={isDark ? 'dark' : 'light'}
            onValueChange={(_event, picked) => setCountdown(picked)}
          />
          <Readout testID="OVL-09-result">{`time: ${formatTime(
            time,
          )} · countdown: ${countdown.getHours()} h ${countdown.getMinutes()} min`}</Readout>
        </>
      ) : (
        <>
          <LabeledSwitch
            testID="OVL-09-24-hour"
            label="is24Hour"
            value={is24Hour}
            onValueChange={setIs24Hour}
          />
          <Caption>The time dialog: the clock, and the spinner</Caption>
          <SampleRow>
            {androidTimeDisplays.map(display => (
              <DemoButton
                key={display}
                testID={`OVL-09-${display}`}
                title={display}
                onPress={() => openAndroid(display)}
              />
            ))}
          </SampleRow>
          <Readout testID="OVL-09-result">{`time: ${formatTime(
            time,
          )} · last: ${last}`}</Readout>
          <Caption>mode countdown</Caption>
          <OtherPlatformOnly platform="iOS" />
        </>
      )}
    </Element>
  );
}

// MARK: OVL-10

const wheelSizes = ['XS', 'S', 'M', 'L', 'XL'];
const wheelColors = ['Ink', 'Chalk', 'Sand', 'Sage'];
const wheelCounts = ['1', '2', '3', '4', '5', '6'];

export function Wheels() {
  const { colors, isDark } = useSettings();
  const [date, setDate] = useState(firstDate);
  const [size, setSize] = useState('M');
  const [color, setColor] = useState('Ink');
  const [count, setCount] = useState('1');

  const wheel = (
    testID: string,
    items: string[],
    value: string,
    onChange: (value: string) => void,
  ) => (
    <Picker
      testID={testID}
      style={styles.wheel}
      itemStyle={[type.bodyLarge, { color: colors.onSurface }]}
      selectedValue={value}
      onValueChange={picked => onChange(String(picked))}
    >
      {items.map(item => (
        <Picker.Item key={item} label={item} value={item} />
      ))}
    </Picker>
  );

  return (
    <Element id="OVL-10" title="Wheels">
      <Caption>DateTimePicker with display spinner</Caption>
      {isIOS ? (
        <DateTimePicker
          testID="OVL-10-date"
          value={date}
          mode="date"
          display="spinner"
          textColor={colors.onSurface}
          themeVariant={isDark ? 'dark' : 'light'}
          onValueChange={(_event, picked) => setDate(picked)}
        />
      ) : (
        <DemoButton
          testID="OVL-10-date"
          title="Open the spinner dialog"
          onPress={() =>
            DateTimePickerAndroid.open({
              value: date,
              mode: 'date',
              display: 'spinner',
              onValueChange: (_event, picked) => setDate(picked),
            })
          }
        />
      )}
      <Readout testID="OVL-10-date-result">{`date: ${formatDate(
        date,
      )}`}</Readout>
      <Caption>Three Picker wheels side by side</Caption>
      {isIOS ? (
        <>
          <View testID="OVL-10-wheels" style={styles.wheels}>
            {wheel('OVL-10-size', wheelSizes, size, setSize)}
            {wheel('OVL-10-color', wheelColors, color, setColor)}
            {wheel('OVL-10-count', wheelCounts, count, setCount)}
          </View>
          <Readout testID="OVL-10-result">{`size ${size} · ${color} · ${count}`}</Readout>
        </>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

// MARK: OVL-13

type Snack = { id: number; message: string; action?: string };

export function Snackbars() {
  const colors = useColors();
  const [queue, setQueue] = useState<Snack[]>([]);
  const [result, setResult] = useState('none');
  const next = useRef(1);
  const current = queue[0];

  // The message in front leaves after four seconds; the next one in the queue follows it.
  useEffect(() => {
    if (!current) {
      return;
    }
    const timer = setTimeout(() => {
      setQueue(items => items.slice(1));
      setResult(`${current.message}: timed out`);
    }, 4000);
    return () => clearTimeout(timer);
  }, [current]);

  const add = (snacks: Omit<Snack, 'id'>[]) =>
    setQueue(items => [
      ...items,
      ...snacks.map(snack => ({ ...snack, id: next.current++ })),
    ]);

  return (
    <Element
      id="OVL-13"
      title="Snackbar, SnackbarHost"
      note="A message of the app's own, an Animated.View at the bottom of this frame. It leaves after four seconds, and the next one in the queue follows."
    >
      <SampleRow>
        <DemoButton
          testID="OVL-13-show"
          title="Remove an item"
          onPress={() =>
            add([{ message: 'Wool coat removed', action: 'Undo' }])
          }
        />
        <DemoButton
          testID="OVL-13-queue"
          title="Queue three"
          onPress={() =>
            add([
              { message: 'Saved for later' },
              { message: 'Added to your bag', action: 'View' },
              { message: 'Your order is on its way' },
            ])
          }
        />
      </SampleRow>
      <View
        testID="OVL-13-frame"
        style={[styles.snackFrame, { borderColor: colors.outlineVariant }]}
      >
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          {`Messages show at the bottom of this frame. Waiting: ${Math.max(
            queue.length - 1,
            0,
          )}`}
        </Text>
        {current ? (
          <Animated.View
            key={current.id}
            testID="OVL-13-snackbar"
            entering={SlideInDown}
            exiting={FadeOut}
            style={[
              styles.snackbar,
              { backgroundColor: colors.inverseSurface },
            ]}
          >
            <Text
              style={[
                type.bodyMedium,
                styles.flex,
                { color: colors.inverseOnSurface },
              ]}
            >
              {current.message}
            </Text>
            {current.action ? (
              <Text
                testID="OVL-13-action"
                accessibilityRole="button"
                onPress={() => {
                  setResult(`${current.message}: ${current.action}`);
                  setQueue(items => items.slice(1));
                }}
                style={[type.labelLarge, { color: colors.accentOnInverse }]}
              >
                {current.action}
              </Text>
            ) : null}
          </Animated.View>
        ) : null}
      </View>
      <Readout testID="OVL-13-result">{`last: ${result}`}</Readout>
    </Element>
  );
}

// MARK: OVL-14

export function SystemOverlays() {
  const colors = useColors();
  const [camera, requestCamera] = useCameraPermissions();
  const input = useRef<React.ComponentRef<typeof TextInput>>(null);
  const [share, setShare] = useState('not yet');
  const [permission, setPermission] = useState('not asked');
  const [keyboard, setKeyboard] = useState(false);

  useEffect(() => {
    const shown = Keyboard.addListener('keyboardDidShow', () =>
      setKeyboard(true),
    );
    const hidden = Keyboard.addListener('keyboardDidHide', () =>
      setKeyboard(false),
    );
    return () => {
      shown.remove();
      hidden.remove();
    };
  }, []);

  const askCamera = async () => {
    if (Platform.OS === 'android') {
      const answer = await PermissionsAndroid.request(
        PermissionsAndroid.PERMISSIONS.CAMERA,
        {
          title: 'Camera',
          message: 'The demo shop uses the camera to search by photo.',
          buttonPositive: 'Allow',
          buttonNegative: 'Not now',
        },
      );
      setPermission(answer);
    } else if (camera?.status === 'undetermined') {
      // iOS shows its alert only while the app has not been answered yet.
      const answer = await requestCamera();
      setPermission(answer.status);
    } else {
      setPermission(`already ${camera?.status ?? 'unknown'}, so no alert`);
    }
  };

  return (
    <Element
      id="OVL-14"
      title="System overlays"
      note="Each one opens from a button. Another process draws most of them: the toast, the share sheet and the permission alert are not in the app's view tree."
    >
      <Caption>ToastAndroid</Caption>
      {Platform.OS === 'android' ? (
        <DemoButton
          testID="OVL-14-toast"
          title="Show a toast"
          onPress={() =>
            ToastAndroid.show('Saved for later', ToastAndroid.SHORT)
          }
        />
      ) : (
        <OtherPlatformOnly platform="Android" />
      )}
      <Caption>Share.share: the share sheet</Caption>
      <DemoButton
        testID="OVL-14-share"
        title="Share a product"
        onPress={async () => {
          const result = await Share.share({
            title: 'Linen Button Midi',
            message:
              'Linen Button Midi by Oakmere, from the rrmobile demo shop',
          });
          setShare(result.action);
        }}
      />
      <Readout testID="OVL-14-share-result">{`share: ${share}`}</Readout>
      <Caption>
        {Platform.OS === 'android'
          ? 'The camera permission, from PermissionsAndroid'
          : 'The camera permission, from expo-camera'}
      </Caption>
      <DemoButton
        testID="OVL-14-camera"
        title="Ask for the camera"
        onPress={askCamera}
      />
      <Readout testID="OVL-14-camera-result">{`camera: ${permission}`}</Readout>
      <Caption>The keyboard</Caption>
      <TextInput
        testID="OVL-14-input"
        ref={input}
        placeholder="A note for the courier"
        placeholderTextColor={colors.onSurfaceVariant}
        style={[
          type.bodyLarge,
          styles.input,
          { color: colors.onSurface, borderColor: colors.outline },
        ]}
      />
      <SampleRow>
        <DemoButton
          testID="OVL-14-keyboard"
          title="Show the keyboard"
          onPress={() => input.current?.focus()}
        />
        <DemoButton
          testID="OVL-14-dismiss"
          title="Hide it"
          onPress={() => Keyboard.dismiss()}
        />
      </SampleRow>
      <Readout testID="OVL-14-keyboard-result">{`keyboard: ${
        keyboard ? 'shown' : 'hidden'
      }`}</Readout>
    </Element>
  );
}

// MARK: OVL-51

export function ActionSheets() {
  const [answer, setAnswer] = useState('none');
  return (
    <Element
      id="OVL-51"
      title="confirmationDialog"
      note="ActionSheetIOS: the action sheet with a destructive and a cancel button, and the share sheet as an action sheet."
    >
      {isIOS ? (
        <>
          <SampleRow>
            <DemoButton
              testID="OVL-51-open"
              title="Empty the bag"
              onPress={() =>
                ActionSheetIOS.showActionSheetWithOptions(
                  {
                    title: 'Empty the bag?',
                    message:
                      'A title, a message, a destructive choice and a plain one.',
                    options: [
                      'Remove all 3 items',
                      'Move them to my saved items',
                      'Cancel',
                    ],
                    destructiveButtonIndex: 0,
                    cancelButtonIndex: 2,
                  },
                  index =>
                    setAnswer(
                      ['Remove all', 'Move to saved', 'Cancel'][index] ??
                        'none',
                    ),
                )
              }
            />
            <DemoButton
              testID="OVL-51-share"
              title="Share with an action sheet"
              onPress={() =>
                ActionSheetIOS.showShareActionSheetWithOptions(
                  {
                    message:
                      'Cobalt Tote by Larkline, from the rrmobile demo shop',
                    subject: 'Cobalt Tote',
                  },
                  () => setAnswer('share failed'),
                  (completed, method) =>
                    setAnswer(
                      completed ? `shared with ${method}` : 'share cancelled',
                    ),
                )
              }
            />
          </SampleRow>
          <Readout testID="OVL-51-result">{`last answer: ${answer}`}</Readout>
        </>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

// MARK: OVL-53

const presentationStyles = [
  'fullScreen',
  'pageSheet',
  'formSheet',
  'overFullScreen',
] as const;

export function PresentationOptions() {
  const colors = useColors();
  const answer = useValue(sheetAnswer);
  const [style, setStyle] =
    useState<(typeof presentationStyles)[number]>('pageSheet');
  const [swipe, setSwipe] = useState(true);
  const [first, setFirst] = useState(false);
  const [second, setSecond] = useState(false);

  const card = (
    testID: string,
    title: string,
    text: string,
    children: React.ReactNode,
  ) => (
    <View
      style={[
        styles.presented,
        {
          backgroundColor:
            style === 'overFullScreen' && testID === 'OVL-53-first'
              ? colors.scrim
              : colors.background,
        },
      ]}
    >
      <View
        testID={testID}
        style={[
          styles.presentedCard,
          { backgroundColor: colors.surfaceContainer },
        ]}
      >
        <Text style={[type.titleLarge, { color: colors.onSurface }]}>
          {title}
        </Text>
        <Text style={[type.bodyMedium, { color: colors.onSurfaceVariant }]}>
          {text}
        </Text>
        {children}
      </View>
    </View>
  );

  return (
    <Element
      id="OVL-53"
      title="Presentation options"
      note="How a Modal and a native-stack screen are presented. presentationStyle is iOS only."
    >
      <Caption>Modal presentationStyle</Caption>
      {isIOS ? (
        <>
          <Choice
            testID="OVL-53-style"
            options={presentationStyles}
            value={style}
            onChange={setStyle}
          />
          <LabeledSwitch
            testID="OVL-53-swipe"
            label="allowSwipeDismissal (pageSheet and formSheet)"
            value={swipe}
            onValueChange={setSwipe}
          />
        </>
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
      <DemoButton
        testID="OVL-53-open"
        title="Open a Modal"
        onPress={() => setFirst(true)}
      />
      <Modal
        testID="OVL-53-first-modal"
        visible={first}
        animationType="slide"
        presentationStyle={isIOS ? style : undefined}
        transparent={isIOS ? style === 'overFullScreen' : false}
        allowSwipeDismissal={swipe}
        onRequestClose={() => setFirst(false)}
      >
        {card(
          'OVL-53-first',
          'A Modal',
          isIOS
            ? `presentationStyle ${style}. It can open a second Modal over itself.`
            : 'It can open a second Modal over itself.',
          <SampleRow>
            <DemoButton
              testID="OVL-53-second-open"
              title="A Modal over this Modal"
              filled
              onPress={() => setSecond(true)}
            />
            <DemoButton
              testID="OVL-53-first-close"
              title="Close"
              onPress={() => setFirst(false)}
            />
          </SampleRow>,
        )}
        <Modal
          testID="OVL-53-second-modal"
          visible={second}
          animationType="slide"
          presentationStyle={isIOS ? 'formSheet' : undefined}
          onRequestClose={() => setSecond(false)}
        >
          {card(
            'OVL-53-second',
            'The second Modal',
            'Two Modals are open now, one over the other.',
            <DemoButton
              testID="OVL-53-second-close"
              title="Close"
              onPress={() => setSecond(false)}
            />,
          )}
        </Modal>
      </Modal>
      <Caption>The native stack's presentation</Caption>
      <OpenDemo id="OVL-53-modal" title="modal" />
      <OpenDemo id="OVL-53-transparent" title="transparentModal" />
      <OpenDemo id="OVL-53-contained" title="containedModal" />
      <OpenDemo id="OVL-53-full" title="fullScreenModal" />
      <Caption>A sheet with Cancel and Done in its bar</Caption>
      <OpenDemo id="OVL-53-sheet" title="New address" />
      <Readout testID="OVL-53-result">{`last answer: ${answer}`}</Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  flex: {
    flex: 1,
  },
  stretch: {
    alignSelf: 'stretch',
  },
  wheels: {
    flexDirection: 'row',
    alignSelf: 'stretch',
  },
  wheel: {
    flex: 1,
  },
  snackFrame: {
    alignSelf: 'stretch',
    height: 150,
    padding: 12,
    borderWidth: 1,
    borderRadius: radius.small,
    justifyContent: 'space-between',
    overflow: 'hidden',
  },
  snackbar: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    paddingHorizontal: 16,
    paddingVertical: 14,
    borderRadius: radius.extraSmall,
  },
  input: {
    alignSelf: 'stretch',
    borderWidth: 1,
    borderRadius: radius.small,
    paddingHorizontal: 12,
    paddingVertical: 10,
  },
  presented: {
    flex: 1,
    padding: 24,
    justifyContent: 'center',
  },
  presentedCard: {
    padding: 24,
    gap: 12,
    borderRadius: radius.large,
    alignItems: 'flex-start',
  },
});
