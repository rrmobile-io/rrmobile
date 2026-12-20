import React, { useState } from 'react';
import { StyleSheet, Text, View, ViewStyle } from 'react-native';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout, SampleRow } from '../../components/Element';
import { Block, DemoButton, Stage } from '../srf/parts';

// Rows LAY-01, LAY-03, LAY-04, LAY-06 and LAY-08: stacking, flexbox and empty space.

// MARK: LAY-01

export function Stacking() {
  const colors = useColors();
  const [reversed, setReversed] = useState(false);
  const [raised, setRaised] = useState(false);
  const children = [
    {
      key: 'a',
      label: 'A',
      offset: 0,
      color: colors.primary,
      ink: colors.onPrimary,
    },
    {
      key: 'b',
      label: 'B',
      offset: 28,
      color: colors.accent,
      ink: colors.onAccent,
    },
    {
      key: 'c',
      label: 'C',
      offset: 56,
      color: colors.surfaceContainerHighest,
      ink: colors.onSurface,
    },
  ];
  const ordered = reversed ? [...children].reverse() : children;
  return (
    <Element
      id="LAY-01"
      title="Box"
      note="Children with position absolute are drawn in the order they come, the last on top, unless zIndex says otherwise."
    >
      <Caption>Three children over one another, each offset by 28</Caption>
      <Stage testID="LAY-01-stack" style={styles.stackStage}>
        {ordered.map(child => (
          <View
            key={child.key}
            testID={`LAY-01-${child.key}`}
            style={[
              styles.stacked,
              {
                top: 8 + child.offset / 2,
                start: 8 + child.offset,
                backgroundColor: child.color,
              },
              raised && child.key === 'a' && styles.raised,
            ]}
          >
            <Text style={[type.titleMedium, { color: child.ink }]}>
              {child.label}
            </Text>
          </View>
        ))}
      </Stage>
      <SampleRow>
        <DemoButton
          testID="LAY-01-reverse"
          label="Reverse the order"
          onPress={() => setReversed(value => !value)}
        />
        <DemoButton
          testID="LAY-01-raise"
          label={raised ? 'Lower A' : 'Raise A with zIndex'}
          onPress={() => setRaised(value => !value)}
        />
      </SampleRow>
      <Readout testID="LAY-01-result">
        {`order: ${ordered
          .map(child => child.label)
          .join(', ')}; zIndex of A: ${raised ? 10 : 'none'}`}
      </Readout>
      <Caption>StyleSheet.absoluteFill: a layer as big as its parent</Caption>
      <View
        style={[
          styles.fillHost,
          { backgroundColor: colors.surfaceContainerHigh },
        ]}
      >
        <Text style={[type.bodyMedium, { color: colors.onSurface }]}>
          The text below the layer
        </Text>
        <View
          testID="LAY-01-fill"
          style={[StyleSheet.absoluteFill, styles.fillLayer]}
        />
      </View>
    </Element>
  );
}

// MARK: LAY-03

const justify: ViewStyle['justifyContent'][] = [
  'flex-start',
  'center',
  'flex-end',
  'space-between',
  'space-around',
  'space-evenly',
];
const align: ViewStyle['alignItems'][] = [
  'flex-start',
  'center',
  'flex-end',
  'stretch',
  'baseline',
];

/** The name of a variant, above its sample. */
function Small({ children }: { children: React.ReactNode }) {
  const colors = useColors();
  return (
    <Text style={[styles.small, { color: colors.onSurfaceVariant }]}>
      {children}
    </Text>
  );
}

function Three({ big = false }: { big?: boolean }) {
  return (
    <>
      <Block label="1" />
      <Block label="2" tone="accent" style={big ? styles.tall : undefined} />
      <Block label="3" tone="strong" />
    </>
  );
}

