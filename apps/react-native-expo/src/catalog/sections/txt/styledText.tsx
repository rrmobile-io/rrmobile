import React, { useEffect, useState } from 'react';
import {
  Animated,
  Easing,
  Linking,
  Platform,
  StyleSheet,
  Text,
  TextStyle,
  View,
} from 'react-native';
import { Image } from 'expo-image';
import Slider from '@react-native-community/slider';
import { Ionicons } from '@expo/vector-icons';
import { demoImage, productImage } from '../../../data/demoImages';
import { useColors } from '../../../settings/Settings';
import { TextStyleName, type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { Body, longText, RunSwitch } from './ui';

// Rows TXT-01 to TXT-12 of the Text section: how a Text is styled, cut, sized, joined from
// spans, linked, selected, moved and decorated.

// MARK: - TXT-01

const scaleNames = Object.keys(type) as TextStyleName[];
const weights: TextStyle['fontWeight'][] = [
  '100',
  '200',
  '300',
  '400',
  '500',
  '600',
  '700',
  '800',
  '900',
];
const alignments: TextStyle['textAlign'][] = [
  'auto',
  'left',
  'center',
  'right',
];

export function TypeScale() {
  const colors = useColors();
  return (
    <Element
      id="TXT-01"
      title="Text: type scale, color, alignment"
      note="Android draws only the weights its font has, so some of the nine weights look alike there."
    >
      <Caption>The app's type scale</Caption>
      {scaleNames.map(name => (
        <Text
          key={name}
          testID={`TXT-01-scale-${name}`}
          numberOfLines={1}
          style={[type[name], { color: colors.onSurface }]}
        >
          {name}
        </Text>
      ))}
      <Caption>fontWeight 100 to 900</Caption>
      {weights.map(weight => (
        <Body
          key={String(weight)}
          testID={`TXT-01-weight-${String(weight)}`}
          style={[type.titleMedium, { fontWeight: weight }]}
        >
          {`Weight ${String(weight)}`}
        </Body>
      ))}
      <Caption>fontStyle italic</Caption>
      <Body testID="TXT-01-italic" style={styles.italic}>
        Italic text
      </Body>
      <Caption>Colors</Caption>
      <Body testID="TXT-01-color-primary" style={{ color: colors.primary }}>
        Primary
      </Body>
      <Body testID="TXT-01-color-accent" style={{ color: colors.accent }}>
        Accent
      </Body>
      <Body
        testID="TXT-01-color-muted"
        style={{ color: colors.onSurfaceVariant }}
      >
        Muted
      </Body>
      <Body testID="TXT-01-color-error" style={{ color: colors.error }}>
        Error
      </Body>
      <Caption>textAlign: auto, left, center, right</Caption>
      {alignments.map(align => (
        <Body
          key={align}
          testID={`TXT-01-align-${align}`}
          style={[styles.stretch, { textAlign: align }]}
        >
          {`Aligned ${align}`}
        </Body>
      ))}
      <Caption>textAlign: justify, on a paragraph</Caption>
      <Body
        testID="TXT-01-align-justify"
        style={[styles.stretch, styles.justify]}
      >
        {longText}
      </Body>
    </Element>
  );
}

// MARK: - TXT-02

const ellipsizeModes = ['head', 'middle', 'tail', 'clip'] as const;
const breakStrategies = ['simple', 'highQuality', 'balanced'] as const;
const hyphenations = ['none', 'normal', 'full'] as const;
const lineBreaksIOS = ['none', 'standard', 'hangul-word', 'push-out'] as const;

export function Overflow() {
  const colors = useColors();
  const column = [styles.column, { borderColor: colors.outlineVariant }];
  return (
    <Element
      id="TXT-02"
      title="Text: overflow and wrapping"
      note="textBreakStrategy and android_hyphenationFrequency work on Android only, lineBreakStrategyIOS on iOS only. Both are set on both platforms."
    >
      {ellipsizeModes.map(mode => (
        <React.Fragment key={mode}>
          <Caption>{`numberOfLines 1, ellipsizeMode ${mode}`}</Caption>
          <Body
            testID={`TXT-02-ellipsize-${mode}`}
            numberOfLines={1}
            ellipsizeMode={mode}
          >
            {longText}
          </Body>
        </React.Fragment>
      ))}
      <Caption>numberOfLines 2</Caption>
      <Body testID="TXT-02-lines-2" numberOfLines={2}>
        {longText}
      </Body>
      <Caption>numberOfLines 0: the whole paragraph</Caption>
      <Body testID="TXT-02-lines-0" numberOfLines={0}>
        {longText}
      </Body>
      <Caption>Android: textBreakStrategy, in a narrow column</Caption>
      {breakStrategies.map(strategy => (
        <Body
          key={strategy}
          testID={`TXT-02-break-${strategy}`}
          textBreakStrategy={strategy}
          style={column}
        >
          {`${strategy}: ${longText}`}
        </Body>
      ))}
      <Caption>Android: android_hyphenationFrequency</Caption>
      {hyphenations.map(frequency => (
        <Body
          key={frequency}
          testID={`TXT-02-hyphenation-${frequency}`}
          android_hyphenationFrequency={frequency}
          style={column}
        >
          {`${frequency}: Incomprehensibilities, internationalization and characteristically uncharacteristic words.`}
        </Body>
      ))}
      <Caption>iOS: lineBreakStrategyIOS</Caption>
      {lineBreaksIOS.map(strategy => (
        <Body
          key={strategy}
          testID={`TXT-02-linebreak-${strategy}`}
          lineBreakStrategyIOS={strategy}
          style={column}
        >
          {`${strategy}: ${longText}`}
        </Body>
      ))}
    </Element>
  );
}

// MARK: - TXT-03

export function AutoSize() {
  const colors = useColors();
  const [width, setWidth] = useState(200);
  const box = [styles.fitBox, { borderColor: colors.outlineVariant }];
  return (
    <Element
      id="TXT-03"
      title="Text: auto size"
      note="The same 40-point sentence shrinks to fit its box. minimumFontScale is iOS only: Android shrinks as far as it must."
    >
      <Caption>adjustsFontSizeToFit in a wide box</Caption>
      <View style={[box, styles.stretch]}>
        <Body
          testID="TXT-03-wide"
          numberOfLines={1}
          adjustsFontSizeToFit
          minimumFontScale={0.2}
          style={styles.fortyPoints}
        >
          Sized to fit
        </Body>
      </View>
      <Caption>In a box 120 points wide</Caption>
      <View style={[box, styles.narrow]}>
        <Body
          testID="TXT-03-narrow"
          numberOfLines={1}
          adjustsFontSizeToFit
          minimumFontScale={0.2}
          style={styles.fortyPoints}
        >
          Sized to fit
        </Body>
      </View>
      <Caption>Two lines, in a box the slider narrows</Caption>
      <View testID="TXT-03-box" style={[box, { width }]}>
        <Body
          testID="TXT-03-fitted"
          numberOfLines={2}
          adjustsFontSizeToFit
          minimumFontScale={0.3}
          style={styles.fortyPoints}
        >
          Free delivery over 80
        </Body>
      </View>
      <Slider
        testID="TXT-03-slider"
        style={styles.slider}
        minimumValue={80}
        maximumValue={320}
        step={1}
        value={width}
        onValueChange={setWidth}
        minimumTrackTintColor={colors.primary}
        maximumTrackTintColor={colors.outlineVariant}
        thumbTintColor={colors.primary}
      />
      <Readout testID="TXT-03-readout">{`box width: ${width}`}</Readout>
    </Element>
  );
}

// MARK: - TXT-04

export function Spans() {
  const colors = useColors();
  return (
    <Element id="TXT-04" title="Text: several styles in one string">
      <Caption>Nested Text: one native text view</Caption>
      <Body testID="TXT-04-spans">
        {'Normal, '}
        <Text style={styles.bold}>bold</Text>
        {', '}
        <Text style={styles.italic}>italic</Text>
        {', '}
        <Text style={{ color: colors.accent }}>colored</Text>
        {', '}
        <Text
          style={{
            backgroundColor: colors.accentContainer,
            color: colors.onAccentContainer,
          }}
        >
          highlighted
        </Text>
        {', '}
        <Text style={styles.underline}>underlined</Text>
        {', '}
        <Text style={styles.strike}>struck through</Text>
        {', '}
        <Text style={styles.larger}>larger</Text>
        {', '}
        <Text style={styles.smaller}>smaller</Text>
        {' and '}
        <Text style={styles.smallCaps}>Small Caps</Text>.
      </Body>
      <Caption>Text inside text</Caption>
      <Body testID="TXT-04-price">
        {'Total '}
        <Text style={[styles.bold, { color: colors.accent }]}>129.00</Text>
        {' today, '}
        <Text style={styles.strike}>was 159.00</Text>.
      </Body>
    </Element>
  );
}

// MARK: - TXT-05

const detectorTypes = [
  { type: 'phoneNumber', text: 'Call +1 555 0142 for help with an order.' },
  { type: 'link', text: 'Read more at https://example.com/help today.' },
  { type: 'email', text: 'Write to help@example.com with your order number.' },
  {
    type: 'all',
    text: 'All three: +1 555 0142, https://example.com and help@example.com.',
  },
] as const;

export function Links() {
  const colors = useColors();
  const [lastTap, setLastTap] = useState('Nothing tapped yet');
  const link = [styles.underline, { color: colors.accent }];
  return (
    <Element
      id="TXT-05"
      title="Text: links"
      note="The size guide opens example.com in the browser through Linking; the other spans only run an action. dataDetectorType is Android only."
    >
      <Caption>Spans with onPress</Caption>
      <Body testID="TXT-05-links">
        {'Read the '}
        <Text
          style={link}
          accessibilityRole="link"
          onPress={() => {
            setLastTap('Opened the URL of the size guide');
            Linking.openURL('https://example.com/size-guide').catch(() =>
              setLastTap('The size guide could not be opened'),
            );
          }}
        >
          size guide
        </Text>
        {', the '}
        <Text
          style={link}
          accessibilityRole="link"
          onPress={() => setLastTap('Ran the action of the returns policy')}
        >
          returns policy
        </Text>
        {' or the '}
        <Text
          style={link}
          accessibilityRole="link"
          onPress={() => setLastTap('Ran the action of the delivery times')}
        >
          delivery times
        </Text>
        .
      </Body>
      <Readout testID="TXT-05-readout">{lastTap}</Readout>
      <Caption>Android: dataDetectorType phoneNumber, link, email, all</Caption>
      {detectorTypes.map(detector => (
        <Body
          key={detector.type}
          testID={`TXT-05-detector-${detector.type}`}
          dataDetectorType={detector.type}
        >
          {detector.text}
        </Body>
      ))}
    </Element>
  );
}

// MARK: - TXT-06

export function InlineContent() {
  const colors = useColors();
  return (
    <Element
      id="TXT-06"
      title="Text: inline content"
      note="An expo-image inside a Text is laid out with the text, as an inline view. The icons are glyphs of an icon font, so they are spans."
    >
      <Caption>An icon font glyph inside a sentence</Caption>
      <Body testID="TXT-06-icon">
        {'Adjust your fit '}
        <Ionicons name="options-outline" size={18} color={colors.accent} />
        {' in settings at any time.'}
      </Body>
      <Body testID="TXT-06-icon-accent" style={{ color: colors.accent }}>
        {'Rated '}
        <Ionicons name="star" size={15} color={colors.accent} />
        {' 4.8 by 212 people.'}
      </Body>
      <Caption>A picture at the line's height</Caption>
      <Body testID="TXT-06-image-line">
        {'Sold by '}
        <Image
          testID="TXT-06-image-small"
          source={{ uri: demoImage('avatar-01') }}
          style={styles.inlineSmall}
        />
        {' the shop itself, shipped within two days.'}
      </Body>
      <Caption>A picture taller than the line</Caption>
      <Body testID="TXT-06-image-tall-line">
        {'Also in blue '}
        <Image
          testID="TXT-06-image-tall"
          source={{ uri: productImage(1, 'a') }}
          style={styles.inlineTall}
        />
        {' and in two more colors.'}
      </Body>
    </Element>
  );
}

// MARK: - TXT-08

export function Selectable() {
  const colors = useColors();
  return (
    <Element
      id="TXT-08"
      title="textSelection"
      note="Long-press to select. Android shows a floating toolbar, iOS the edit menu; both are drawn outside the page."
    >
      <Body testID="TXT-08-selectable" selectable>
        This line can be selected.
      </Body>
      <Body testID="TXT-08-not-selectable" selectable={false}>
        This line cannot be selected.
      </Body>
      <Caption>selectionColor</Caption>
      <Body
        testID="TXT-08-selection-color"
        selectable
        selectionColor={colors.accent}
      >
        This line is selected in the accent color.
      </Body>
    </Element>
  );
}

// MARK: - TXT-09

const marqueeText = `Free delivery over 80. Free returns within 30 days. New drops every Friday. ${longText}`;

export function Marquee() {
  const [running, setRunning] = useState(false);
  const [textWidth, setTextWidth] = useState(0);
  const [offset] = useState(() => new Animated.Value(0));

  // The native driver moves the line, so no JavaScript runs while it scrolls.
  useEffect(() => {
    if (!running || textWidth === 0) {
      offset.setValue(0);
      return;
    }
    const loop = Animated.loop(
      Animated.timing(offset, {
        toValue: -textWidth,
        duration: textWidth * 12,
        easing: Easing.linear,
        useNativeDriver: true,
      }),
    );
    loop.start();
    return () => loop.stop();
  }, [running, textWidth, offset]);

  return (
    <Element
      id="TXT-09"
      title="Modifier.basicMarquee"
      note="React Native has no marquee. Animated.loop moves one line of text without end; two copies make the loop seamless."
    >
      <RunSwitch
        testID="TXT-09-switch"
        value={running}
        onValueChange={setRunning}
      />
      <View testID="TXT-09-box" style={[styles.stretch, styles.marqueeBox]}>
        <Animated.View
          style={[styles.marqueeTrack, { transform: [{ translateX: offset }] }]}
        >
          <Body
            testID="TXT-09-text"
            numberOfLines={1}
            onLayout={event => setTextWidth(event.nativeEvent.layout.width)}
          >
            {`${marqueeText}      `}
          </Body>
          <Body numberOfLines={1}>{`${marqueeText}      `}</Body>
        </Animated.View>
      </View>
    </Element>
  );
}

// MARK: - TXT-10

const families = Platform.select({
  ios: { mono: 'Menlo', serif: 'Georgia', second: 'Avenir Next' },
  default: {
    mono: 'monospace',
    serif: 'serif',
    second: 'sans-serif-condensed',
  },
});

export function FontsAndScripts() {
  return (
    <Element
      id="TXT-10"
      title="Fonts and scripts"
      note="The font names differ by platform, so they are picked with Platform.select. No font is bundled yet: a second system family stands in for it, in two weights."
    >
      <Caption>Font families</Caption>
      <Body testID="TXT-10-system">The system font</Body>
      <Body testID="TXT-10-mono" style={{ fontFamily: families.mono }}>
        {`Monospaced: ${families.mono}`}
      </Body>
      <Body testID="TXT-10-serif" style={{ fontFamily: families.serif }}>
        {`Serif: ${families.serif}`}
      </Body>
      <Caption>A second family in two weights</Caption>
      <Body
        testID="TXT-10-family-regular"
        style={[styles.regular, { fontFamily: families.second }]}
      >
        {`${families.second}, regular`}
      </Body>
      <Body
        testID="TXT-10-family-bold"
        style={[styles.bold, { fontFamily: families.second }]}
      >
        {`${families.second}, bold`}
      </Body>
      <Caption>Emoji</Caption>
      <Body testID="TXT-10-emoji">New in: 👟 🧢 🧦 🔥 ✅</Body>
      <Caption>Right-to-left scripts</Caption>
      <Body testID="TXT-10-arabic">مرحبا بك في المتجر</Body>
      <Body testID="TXT-10-hebrew">ברוכים הבאים לחנות</Body>
      <Caption>Mixed directions in one line</Caption>
      <Body testID="TXT-10-mixed">Size 42 מידה and مقاس 42 in stock</Body>
      <Caption>Devanagari and Thai</Caption>
      <Body testID="TXT-10-devanagari">दुकान में आपका स्वागत है</Body>
      <Body testID="TXT-10-thai">ยินดีต้อนรับสู่ร้านค้า</Body>
      <Caption>Chinese, Japanese, Korean</Caption>
      <Body testID="TXT-10-cjk">运动鞋 / スニーカー / 운동화</Body>
    </Element>
  );
}

// MARK: - TXT-11

export function InheritedStyle() {
  const colors = useColors();
  return (
    <Element
      id="TXT-11"
      title="Inherited style"
      note="Spans take the color and font of the Text around them. A View passes nothing on: its Text draws in React Native's defaults."
    >
      <Caption>A parent Text with a color and a font</Caption>
      <Text
        testID="TXT-11-parent"
        style={[type.titleLarge, styles.italic, { color: colors.accent }]}
      >
        {'Spans take the parent’s style, '}
        <Text>like this one</Text>
        {', '}
        <Text
          style={[type.bodyMedium, styles.upright, { color: colors.onSurface }]}
        >
          and this span overrides it
        </Text>
        .
      </Text>
      <Caption>A Text inside a View with a white background of its own</Caption>
      <View testID="TXT-11-view" style={styles.whiteBox}>
        <Text testID="TXT-11-default">
          This Text sets no style: black, at the default size.
        </Text>
      </View>
    </Element>
  );
}

// MARK: - TXT-12

const decorationStyles = ['solid', 'double', 'dotted', 'dashed'] as const;
const transforms = ['uppercase', 'lowercase', 'capitalize'] as const;
const verticalAlignments = ['top', 'center', 'bottom'] as const;
const verticalAligns = ['top', 'middle', 'bottom'] as const;

export function Decoration() {
  const colors = useColors();
  const tall = [styles.tallBox, { backgroundColor: colors.surfaceContainer }];
  return (
    <Element
      id="TXT-12"
      title="Text decoration"
      note="The style and color of a decoration are iOS only. includeFontPadding, textAlignVertical and verticalAlign are Android only."
    >
      <Caption>textShadowColor, textShadowOffset, textShadowRadius</Caption>
      <Text
        testID="TXT-12-shadow"
        style={[
          type.headlineMedium,
          styles.shadow,
          { color: colors.onSurface, textShadowColor: colors.accent },
        ]}
      >
        Drop shadow
      </Text>
      <Caption>letterSpacing 6</Caption>
      <Body testID="TXT-12-letter-spacing" style={styles.wide}>
        WIDE TRACKING
      </Body>
      <Caption>lineHeight 28</Caption>
      <Body testID="TXT-12-line-height" style={styles.tallLines}>
        {longText}
      </Body>
      <Caption>iOS: textDecorationStyle, with textDecorationColor</Caption>
      {decorationStyles.map(decoration => (
        <Body
          key={decoration}
          testID={`TXT-12-decoration-${decoration}`}
          style={[
            styles.underline,
            {
              textDecorationStyle: decoration,
              textDecorationColor: colors.accent,
            },
          ]}
        >
          {`Underline, ${decoration}`}
        </Body>
      ))}
      <Caption>textTransform</Caption>
      {transforms.map(transform => (
        <Body
          key={transform}
          testID={`TXT-12-transform-${transform}`}
          style={{ textTransform: transform }}
        >
          {`made ${transform} by textTransform`}
        </Body>
      ))}
      <Caption>fontVariant small-caps</Caption>
      <Body testID="TXT-12-small-caps" style={styles.smallCaps}>
        Small Caps From Lower Case
      </Body>
      <Caption>fontVariant tabular-nums: both rows have the same width</Caption>
      <Body
        testID="TXT-12-tabular-1"
        style={[styles.tabular, { borderColor: colors.outlineVariant }]}
      >
        1111.11
      </Body>
      <Body
        testID="TXT-12-tabular-2"
        style={[styles.tabular, { borderColor: colors.outlineVariant }]}
      >
        9080.56
      </Body>
      <Caption>Android: includeFontPadding true and false</Caption>
      <View style={styles.sideBySide}>
        <Body
          testID="TXT-12-font-padding-on"
          style={[styles.padded, { backgroundColor: colors.accentContainer }]}
        >
          Padded
        </Body>
        <Body
          testID="TXT-12-font-padding-off"
          style={[
            styles.padded,
            styles.noFontPadding,
            { backgroundColor: colors.accentContainer },
          ]}
        >
          Not padded
        </Body>
      </View>
      <Caption>Android: textAlignVertical in a tall box</Caption>
      <View style={styles.sideBySide}>
        {verticalAlignments.map(alignment => (
          <Body
            key={alignment}
            testID={`TXT-12-align-vertical-${alignment}`}
            style={[tall, { textAlignVertical: alignment }]}
          >
            {alignment}
          </Body>
        ))}
      </View>
      <Caption>Android: verticalAlign in a tall box</Caption>
      <View style={styles.sideBySide}>
        {verticalAligns.map(alignment => (
          <Body
            key={alignment}
            testID={`TXT-12-vertical-align-${alignment}`}
            style={[tall, { verticalAlign: alignment }]}
          >
            {alignment}
          </Body>
        ))}
      </View>
    </Element>
  );
}

const styles = StyleSheet.create({
  stretch: {
    alignSelf: 'stretch',
  },
  justify: {
    textAlign: 'justify',
  },
  regular: {
    fontWeight: '400',
  },
  bold: {
    fontWeight: '700',
  },
  shadow: {
    textShadowOffset: { width: 3, height: 3 },
    textShadowRadius: 3,
  },
  italic: {
    fontStyle: 'italic',
  },
  upright: {
    fontStyle: 'normal',
  },
  underline: {
    textDecorationLine: 'underline',
  },
  strike: {
    textDecorationLine: 'line-through',
  },
  larger: {
    fontSize: 22,
  },
  smaller: {
    fontSize: 11,
  },
  smallCaps: {
    fontVariant: ['small-caps'],
  },
  column: {
    width: 200,
    borderWidth: StyleSheet.hairlineWidth,
    padding: 4,
  },
  fitBox: {
    height: 56,
    borderWidth: 1,
    justifyContent: 'center',
  },
  narrow: {
    width: 120,
  },
  fortyPoints: {
    fontSize: 40,
  },
  slider: {
    alignSelf: 'stretch',
    height: 40,
  },
  inlineSmall: {
    width: 18,
    height: 18,
    borderRadius: 9,
  },
  inlineTall: {
    width: 44,
    height: 44,
    borderRadius: 6,
  },
  marqueeBox: {
    height: 24,
    overflow: 'hidden',
  },
  marqueeTrack: {
    flexDirection: 'row',
    // Wide enough for both copies of the line, so neither wraps.
    width: 6000,
  },
  whiteBox: {
    backgroundColor: '#FFFFFF',
    borderColor: '#D6D0C7',
    borderWidth: 1,
    borderRadius: 8,
    padding: 12,
  },
  wide: {
    letterSpacing: 6,
  },
  tallLines: {
    lineHeight: 28,
  },
  tabular: {
    fontVariant: ['tabular-nums'],
    borderWidth: 1,
    paddingHorizontal: 4,
  },
  sideBySide: {
    flexDirection: 'row',
    gap: 8,
  },
  padded: {
    fontSize: 22,
  },
  noFontPadding: {
    includeFontPadding: false,
  },
  tallBox: {
    width: 90,
    height: 64,
    paddingHorizontal: 6,
  },
});
