import React, { useState } from 'react';
import {
  LayoutChangeEvent,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import Slider from '@react-native-community/slider';
import { useColors } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { type } from '../../../theme/type';
import { Caption, Element, Readout } from '../../components/Element';
import { Block, Stage } from '../srf/parts';

// Rows LAY-02 and LAY-09: layouts that measure themselves with onLayout.

// MARK: LAY-02

/** Below this width the three blocks stack in a column. */
const rowNeeds = 260;

export function MeasuredBox() {
  const colors = useColors();
  const window = useWindowDimensions();
  const [percent, setPercent] = useState(100);
  const [width, setWidth] = useState(0);
  const asRow = width >= rowNeeds;
  return (
    <Element
      id="LAY-02"
      title="BoxWithConstraints"
      note={`The box reads its own width with onLayout, and lays its blocks out in a row from ${rowNeeds} points, in a column below. The slider narrows it.`}
    >
      <Readout testID="LAY-02-window">
        {`useWindowDimensions: ${Math.round(window.width)} × ${Math.round(
          window.height,
        )}`}
      </Readout>
      <Slider
        testID="LAY-02-width"
        style={styles.slider}
        minimumValue={30}
        maximumValue={100}
        step={5}
        value={percent}
        onValueChange={setPercent}
        minimumTrackTintColor={colors.primary}
      />
      <Stage>
        <View
          testID="LAY-02-box"
          onLayout={(event: LayoutChangeEvent) =>
            setWidth(Math.round(event.nativeEvent.layout.width))
          }
          style={[
            styles.measured,
            {
              width: `${percent}%`,
              borderColor: colors.outline,
            },
            asRow ? styles.asRow : styles.asColumn,
          ]}
        >
          <Block label="Photo" />
          <Block label="Title" tone="accent" />
          <Block label="Price" tone="strong" />
        </View>
      </Stage>
      <Readout testID="LAY-02-result">
        {`width ${width}: ${asRow ? 'a row' : 'a column'}`}
      </Readout>
    </Element>
  );
}

// MARK: LAY-09

const circleItems = ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL', '4XL'];
const itemSize = 40;

export function CircleLayout() {
  const colors = useColors();
  const [size, setSize] = useState({ width: 0, height: 0 });
  const radiusOfCircle = Math.max(
    0,
    Math.min(size.width, size.height) / 2 - itemSize / 2 - 8,
  );
  return (
    <Element
      id="LAY-09"
      title="Layout, SubcomposeLayout"
      note="A layout of the row's own: the box measures itself with onLayout, and the app puts each item on a circle with position absolute."
    >
      <Caption>Eight items on a circle, placed from the measured size</Caption>
      <View
        testID="LAY-09-circle"
        onLayout={event =>
          setSize({
            width: event.nativeEvent.layout.width,
            height: event.nativeEvent.layout.height,
          })
        }
        style={[
          styles.circleBox,
          { backgroundColor: colors.surfaceContainerLow },
        ]}
      >
        {size.width > 0
          ? circleItems.map((label, index) => {
              const angle =
                (index / circleItems.length) * 2 * Math.PI - Math.PI / 2;
              return (
                <View
                  key={label}
                  testID={`LAY-09-item-${index}`}
                  style={[
                    styles.circleItem,
                    {
                      left:
                        size.width / 2 +
                        radiusOfCircle * Math.cos(angle) -
                        itemSize / 2,
                      top:
                        size.height / 2 +
                        radiusOfCircle * Math.sin(angle) -
                        itemSize / 2,
                      backgroundColor:
                        index === 0 ? colors.accent : colors.primary,
                    },
                  ]}
                >
                  <Text style={[type.labelSmall, { color: colors.onPrimary }]}>
                    {label}
                  </Text>
                </View>
              );
            })
          : null}
      </View>
      <Readout testID="LAY-09-result">
        {`measured ${Math.round(size.width)} × ${Math.round(
          size.height,
        )}, radius ${Math.round(radiusOfCircle)}`}
      </Readout>
    </Element>
  );
}

const styles = StyleSheet.create({
  slider: {
    alignSelf: 'stretch',
  },
  asRow: {
    flexDirection: 'row',
  },
  asColumn: {
    flexDirection: 'column',
  },
  measured: {
    gap: 8,
    padding: 8,
    borderWidth: 1,
    borderStyle: 'dashed',
    borderRadius: radius.extraSmall,
  },
  circleBox: {
    alignSelf: 'stretch',
    height: 220,
    borderRadius: radius.medium,
  },
  circleItem: {
    position: 'absolute',
    width: itemSize,
    height: itemSize,
    borderRadius: itemSize / 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
