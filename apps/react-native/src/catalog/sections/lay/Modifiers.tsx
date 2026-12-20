import React, { useState } from 'react';
import { I18nManager, Pressable, StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@react-native-vector-icons/ionicons';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { Block, Stage } from '../srf/parts';

// Rows LAY-10, LAY-11, LAY-12 and LAY-14: sizes, positions, visibility and direction.

// MARK: LAY-10

export function Sizes() {
  const colors = useColors();
  const outline = { borderColor: colors.outline };
  return (
    <Element id="LAY-10" title="Size modifiers">
      <Caption>width and height: 120 by 44, and 44 by 44</Caption>
      <SampleRow>
        <View testID="LAY-10-fixed" style={[styles.box, styles.fixed, outline]}>
          <Label text="120 × 44" />
        </View>
        <View style={[styles.box, styles.square44, outline]} />
      </SampleRow>
      <Caption>Percentages: width 25%, 50% and 100% of the band</Caption>
      <Stage testID="LAY-10-percent" style={styles.gap4}>
        {(['25%', '50%', '100%'] as const).map(width => (
          <View
            key={width}
            style={[styles.box, styles.bar, outline, { width }]}
          >
            <Label text={width} />
          </View>
        ))}
      </Stage>
      <Caption>
        minWidth 80 and maxWidth 200, around a short and a long text
      </Caption>
      <SampleRow>
        <View testID="LAY-10-min" style={[styles.box, styles.minMax, outline]}>
          <Label text="S" />
        </View>
        <View testID="LAY-10-max" style={[styles.box, styles.minMax, outline]}>
          <Label text="A label that is longer than two hundred points" />
        </View>
      </SampleRow>
      <Caption>minHeight 60 and maxHeight 40, with the same text</Caption>
      <SampleRow>
        <View
          testID="LAY-10-min-height"
          style={[styles.box, styles.minHeight, outline]}
        >
          <Label text="minHeight 60" />
        </View>
        <View
          testID="LAY-10-max-height"
          style={[styles.box, styles.maxHeight, outline]}
        >
          <Label text={'maxHeight 40\nclips the\nthird line'} />
        </View>
      </SampleRow>
      <Caption>
        aspectRatio: 16 / 9 at a width of 160, and 1 at a height of 60
      </Caption>
      <SampleRow>
        <View
          testID="LAY-10-aspect-wide"
          style={[
            styles.box,
            styles.aspectWide,
            { backgroundColor: colors.accentContainer },
          ]}
        >
          <Label text="16 / 9" />
        </View>
        <View
          testID="LAY-10-aspect-square"
          style={[
            styles.box,
            styles.aspectSquare,
            { backgroundColor: colors.accentContainer },
          ]}
        >
          <Label text="1" />
        </View>
      </SampleRow>
    </Element>
  );
}

function Label({ text }: { text: string }) {
  const colors = useColors();
  return (
    <Text style={[type.labelSmall, { color: colors.onSurface }]}>{text}</Text>
  );
}

// MARK: LAY-11

export function Positions() {
  const colors = useColors();
  const inner = { backgroundColor: colors.accentContainer };
  return (
    <Element
      id="LAY-11"
      title="Position modifiers"
      note="start and end follow the layout direction; left and right do not."
    >
      <Caption>
        padding: 16; paddingStart 32; paddingTop 4 and paddingBottom 20
      </Caption>
      <SampleRow>
        <View
          testID="LAY-11-padding"
          style={[styles.padded, styles.p16, inner]}
        >
          <Block label="16" tone="strong" />
        </View>
        <View
          testID="LAY-11-padding-start"
          style={[styles.padded, styles.pStart, inner]}
        >
          <Block label="start 32" tone="strong" />
        </View>
        <View
          testID="LAY-11-padding-vertical"
          style={[styles.padded, styles.pVertical, inner]}
        >
          <Block label="4 / 20" tone="strong" />
        </View>
      </SampleRow>
      <Caption>margin: marginStart 24, marginEnd 48, marginTop -8</Caption>
      <Stage testID="LAY-11-margin" style={styles.row}>
        <Block label="A" />
        <Block label="start 24, end 48" tone="accent" style={styles.margins} />
        <Block label="B" />
      </Stage>
      <Caption>
        position relative, moved by top 10 and start 20. The dashed box is where
        layout has it.
      </Caption>
      <Stage style={styles.relativeStage}>
        <View style={[styles.ghost, { borderColor: colors.outline }]} />
        <View
          testID="LAY-11-relative"
          style={[styles.ghostSized, styles.relative]}
        >
          <Block label="relative" tone="accent" style={styles.fill} />
        </View>
      </Stage>
      <Caption>position absolute: bottom 8 and end 8 of the band</Caption>
      <Stage style={styles.absoluteStage}>
        <Block label="in the flow" />
        <Block
          testID="LAY-11-absolute"
          label="absolute"
          tone="strong"
          style={styles.absolute}
        />
      </Stage>
      <Caption>
        position static: its offsets are ignored, and absolute children skip it
      </Caption>
      <Stage style={styles.absoluteStage}>
        <View
          testID="LAY-11-static"
          style={[styles.static, { borderColor: colors.outline }]}
        >
          <Block label="static, top 40" />
          <Block
            testID="LAY-11-static-child"
            label="absolute in static"
            tone="accent"
            style={styles.absoluteTopEnd}
          />
        </View>
      </Stage>
      <Caption>inset: 12, on a layer over the band</Caption>
      <Stage style={styles.absoluteStage}>
        <View
          testID="LAY-11-inset"
          style={[styles.inset, { backgroundColor: colors.primary }]}
        >
          <Text style={[type.labelSmall, { color: colors.onPrimary }]}>
            inset 12
          </Text>
        </View>
      </Stage>
    </Element>
  );
}

// MARK: LAY-12

type Hidden = 'opacity' | 'display' | 'condition';

export function Visibility() {
  const colors = useColors();
  const [taps, setTaps] = useState<Record<Hidden | 'shown', number>>({
    shown: 0,
    opacity: 0,
    display: 0,
    condition: 0,
  });
  const tap = (key: Hidden | 'shown') =>
    setTaps(current => ({ ...current, [key]: current[key] + 1 }));

  const sample = (key: Hidden | 'shown', caption: string) => (
    <>
      <Caption>{caption}</Caption>
      <Stage testID={`LAY-12-${key}`} style={[styles.row, styles.gap8]}>
        <Block label="A" />
        {key === 'condition' ? null : (
          <Pressable
            testID={`LAY-12-${key}-b`}
            accessibilityRole="button"
            onPress={() => tap(key)}
            style={[
              styles.tapTarget,
              { backgroundColor: colors.accent },
              key === 'opacity' && styles.invisible,
              key === 'display' && styles.displayNone,
            ]}
          >
            <Text style={[type.labelMedium, { color: colors.onAccent }]}>
              B
            </Text>
          </Pressable>
        )}
        <Block label="C" tone="strong" />
      </Stage>
    </>
  );

  return (
    <Element
      id="LAY-12"
      title="Modifier.visible"
      note="Tap where B is. With opacity 0 it still takes its space and its taps; with display none it takes neither, and left out it is not in the tree at all."
    >
      {sample('shown', 'B shown')}
      {sample('opacity', 'opacity: 0')}
      {sample('display', "display: 'none'")}
      {sample('condition', 'Left out by a condition: {shown && <B />}')}
      <Readout testID="LAY-12-result">
        {`taps on B: shown ${taps.shown}, opacity 0 ${taps.opacity}, display none ${taps.display}, left out ${taps.condition}`}
      </Readout>
      <Caption>
        pointerEvents on the parent: none, box-none, box-only, auto
      </Caption>
      <PointerEventsSamples />
    </Element>
  );
}

function PointerEventsSamples() {
  const colors = useColors();
  const modes = ['none', 'box-none', 'box-only', 'auto'] as const;
  const [last, setLast] = useState('nothing yet');
  return (
    <>
      <SampleRow>
        {modes.map(mode => (
          <Pressable
            key={mode}
            testID={`LAY-12-pointer-${mode}`}
            onPress={() => setLast(`the parent with ${mode}`)}
            style={[
              styles.pointerParent,
              { backgroundColor: colors.surfaceContainerHigh },
            ]}
          >
            <View style={[styles.pointerInner, { pointerEvents: mode }]}>
              <Pressable
                testID={`LAY-12-pointer-${mode}-child`}
                onPress={() => setLast(`the child in ${mode}`)}
                style={[
                  styles.pointerChild,
                  { backgroundColor: colors.primary },
                ]}
              >
                <Text style={[type.labelSmall, { color: colors.onPrimary }]}>
                  {mode}
                </Text>
              </Pressable>
            </View>
          </Pressable>
        ))}
      </SampleRow>
      <Readout testID="LAY-12-pointer-result">{`last tap reached: ${last}`}</Readout>
    </>
  );
}

// MARK: LAY-14

function DirectionRow({ testID }: { testID: string }) {
  const colors = useColors();
  return (
    <View
      testID={testID}
      style={[
        styles.directionRow,
        { backgroundColor: colors.surfaceContainerLow },
      ]}
    >
      <Ionicons name="cube" size={20} color={colors.accent} />
      <View style={styles.fill}>
        <Text style={[type.titleSmall, { color: colors.onSurface }]}>
          Order 1042
        </Text>
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          Arrives on Tuesday
        </Text>
      </View>
      <Text style={[type.titleSmall, { color: colors.onSurface }]}>$77.50</Text>
      <Ionicons
        name="chevron-forward"
        size={16}
        color={colors.onSurfaceVariant}
      />
    </View>
  );
}

export function Directions() {
  const colors = useColors();
  return (
    <Element
      id="LAY-14"
      title="Layout direction"
      note="The app's direction comes from I18nManager and changes from the next start (THM-04). direction on a View lays out that subtree in the other direction now."
    >
      <Readout testID="LAY-14-app">
        {`I18nManager.isRTL: ${I18nManager.isRTL ? 'true' : 'false'}`}
      </Readout>
      <Caption>The same row, in the app's direction</Caption>
      <DirectionRow testID="LAY-14-row" />
      <Caption>{"And in a View with direction: 'rtl'"}</Caption>
      <View style={[styles.fullWidth, styles.rtl]}>
        <DirectionRow testID="LAY-14-rtl" />
      </View>
      <Caption>{"And with direction: 'ltr'"}</Caption>
      <View style={[styles.fullWidth, styles.ltr]}>
        <DirectionRow testID="LAY-14-ltr" />
      </View>
      <Caption>
        marginStart 40 against marginLeft 40, in a right-to-left View
      </Caption>
      <View style={[styles.fullWidth, styles.rtl, styles.gap4]}>
        <Stage>
          <Block
            testID="LAY-14-margin-start"
            label="marginStart"
            tone="accent"
            style={styles.marginStart}
          />
        </Stage>
        <Stage>
          <Block
            testID="LAY-14-margin-left"
            label="marginLeft"
            tone="strong"
            style={styles.marginLeft}
          />
        </Stage>
      </View>
      <Caption>
        An arrow turned around with transform scaleX -1 when the app runs right
        to left
      </Caption>
      <SampleRow>
        <Ionicons
          testID="LAY-14-arrow"
          name="arrow-forward"
          size={28}
          color={colors.onSurface}
          style={styles.flipped}
        />
        <Ionicons
          testID="LAY-14-arrow-fixed"
          name="arrow-forward"
          size={28}
          color={colors.onSurfaceVariant}
        />
        <Text style={[type.bodySmall, { color: colors.onSurfaceVariant }]}>
          flipped, then left as it is
        </Text>
      </SampleRow>
    </Element>
  );
}

const styles = StyleSheet.create({
  fill: {
    flex: 1,
  },
  fullWidth: {
    alignSelf: 'stretch',
  },
  row: {
    flexDirection: 'row',
  },
  gap4: {
    gap: 4,
  },
  gap8: {
    gap: 8,
  },
  box: {
    borderWidth: 1,
    borderRadius: radius.extraSmall,
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  fixed: {
    width: 120,
    height: 44,
  },
  square44: {
    width: 44,
    height: 44,
  },
  bar: {
    height: 28,
  },
  minMax: {
    minWidth: 80,
    maxWidth: 200,
    padding: 6,
  },
  minHeight: {
    minHeight: 60,
    padding: 6,
  },
  maxHeight: {
    maxHeight: 40,
    padding: 6,
  },
  aspectWide: {
    width: 160,
    aspectRatio: 16 / 9,
    borderWidth: 0,
  },
  aspectSquare: {
    height: 60,
    aspectRatio: 1,
    borderWidth: 0,
  },
  padded: {
    borderRadius: radius.extraSmall,
  },
  p16: {
    padding: 16,
  },
  pStart: {
    paddingStart: 32,
    paddingVertical: 8,
    paddingEnd: 8,
  },
  pVertical: {
    paddingTop: 4,
    paddingBottom: 20,
    paddingHorizontal: 8,
  },
  margins: {
    marginStart: 24,
    marginEnd: 48,
    marginTop: -8,
  },
  relativeStage: {
    height: 72,
  },
  ghost: {
    position: 'absolute',
    top: 8,
    start: 8,
    width: 100,
    height: 36,
    borderWidth: 1,
    borderStyle: 'dashed',
  },
  ghostSized: {
    width: 100,
    height: 36,
  },
  relative: {
    position: 'relative',
    top: 10,
    start: 20,
  },
  absoluteStage: {
    height: 96,
  },
  absolute: {
    position: 'absolute',
    bottom: 8,
    end: 8,
  },
  static: {
    position: 'static',
    top: 40,
    padding: 8,
    borderWidth: 1,
    borderStyle: 'dashed',
    alignSelf: 'flex-start',
  },
  absoluteTopEnd: {
    position: 'absolute',
    top: 8,
    end: 8,
  },
  inset: {
    position: 'absolute',
    inset: 12,
    borderRadius: radius.extraSmall,
    alignItems: 'center',
    justifyContent: 'center',
  },
  tapTarget: {
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderRadius: radius.extraSmall,
  },
  invisible: {
    opacity: 0,
  },
  displayNone: {
    display: 'none',
  },
  pointerParent: {
    padding: 10,
    borderRadius: radius.small,
  },
  pointerInner: {
    padding: 6,
  },
  pointerChild: {
    paddingHorizontal: 10,
    paddingVertical: 8,
    borderRadius: radius.extraSmall,
  },
  directionRow: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    padding: 12,
    borderRadius: radius.small,
  },
  rtl: {
    direction: 'rtl',
  },
  ltr: {
    direction: 'ltr',
  },
  marginStart: {
    marginStart: 40,
    alignSelf: 'flex-start',
  },
  marginLeft: {
    marginLeft: 40,
    alignSelf: 'flex-start',
  },
  flipped: {
    transform: [{ scaleX: I18nManager.isRTL ? -1 : 1 }],
  },
});