export function ColumnsAndRows() {
  const directions: ViewStyle['flexDirection'][] = [
    'row',
    'row-reverse',
    'column',
    'column-reverse',
  ];
  return (
    <Element id="LAY-03" title="Column, Row">
      <Caption>flexDirection: row, row-reverse, column, column-reverse</Caption>
      <View style={styles.directions}>
        {directions.map(direction => (
          <View key={direction} style={styles.direction}>
            <Small>{direction}</Small>
            <Stage
              testID={`LAY-03-${direction}`}
              style={[styles.gap4, { flexDirection: direction }]}
            >
              <Three />
            </Stage>
          </View>
        ))}
      </View>
      <Caption>justifyContent, in a row</Caption>
      {justify.map(value => (
        <View key={value} style={styles.fullWidth}>
          <Small>{value}</Small>
          <Stage
            testID={`LAY-03-justify-${value}`}
            style={[styles.row, { justifyContent: value }]}
          >
            <Three />
          </Stage>
        </View>
      ))}
      <Caption>alignItems, in a row with a taller middle child</Caption>
      {align.map(value => (
        <View key={value} style={styles.fullWidth}>
          <Small>{value}</Small>
          <Stage
            testID={`LAY-03-align-${value}`}
            style={[
              styles.row,
              styles.gap8,
              styles.alignStage,
              { alignItems: value },
            ]}
          >
            <Three big />
          </Stage>
        </View>
      ))}
      <Caption>alignSelf: each child overrides the row's alignItems</Caption>
      <Stage
        testID="LAY-03-align-self"
        style={[styles.row, styles.gap8, styles.alignStage]}
      >
        <Block label="flex-start" style={styles.selfStart} />
        <Block label="center" tone="accent" style={styles.selfCenter} />
        <Block label="flex-end" tone="strong" style={styles.selfEnd} />
        <Block label="stretch" style={styles.selfStretch} />
      </Stage>
      <Caption>gap 16; rowGap 4 and columnGap 24 on a wrapping row</Caption>
      <Stage testID="LAY-03-gap" style={[styles.row, styles.gap16]}>
        <Three />
      </Stage>
      <Stage
        testID="LAY-03-row-column-gap"
        style={[styles.row, styles.wrap, styles.rowColumnGap]}
      >
        {['S', 'M', 'L', 'XL', 'XXL', '36', '38', '40', '42', '44'].map(
          size => (
            <Block key={size} label={size} />
          ),
        )}
      </Stage>
    </Element>
  );
}

// MARK: LAY-04

const chips = [
  'Dresses',
  'Knitwear',
  'Shirts',
  'Trousers',
  'Shoes',
  'Bags',
  'Sunglasses',
  'Jewellery',
  'Sale',
];
const alignContents: ViewStyle['alignContent'][] = [
  'flex-start',
  'center',
  'flex-end',
  'stretch',
  'space-between',
  'space-around',
  'space-evenly',
];

export function FlowRows() {
  return (
    <Element
      id="LAY-04"
      title="FlowRow, FlowColumn"
      note="flexWrap puts the children that do not fit on a new line. alignContent places the lines in a box taller than they need."
    >
      <Caption>flexWrap: wrap</Caption>
      <Stage
        testID="LAY-04-wrap"
        style={[styles.row, styles.wrap, styles.gap8]}
      >
        {chips.map(chip => (
          <Block key={chip} label={chip} />
        ))}
      </Stage>
      <Caption>flexWrap: wrap-reverse</Caption>
      <Stage
        testID="LAY-04-wrap-reverse"
        style={[styles.row, styles.wrapReverse, styles.gap8]}
      >
        {chips.map(chip => (
          <Block key={chip} label={chip} tone="accent" />
        ))}
      </Stage>
      <Caption>A column that wraps into a second column</Caption>
      <Stage
        testID="LAY-04-column"
        style={[styles.wrapColumn, styles.wrap, styles.gap8]}
      >
        {chips.slice(0, 6).map(chip => (
          <Block key={chip} label={chip} />
        ))}
      </Stage>
      <Caption>alignContent, in a box 150 points tall</Caption>
      {alignContents.map(value => (
        <View key={value} style={styles.fullWidth}>
          <Small>{value}</Small>
          <Stage
            testID={`LAY-04-align-${value}`}
            style={[
              styles.row,
              styles.wrap,
              styles.gap4,
              styles.contentBox,
              { alignContent: value },
            ]}
          >
            {chips.slice(0, 7).map(chip => (
              <Block key={chip} label={chip} tone="strong" />
            ))}
          </Stage>
        </View>
      ))}
    </Element>
  );
}

// MARK: LAY-06

