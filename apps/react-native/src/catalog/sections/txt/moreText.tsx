import React, { useEffect, useState } from 'react';
import {
  Platform,
  Pressable,
  StyleSheet,
  Switch,
  Text,
  TextStyle,
  useWindowDimensions,
  View,
} from 'react-native';
import { useColors } from '../../../settings/Settings';
import { type } from '../../../theme/type';
import {
  Caption,
  Element,
  OtherPlatformOnly,
  Readout,
} from '../../components/Element';
import { hasPluralRules, itemsInBag, languages, strings } from './strings';
import { Body, RunSwitch, SmallButton } from './ui';

// Rows TXT-51, TXT-55, TXT-56 and TXT-R01 to TXT-R03 of the Text section: text the app updates,
// sizes that follow the text size, localized strings, and what React Native makes of nested,
// mixed and odd text.

// MARK: - TXT-51

/** Runs a formatter, or says that the engine lacks it, as Hermes may for some of Intl. */
function formatted(format: () => string): string {
  try {
    return format();
  } catch {
    return 'not in this JavaScript engine';
  }
}

type ListFormatConstructor = new (
  locale: string | undefined,
  options: { style: 'long'; type: 'conjunction' },
) => { format: (items: string[]) => string };

// Intl.ListFormat is newer than the TypeScript library this app targets, so it is looked up.
const ListFormat = (Intl as unknown as { ListFormat?: ListFormatConstructor })
  .ListFormat;

const saleLength = 15 * 60 * 1000;

function twoDigits(value: number): string {
  return String(value).padStart(2, '0');
}

function minutesAndSeconds(milliseconds: number): string {
  const seconds = Math.floor(milliseconds / 1000);
  return `${twoDigits(Math.floor(seconds / 60))}:${twoDigits(seconds % 60)}`;
}

export function SelfUpdatingText() {
  const [opened] = useState(() => Date.now());
  const [now, setNow] = useState(opened);
  const [running, setRunning] = useState(false);

  useEffect(() => {
    if (!running) {
      return;
    }
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, [running]);

  const clock = formatted(() =>
    new Intl.DateTimeFormat(undefined, {
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
    }).format(new Date(now)),
  );
  const values: { key: string; text: string }[] = [
    {
      key: 'number',
      text: formatted(() => new Intl.NumberFormat().format(1234567.891)),
    },
    {
      key: 'price',
      text: formatted(() =>
        new Intl.NumberFormat(undefined, {
          style: 'currency',
          currency: 'EUR',
        }).format(129.5),
      ),
    },
    {
      key: 'percent',
      text: formatted(() =>
        new Intl.NumberFormat(undefined, { style: 'percent' }).format(0.25),
      ),
    },
    {
      key: 'date',
      text: formatted(() =>
        new Intl.DateTimeFormat(undefined, {
          day: 'numeric',
          month: 'long',
          year: 'numeric',
        }).format(new Date(1_797_000_000_000)),
      ),
    },
    {
      key: 'list',
      text: formatted(() => {
        if (!ListFormat) {
          throw new Error('No Intl.ListFormat');
        }
        return new ListFormat(undefined, {
          style: 'long',
          type: 'conjunction',
        }).format(['S', 'M', 'L']);
      }),
    },
  ];

  return (
    <Element
      id="TXT-51"
      title="Text that updates by itself"
      note="While Running is on, a timer sets the first three lines every second. Off, they keep the moment this page opened."
    >
      <RunSwitch
        testID="TXT-51-switch"
        value={running}
        onValueChange={setRunning}
      />
      <Caption>A clock</Caption>
      <Body testID="TXT-51-clock" style={styles.tabular}>
        {clock}
      </Body>
      <Caption>Time since this page opened</Caption>
      <Body testID="TXT-51-timer" style={styles.tabular}>
        {minutesAndSeconds(now - opened)}
      </Body>
      <Caption>A countdown to the end of a 15-minute sale</Caption>
      <Body testID="TXT-51-countdown" style={styles.tabular}>
        {minutesAndSeconds(Math.max(0, saleLength - (now - opened)))}
      </Body>
      <Caption>Values formatted with Intl</Caption>
      {values.map(value => (
        <Body key={value.key} testID={`TXT-51-${value.key}`}>
          {value.text}
        </Body>
      ))}
    </Element>
  );
}

// MARK: - TXT-55

const ramps = [
  { ramp: 'largeTitle', fontSize: 34 },
  { ramp: 'title2', fontSize: 22 },
  { ramp: 'body', fontSize: 17 },
  { ramp: 'caption2', fontSize: 11 },
] as const;

export function ScaledSizes() {
  const { fontScale } = useWindowDimensions();
  return (
    <Element
      id="TXT-55"
      title="Sizes that follow the text size"
      note="Change the phone's text size and come back. dynamicTypeRamp is iOS only."
    >
      <Readout testID="TXT-55-font-scale">{`font scale: ${fontScale.toFixed(
        2,
      )}`}</Readout>
      <Caption>allowFontScaling true, the default</Caption>
      <Body testID="TXT-55-scales">This text follows the text size.</Body>
      <Caption>allowFontScaling false</Caption>
      <Body testID="TXT-55-fixed" allowFontScaling={false}>
        This text keeps its size.
      </Body>
      <Caption>maxFontSizeMultiplier 1.5</Caption>
      <Body testID="TXT-55-capped" maxFontSizeMultiplier={1.5}>
        This text grows to one and a half times its size, no more.
      </Body>
      <Caption>iOS: dynamicTypeRamp</Caption>
      {Platform.OS === 'ios' ? (
        ramps.map(({ ramp, fontSize }) => (
          <Body
            key={ramp}
            testID={`TXT-55-ramp-${ramp}`}
            dynamicTypeRamp={ramp}
            style={{ fontSize, lineHeight: Math.round(fontSize * 1.3) }}
          >
            {`Scaled like ${ramp}`}
          </Body>
        ))
      ) : (
        <OtherPlatformOnly platform="iOS" />
      )}
    </Element>
  );
}

// MARK: - TXT-56

export function LocalizedText() {
  const colors = useColors();
  const [count, setCount] = useState(1);
  return (
    <Element
      id="TXT-56"
      title="Localized text"
      note={`The strings come from the app's own string table. The plural forms are picked by ${
        hasPluralRules
          ? 'Intl.PluralRules'
          : "the app's own rules, because this engine has no Intl.PluralRules"
      }.`}
    >
      <Caption>One key in three languages</Caption>
      {languages.map(language => (
        <Body
          key={language}
          testID={`TXT-56-welcome-${language}`}
          style={language === 'ar' ? styles.rightToLeft : undefined}
        >
          {strings.welcome[language]}
        </Body>
      ))}
      <Caption>Grammar agreement: the noun follows the number</Caption>
      <View style={styles.stepper}>
        <SmallButton
          testID="TXT-56-less"
          title="−"
          onPress={() => setCount(value => Math.max(0, value - 1))}
        />
        <Text
          testID="TXT-56-count"
          style={[type.titleLarge, styles.tabular, { color: colors.onSurface }]}
        >
          {count}
        </Text>
        <SmallButton
          testID="TXT-56-more"
          title="+"
          onPress={() => setCount(value => Math.min(12, value + 1))}
        />
      </View>
      {languages.map(language => (
        <Body
          key={language}
          testID={`TXT-56-items-${language}`}
          style={language === 'ar' ? styles.rightToLeft : undefined}
        >
          {itemsInBag(language, count)}
        </Body>
      ))}
      <Caption>Thai</Caption>
      <Body testID="TXT-56-thai">{strings.thai}</Body>
    </Element>
  );
}

// MARK: - TXT-R01

const words = [
  'Linen',
  'shirts',
  'and',
  'wool',
  'coats',
  'ship',
  'free',
  'over',
  'eighty',
  'today',
];

export function ManySpans() {
  const colors = useColors();
  const [last, setLast] = useState('none');

  // Each of the 40 spans overrides one style, in turn.
  const overrides: TextStyle[] = [
    { fontWeight: '700' },
    { fontStyle: 'italic' },
    { color: colors.accent },
    { textDecorationLine: 'underline' },
    { backgroundColor: colors.accentContainer },
    { fontSize: 19 },
    { letterSpacing: 2 },
    { textDecorationLine: 'line-through' },
    { color: colors.error },
    { fontVariant: ['small-caps'] },
  ];
  const styleOf = (span: number) => overrides[span % overrides.length];

  return (
    <Element
      id="TXT-R01"
      title="Many nested spans"
      note="One paragraph of 40 spans, three levels deep. Two of them can be tapped. React Native draws it all as one native text view."
    >
      <Body testID="TXT-R01-paragraph">
        {words.map((word, group) => {
          const first = group * 4;
          return (
            <Text key={word} style={styleOf(first)}>
              {`${word} `}
              <Text
                style={styleOf(first + 1)}
                onPress={
                  group === 3 ? () => setLast('the span in group 4') : undefined
                }
              >
                {`(${group + 1}a) `}
              </Text>
              <Text style={styleOf(first + 2)}>
                {`(${group + 1}b `}
                <Text
                  style={styleOf(first + 3)}
                  onPress={
                    group === 7
                      ? () => setLast('the deepest span in group 8')
                      : undefined
                  }
                >
                  {`${group + 1}c`}
                </Text>
                {') '}
              </Text>
            </Text>
          );
        })}
      </Body>
      <Readout testID="TXT-R01-readout">{`last tapped: ${last}`}</Readout>
    </Element>
  );
}

// MARK: - TXT-R02

export function ViewInText() {
  const colors = useColors();
  const [taps, setTaps] = useState(0);
  return (
    <Element
      id="TXT-R02"
      title="A View inside Text"
      note="A View inside a Text is laid out with the text, but it stays a native view of its own."
    >
      <Body testID="TXT-R02-text">
        {'A colored box '}
        <View
          testID="TXT-R02-box"
          style={[styles.inlineBox, { backgroundColor: colors.accent }]}
        />
        {' and a small button '}
        <Pressable
          testID="TXT-R02-button"
          accessibilityRole="button"
          onPress={() => setTaps(value => value + 1)}
          style={({ pressed }) => [
            styles.inlineButton,
            {
              backgroundColor: pressed ? colors.accent : colors.primary,
            },
          ]}
        >
          <Text style={[type.labelSmall, { color: colors.onPrimary }]}>
            Tap
          </Text>
        </Pressable>
        {' sit in the middle of this sentence, which wraps onto a second line.'}
      </Body>
      <Readout testID="TXT-R02-readout">{`taps: ${taps}`}</Readout>
    </Element>
  );
}

// MARK: - TXT-R03

export function OddText() {
  const colors = useColors();
  const [shown, setShown] = useState(true);
  const box = [styles.oddBox, { borderColor: colors.outlineVariant }];
  return (
    <Element
      id="TXT-R03"
      title="Empty and odd text"
      note="Each sample has a border, so an empty one still shows where it is."
    >
      <Caption>An empty Text</Caption>
      <Body testID="TXT-R03-empty" style={box} />
      <Caption>Spaces only</Caption>
      <Body testID="TXT-R03-spaces" style={box}>
        {'     '}
      </Body>
      <Caption>Line breaks, one of them empty</Caption>
      <Body testID="TXT-R03-line-breaks" style={box}>
        {'One\nTwo\n\nFour'}
      </Body>
      <Caption>A number as the child</Caption>
      <Body testID="TXT-R03-number" style={box}>
        {42}
      </Body>
      <Caption>A span that comes and goes</Caption>
      <View style={styles.switchRow}>
        <Switch
          testID="TXT-R03-switch"
          accessibilityLabel="Show the span"
          value={shown}
          onValueChange={setShown}
        />
        <Body>Show the span</Body>
      </View>
      <Body testID="TXT-R03-span" style={box}>
        {'Before, '}
        {shown ? (
          <Text style={[styles.bold, { color: colors.accent }]}>
            the span,{' '}
          </Text>
        ) : null}
        after.
      </Body>
    </Element>
  );
}

const styles = StyleSheet.create({
  tabular: {
    fontVariant: ['tabular-nums'],
  },
  bold: {
    fontWeight: '700',
  },
  rightToLeft: {
    alignSelf: 'stretch',
    writingDirection: 'rtl',
    textAlign: 'right',
  },
  stepper: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 16,
  },
  inlineBox: {
    width: 14,
    height: 14,
    borderRadius: 3,
  },
  inlineButton: {
    paddingHorizontal: 8,
    paddingVertical: 2,
    borderRadius: 8,
  },
  oddBox: {
    borderWidth: 1,
    minWidth: 40,
    paddingHorizontal: 4,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
});