export function FlexBoxes() {
  const colors = useColors();
  return (
    <Element id="LAY-06" title="FlexBox">
      <Caption>flexGrow 1, 2 and 0</Caption>
      <Stage testID="LAY-06-grow" style={[styles.row, styles.gap4]}>
        <Block label="grow 1" style={styles.grow1} />
        <Block label="grow 2" tone="accent" style={styles.grow2} />
        <Block label="grow 0" tone="strong" />
      </Stage>
      <Caption>
        flexShrink: three children 200 points wide in a narrower row
      </Caption>
      <Stage testID="LAY-06-shrink" style={[styles.row, styles.gap4]}>
        <Block label="shrink 0" style={[styles.w200, styles.shrink0]} />
        <Block
          label="shrink 1"
          tone="accent"
          style={[styles.w200, styles.shrink1]}
        />
        <Block
          label="shrink 3"
          tone="strong"
          style={[styles.w200, styles.shrink3]}
        />
      </Stage>
      <Caption>flex: 1 on every child</Caption>
      <Stage testID="LAY-06-flex" style={[styles.row, styles.gap4]}>
        <Block label="1" style={styles.flex1} />
        <Block label="1" tone="accent" style={styles.flex1} />
        <Block label="1" tone="strong" style={styles.flex1} />
      </Stage>
      <Caption>flexBasis: 80 points, then 50%</Caption>
      <Stage testID="LAY-06-basis" style={[styles.row, styles.gap4]}>
        <Block label="80" style={styles.basis80} />
        <Block label="50%" tone="accent" style={styles.basis50} />
      </Stage>
      <Caption>
        boxSizing: both 120 by 48 with padding 12 and a border of 4
      </Caption>
      <SampleRow>
        {(['border-box', 'content-box'] as const).map(boxSizing => (
          <View
            key={boxSizing}
            testID={`LAY-06-${boxSizing}`}
            style={[
              styles.boxSized,
              {
                boxSizing,
                borderColor: colors.accent,
                backgroundColor: colors.surfaceContainerHigh,
              },
            ]}
          >
            <Text style={[type.labelSmall, { color: colors.onSurface }]}>
              {boxSizing}
            </Text>
          </View>
        ))}
      </SampleRow>
    </Element>
  );
}

// MARK: LAY-08

export function Spacers() {
  const nothing: React.ReactNode = null;
  return (
    <Element
      id="LAY-08"
      title="Spacer"
      note="A View with flex 1 takes the space between two items. A null child and an empty Fragment leave nothing in the native tree."
    >
      <Caption>A View with flex: 1 between two blocks</Caption>
      <Stage testID="LAY-08-row" style={styles.row}>
        <Block label="Start" />
        <View testID="LAY-08-spacer" style={styles.flex1} />
        <Block label="End" tone="strong" />
      </Stage>
      <Caption>
        An empty View, 40 by 24, between two blocks: it draws nothing
      </Caption>
      <Stage style={styles.row}>
        <Block label="Before" />
        <View testID="LAY-08-empty" style={styles.emptyView} />
        <Block label="After" />
      </Stage>
      <Caption>A null child and an empty Fragment between two blocks</Caption>
      <Stage testID="LAY-08-nothing" style={[styles.row, styles.gap8]}>
        <Block label="Before" />
        {nothing}
        <></>
        <Block label="After" />
      </Stage>
      <Readout>
        The gap between the last two blocks is one gap: nothing is between them.
      </Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  fullWidth: {
    alignSelf: 'stretch',
  },
  stackStage: {
    height: 120,
  },
  raised: {
    zIndex: 10,
  },
  stacked: {
    position: 'absolute',
    width: 88,
    height: 64,
    borderRadius: radius.small,
    padding: 8,
  },
  fillHost: {
    alignSelf: 'stretch',
    padding: 16,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  fillLayer: {
    backgroundColor: 'rgba(255, 75, 31, 0.35)',
  },
  directions: {
    alignSelf: 'stretch',
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 8,
  },
  direction: {
    width: '48%',
  },
  small: {
    fontSize: 11,
    marginTop: 4,
    marginBottom: 2,
  },
  row: {
    flexDirection: 'row',
  },
  wrap: {
    flexWrap: 'wrap',
  },
  wrapReverse: {
    flexWrap: 'wrap-reverse',
  },
  wrapColumn: {
    flexDirection: 'column',
    height: 150,
  },
  gap4: {
    gap: 4,
  },
  gap8: {
    gap: 8,
  },
  gap16: {
    gap: 16,
  },
  rowColumnGap: {
    rowGap: 4,
    columnGap: 24,
  },
  tall: {
    paddingVertical: 20,
  },
  alignStage: {
    height: 80,
  },
  selfStart: {
    alignSelf: 'flex-start',
  },
  selfCenter: {
    alignSelf: 'center',
  },
  selfEnd: {
    alignSelf: 'flex-end',
  },
  selfStretch: {
    alignSelf: 'stretch',
  },
  contentBox: {
    height: 150,
  },
  grow1: {
    flexGrow: 1,
  },
  grow2: {
    flexGrow: 2,
  },
  w200: {
    width: 200,
  },
  shrink0: {
    flexShrink: 0,
  },
  shrink1: {
    flexShrink: 1,
  },
  shrink3: {
    flexShrink: 3,
  },
  flex1: {
    flex: 1,
  },
  basis80: {
    flexBasis: 80,
  },
  basis50: {
    flexBasis: '50%',
  },
  boxSized: {
    width: 120,
    height: 48,
    padding: 12,
    borderWidth: 4,
    borderRadius: radius.extraSmall,
  },
  emptyView: {
    width: 40,
    height: 24,
  },
});
